import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/models/customer.dart';
import '../../../core/api/generated/models/customer_order.dart';
import '../../../core/api/generated/models/missed_rule.dart';
import '../../../core/api/generated/models/order_create.dart';
import '../../../core/api/generated/models/order_kind.dart';
import '../../../core/api/generated/models/order_line_input.dart';
import '../../../core/api/generated/models/order_change.dart';
import '../../../core/money/money.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../sale/presentation/option_picker.dart';
import '../../sale/presentation/sale_screen.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../../sale/domain/ticket.dart';
import '../data/orders_repository.dart';
import 'customer_picker.dart';
import 'order_actions.dart';
import 'pickup_time.dart';

String _two(int n) => n.toString().padLeft(2, '0');
String _iso(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// "sáb 13" / "Hoy" / "Mañana" for a day button.
String shortDay(AppLocalizations l10n, DateTime day, DateTime today) {
  final diff = _dayOnly(day).difference(_dayOnly(today)).inDays;
  if (diff == 0) return l10n.pdDayToday;
  if (diff == 1) return l10n.pdDayTomorrow;
  if (diff == -1) return l10n.pdDayYesterday;
  final names = l10n.pdWeekdayShort.split(',');
  return '${names[day.weekday - 1]} ${day.day}';
}

class _Line {
  _Line(
    this.variantId,
    this.productName,
    this.variantName,
    this.price,
    this.qty,
  );

  final String variantId;
  final String productName;
  final String variantName;
  final int price;
  int qty;

  String get label => variantName.isEmpty || variantName == 'Pieza'
      ? productName
      : '$productName · $variantName';
}

/// Opens the order screen: the customer first (search, edit or new), unless
/// [order] is being edited. True when an order was saved.
Future<bool> startOrder(
  BuildContext context, {
  Customer? customer,
  CustomerOrder? order,
}) async {
  var who = customer;
  if (who == null && order == null) {
    who = await showDialog<Customer>(
      context: context,
      builder: (_) => const CustomerPickerDialog(),
    );
    if (who == null || !context.mounted) return false;
  }
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => OrderWizardScreen(customer: who, order: order),
    ),
  );
  return saved == true;
}

/// New pedido or changes to one (M25), in two steps and the till's own look:
/// products from the same grid as Ventas, then the day, a pickup time from
/// buttons, and the anticipo.
class OrderWizardScreen extends ConsumerStatefulWidget {
  const OrderWizardScreen({super.key, this.customer, this.order});

  final Customer? customer;
  final CustomerOrder? order;

  @override
  ConsumerState<OrderWizardScreen> createState() => _OrderWizardState();
}

class _OrderWizardState extends ConsumerState<OrderWizardScreen> {
  late Customer? _customer = widget.customer;
  late String _customerName =
      widget.customer?.name ?? widget.order?.customerName ?? '';
  final _lines = <String, _Line>{};
  late final _note = TextEditingController(text: widget.order?.note);
  int _step = 0;
  late OrderKind _kind = widget.order?.kind ?? OrderKind.oneOff;
  late int _weekdays =
      widget.order?.weekdays == null || widget.order!.weekdays == 0
      ? 31
      : widget.order!.weekdays;
  late DateTime _date;
  late String? _time = widget.order?.pickupTime;
  int _advance = 0;
  late bool _charge = widget.order?.missedRule != MissedRule.noCharge;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.order != null;
  bool get _changingStanding =>
      widget.order != null && widget.order!.kind == OrderKind.standing;

  @override
  void initState() {
    super.initState();
    final now = ref.read(saleClockProvider)();
    final start = DateTime.tryParse(widget.order?.startDate ?? '');
    _date = start == null || start.isBefore(_dayOnly(now))
        ? _dayOnly(now)
        : start;
    // A weekly order changes from a day on (M26): tomorrow by default, so
    // today's pedido, maybe already baked, stays as it is.
    if (_changingStanding && !_dayOnly(now).isBefore(_date)) {
      _date = _dayOnly(now).add(const Duration(days: 1));
    }
    final o = widget.order;
    if (o != null) {
      for (final l in o.lines) {
        _lines[l.variantId] = _Line(
          l.variantId,
          l.productName,
          l.variantName,
          0,
          l.quantity,
        );
      }
      // Prices from the till's catalog, for the totals on screen. Listened
      // to, not read once: the catalog may still be loading or be reloaded
      // by a sync while the pedido is open, and a line kept at \$0 made the
      // total read \$0 until the pedido was saved.
      ref.listenManual<AsyncValue<TillCatalog>>(tillCatalogProvider, (_, next) {
        final c = next.value;
        if (c == null || !mounted) return;
        setState(() {
          for (final p in c.products) {
            for (final v in p.variants) {
              final line = _lines[v.id];
              if (line != null && line.price != v.priceCents) {
                _lines[v.id] = _Line(
                  line.variantId,
                  line.productName,
                  line.variantName,
                  v.priceCents,
                  line.qty,
                );
              }
            }
          }
        });
      }, fireImmediately: true);
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  int get _total => _lines.values.fold(0, (a, l) => a + l.price * l.qty);
  int get _pieces => _lines.values.fold(0, (a, l) => a + l.qty);

  void _addItems(OptionPick picked) {
    setState(() {
      for (final (item, count) in picked) {
        final existing = _lines[item.variantId];
        if (existing != null) {
          existing.qty += count;
        } else {
          _lines[item.variantId] = _Line(
            item.variantId,
            item.productName,
            item.variantName,
            item.unitPriceCents,
            count,
          );
        }
      }
    });
  }

  Future<void> _onProduct(GridProduct p, {int quantity = 1}) async {
    final options = [for (final v in p.variants) saleItemOf(p, v)];
    if (options.isEmpty) return;
    final OptionPick? picked = options.length == 1
        ? [(options.single, quantity)]
        : await showOptionPicker(
            context,
            product: p,
            options: options,
            dayOldStock: const {},
            color: tillHexColor(
              ref
                  .read(tillCatalogProvider)
                  .value
                  ?.categories
                  .where((c) => c.id == p.categoryId)
                  .firstOrNull
                  ?.color,
            ),
          );
    if (picked == null) return;
    _addItems(picked);
  }

  Future<void> _changeCustomer() async {
    final c = await showDialog<Customer>(
      context: context,
      builder: (_) => const CustomerPickerDialog(),
    );
    if (c != null) {
      setState(() {
        _customer = c;
        _customerName = c.name;
      });
    }
  }

  Future<void> _editCustomer() async {
    final c = _customer;
    if (c == null) return;
    final saved = await editCustomer(context, c);
    if (saved != null) {
      setState(() {
        _customer = saved;
        _customerName = saved.name;
      });
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final time = _time;
    final lines = [
      for (final l in _lines.values)
        if (l.qty > 0) OrderLineInput(variantId: l.variantId, quantity: l.qty),
    ];
    if (lines.isEmpty ||
        time == null ||
        (_kind == OrderKind.standing && _weekdays == 0)) {
      setState(() => _error = l10n.pdIncomplete);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final api = ref.read(restClientProvider).orders;
    final weekdays = _kind == OrderKind.standing ? _weekdays : 0;
    final missed = _charge ? MissedRule.charge : MissedRule.noCharge;
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    try {
      if (_editing) {
        await api.updateOrder(
          orderId: widget.order!.id,
          body: OrderChange(
            weekdays: weekdays,
            startDate: _changingStanding
                ? widget.order!.startDate
                : _iso(_date),
            endDate: widget.order!.endDate,
            pickupTime: time,
            missedRule: missed,
            note: note,
            lines: lines,
            effectiveFrom: _iso(_date),
          ),
        );
      } else {
        final branchId = await ref.read(enrolledBranchIdProvider.future);
        await api.createOrder(
          body: OrderCreate(
            customerId: _customer!.id,
            branchId: branchId!,
            kind: _kind,
            weekdays: weekdays,
            startDate: _iso(_date),
            pickupTime: time,
            missedRule: missed,
            note: note,
            lines: lines,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = l10n.pdNeedsServer;
        });
      }
      return;
    }
    // The new tickets come with the next pull; ask for them now.
    try {
      await ref.read(ordersRepositoryProvider).pull();
    } catch (_) {}
    if (!mounted) return;
    refreshTickets(ref);
    if (!_editing && _advance > 0 && _customer != null) {
      await recordPrepayment(
        context,
        ref,
        customerId: _customer!.id,
        customerName: _customerName,
        balanceCents: _customer!.balanceCents,
        amountCents: _advance,
        orderLines: [
          for (final l in _lines.values) l10n.ordersLine(l.label, l.qty),
        ],
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.pdSaved(_whenText(l10n)))));
    Navigator.of(context).pop(true);
  }

  String _whenText(AppLocalizations l10n) {
    final time = _time ?? '—';
    if (_kind == OrderKind.standing) {
      final letters = l10n.ordersWeekdayLetters.split(',');
      final days = [
        for (var i = 0; i < 7; i++)
          if (_weekdays & (1 << i) != 0) letters[i],
      ].join(' ');
      return l10n.pdWhenWeekly(days, time);
    }
    final now = ref.read(saleClockProvider)();
    return l10n.pdWhenOnce(shortDay(l10n, _date, now), time);
  }

  // ── Layout ────────────────────────────────────────────────────────────

  Widget _band(AppLocalizations l10n) => Container(
    padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
    decoration: BoxDecoration(
      color: AppColors.amberGlow,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.primaryAmber.withValues(alpha: .35)),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.event_note_outlined,
          color: AppColors.primaryAmberHover,
        ),
        const SizedBox(width: 10),
        Text(
          _editing ? l10n.pdEditing : l10n.pdNew,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryAmberHover,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            _step == 0 ? l10n.pdStep1 : l10n.pdStep2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.primaryAmberHover),
          ),
        ),
        if (_step == 0 && !_editing)
          Flexible(
            child: Text(
              l10n.pdNoChargeNow,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primaryAmberHover,
              ),
            ),
          ),
        const SizedBox(width: 10),
        if (_step == 1)
          OutlinedButton.icon(
            key: const Key('wizard-back'),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text(l10n.pdBack),
            onPressed: () => setState(() => _step = 0),
          )
        else
          OutlinedButton(
            key: const Key('wizard-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.pdCancel),
          ),
      ],
    ),
  );

  Widget _customerCard(AppLocalizations l10n) => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.surfaceHighlight),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CustomerBadge(name: _customerName, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _customerName,
                    key: const Key('wizard-customer'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  if (_customer != null)
                    Text(
                      [
                        if (_customer!.phone != null) _customer!.phone!,
                        l10n.ordersBalance(
                          formatCents(_customer!.balanceCents),
                        ),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (_customer != null)
              TextButton.icon(
                key: const Key('wizard-edit-customer'),
                icon: const Icon(Icons.edit_outlined, size: 16),
                onPressed: _editCustomer,
                label: Text(l10n.pdEditCustomer),
              ),
            if (!_editing)
              TextButton.icon(
                key: const Key('wizard-change-customer'),
                icon: const Icon(Icons.swap_horiz, size: 16),
                onPressed: _changeCustomer,
                label: Text(l10n.pdChange),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _orderPanel(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.pdCustomer.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: .4,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            _customerCard(l10n),
            const SizedBox(height: 14),
            Text(
              l10n.pdPieces('$_pieces'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ],
        ),
      ),
      Expanded(
        child: ListView(
          key: const Key('wizard-lines'),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            if (_lines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  l10n.pdEmptyOrder,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            for (final l in _lines.values)
              Container(
                key: Key('wizard-line-${l.variantId}'),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.surfaceElevated),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.label,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            l10n.ordersLine(formatCents(l.price), l.qty),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.surfaceHighlight),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            key: Key('wizard-minus-${l.variantId}'),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove, size: 18),
                            onPressed: () => setState(() {
                              l.qty -= 1;
                              if (l.qty <= 0) _lines.remove(l.variantId);
                            }),
                          ),
                          // A tap on the number types it: 100 bolillos
                          // without pressing + a hundred times.
                          InkWell(
                            key: Key('wizard-qty-${l.variantId}'),
                            borderRadius: BorderRadius.circular(6),
                            onTap: () async {
                              final n = await showQuantityKeypad(
                                context,
                                productName: l.label,
                                dayOld: false,
                              );
                              if (n == null || n <= 0 || !mounted) return;
                              setState(() => l.qty = n);
                            },
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceHighlight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                l.qty.toString(),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            key: Key('wizard-plus-${l.variantId}'),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add, size: 18),
                            onPressed: () => setState(() => l.qty += 1),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 78,
                      child: Text(
                        formatCents(l.price * l.qty),
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('wizard-note'),
              controller: _note,
              maxLength: 500,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: l10n.pdAddNote,
                prefixIcon: const Icon(Icons.sticky_note_2_outlined),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.surfaceHighlight)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.pdTotal,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  formatCents(_total),
                  key: const Key('wizard-total'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 56,
              child: FilledButton.icon(
                key: const Key('wizard-next'),
                icon: const Icon(Icons.arrow_forward),
                label: Text(l10n.pdNext, style: const TextStyle(fontSize: 16)),
                onPressed: _lines.isEmpty
                    ? null
                    : () => setState(() => _step = 1),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _productsStep(AppLocalizations l10n) {
    final onTicket = {for (final l in _lines.values) l.variantId: l.qty};
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _band(l10n),
              ),
              Expanded(
                child: ProductGridScreen(
                  onProductTap: (p, {required dayOld}) => _onProduct(p),
                  onProductLongPress: (p, {required dayOld}) async {
                    final n = await showQuantityKeypad(
                      context,
                      productName: p.name,
                      dayOld: false,
                    );
                    if (n != null && n > 0 && mounted) {
                      await _onProduct(p, quantity: n);
                    }
                  },
                  onTicket: onTicket,
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1, color: AppColors.surfaceHighlight),
        SizedBox(width: 380, child: _orderPanel(l10n)),
      ],
    );
  }

  Widget _label(String text) => SizedBox(
    width: 140,
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
  );

  Widget _choice(
    String label, {
    required bool selected,
    required VoidCallback onTap,
    Key? key,
    String? sub,
    double? width,
  }) => SizedBox(
    width: width,
    height: sub == null ? 46 : 62,
    child: Material(
      key: key,
      color: selected ? AppColors.primaryAmber : AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.primaryAmber : AppColors.surfaceHighlight,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
              if (sub != null)
                Text(
                  sub,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: selected ? Colors.white : AppColors.textMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _whenStep(AppLocalizations l10n) {
    final now = ref.read(saleClockProvider)();
    final today = _dayOnly(now);
    final days = [for (var i = 0; i < 6; i++) today.add(Duration(days: i))];
    final letters = l10n.ordersWeekdayLetters.split(',');
    final otherDate = !days.contains(_dayOnly(_date));
    final half = (_total / 2 / 100).round() * 100;
    final advanceOptions = [
      (l10n.pdNoAdvance, 0, 'none'),
      (l10n.pdHalf(formatCents(half)), half, 'half'),
      (l10n.pdAll(formatCents(_total)), _total, 'all'),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            key: const Key('wizard-when'),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            children: [
              _band(l10n),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(l10n.pdRepeats),
                  SegmentedButton<OrderKind>(
                    key: const Key('order-kind'),
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: OrderKind.oneOff,
                        label: Text(l10n.pdOnce),
                      ),
                      ButtonSegment(
                        value: OrderKind.standing,
                        label: Text(l10n.ordersStanding),
                      ),
                    ],
                    selected: {_kind},
                    onSelectionChanged: _editing
                        ? null
                        : (s) => setState(() => _kind = s.first),
                  ),
                ],
              ),
              if (_kind == OrderKind.standing) ...[
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(l10n.pdWeekdays),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var i = 0; i < 7; i++)
                          _choice(
                            letters[i],
                            key: Key('weekday-$i'),
                            width: 52,
                            selected: _weekdays & (1 << i) != 0,
                            onTap: () => setState(() => _weekdays ^= 1 << i),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(
                    _changingStanding
                        ? l10n.pdApplyFrom
                        : _kind == OrderKind.standing
                        ? l10n.pdStartsDay
                        : l10n.pdDay,
                  ),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final d in days)
                          _choice(
                            shortDay(l10n, d, now),
                            key: Key('day-${_iso(d)}'),
                            sub: '${d.day}/${_two(d.month)}',
                            width: 96,
                            selected: _dayOnly(_date) == d,
                            onTap: () => setState(() => _date = d),
                          ),
                        _choice(
                          otherDate
                              ? '${_date.day}/${_two(_date.month)}'
                              : l10n.pdOtherDate,
                          key: const Key('day-other'),
                          sub: otherDate ? shortDay(l10n, _date, now) : null,
                          selected: otherDate,
                          onTap: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: _date,
                              firstDate: today,
                              lastDate: DateTime(today.year + 1, today.month),
                            );
                            if (d != null) setState(() => _date = d);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_changingStanding)
                Padding(
                  padding: const EdgeInsets.only(left: 140, top: 6),
                  child: Text(
                    l10n.pdApplyHint,
                    key: const Key('apply-hint'),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(l10n.pdTime),
                  Expanded(
                    child: PickupTimePicker(
                      value: _time,
                      columns: 9,
                      onChanged: (t) => setState(() => _time = t),
                    ),
                  ),
                ],
              ),
              if (!_editing) ...[
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(l10n.pdAdvance),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final (label, cents, key) in advanceOptions)
                                _choice(
                                  label,
                                  key: Key('advance-$key'),
                                  selected: _advance == cents,
                                  onTap: () => setState(() => _advance = cents),
                                ),
                              _choice(
                                l10n.pdOther,
                                key: const Key('advance-other'),
                                selected:
                                    _advance != 0 &&
                                    _advance != half &&
                                    _advance != _total,
                                onTap: () async {
                                  final cents = await showDialog<int>(
                                    context: context,
                                    builder: (_) => AmountDialog(
                                      title: l10n.pdAdvance,
                                      initialCents: _advance == 0
                                          ? null
                                          : _advance,
                                      confirmLabel: l10n.pdAccept,
                                    ),
                                  );
                                  if (cents != null) {
                                    setState(() => _advance = cents);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              IconButton.filledTonal(
                                key: const Key('advance-minus'),
                                icon: const Icon(Icons.remove),
                                onPressed: () => setState(
                                  () => _advance = (_advance - 1000).clamp(
                                    0,
                                    99999900,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 140,
                                child: Text(
                                  formatCents(_advance),
                                  key: const Key('advance-amount'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton.filledTonal(
                                key: const Key('advance-plus'),
                                icon: const Icon(Icons.add),
                                onPressed: () =>
                                    setState(() => _advance += 1000),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  l10n.pdAdvanceHint,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(l10n.pdMissed),
                  SegmentedButton<bool>(
                    key: const Key('order-charge'),
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: true,
                        label: Text(l10n.pdMissedCharge),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text(l10n.pdMissedFree),
                      ),
                    ],
                    selected: {_charge},
                    onSelectionChanged: (s) =>
                        setState(() => _charge = s.first),
                  ),
                ],
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1, color: AppColors.surfaceHighlight),
        SizedBox(width: 380, child: _summary(l10n)),
      ],
    );
  }

  Widget _summary(AppLocalizations l10n) {
    Widget row(String a, String b, {bool big = false, Key? key}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              a,
              style: TextStyle(
                fontSize: big ? 19 : 15,
                fontWeight: big ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            b,
            key: key,
            style: TextStyle(
              fontSize: big ? 19 : 15,
              fontWeight: big ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    final payLater = (_total - _advance).clamp(0, 1 << 31);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.pdSummary.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: .4,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _customerName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.amberGlow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _whenText(l10n),
              key: const Key('wizard-when-text'),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                color: AppColors.primaryAmberHover,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              children: [
                for (final l in _lines.values)
                  row(
                    l10n.ordersLine(l.label, l.qty),
                    formatCents(l.price * l.qty),
                  ),
                if (_note.text.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      l10n.pdNote(_note.text.trim()),
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                const Divider(height: 20),
                row(l10n.pdTotal, formatCents(_total)),
                if (!_editing) ...[
                  row(l10n.pdAdvanceToday, formatCents(_advance)),
                  row(
                    l10n.pdPayOnPickup,
                    formatCents(payLater),
                    big: true,
                    key: const Key('wizard-pay-later'),
                  ),
                ],
              ],
            ),
          ),
          if (_error != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.alertRedBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _error!,
                key: const Key('order-error'),
                style: const TextStyle(color: AppColors.alertRed),
              ),
            ),
          SizedBox(
            height: 56,
            child: FilledButton(
              key: const Key('order-save'),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(
                      _editing
                          ? l10n.pdSaveChangesOrder
                          : _advance > 0
                          ? l10n.pdSaveAndCharge(formatCents(_advance))
                          : l10n.pdSave,
                      style: const TextStyle(fontSize: 16),
                    ),
            ),
          ),
          if (!_editing && _advance > 0) ...[
            const SizedBox(height: 6),
            Text(
              l10n.pdSlipHint,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.backgroundDeep,
      body: SafeArea(child: _step == 0 ? _productsStep(l10n) : _whenStep(l10n)),
    );
  }
}
