import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/models/customer.dart';
import '../../../core/api/generated/models/customer_order.dart';
import '../../../core/api/generated/models/order_kind.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../stock/domain/stock_math.dart';
import '../../sale/domain/ticket.dart';
import '../data/orders_repository.dart';
import 'customer_picker.dart';
import 'order_actions.dart';
import 'order_change.dart';
import 'order_wizard.dart';

enum _Day { today, tomorrow, later }

enum _State { late, pending, done }

_State _stateOf(TillTicket t, DateTime now) {
  if (!t.pending) return _State.done;
  final today = localDayOf(now);
  if (t.row.dueDate.compareTo(today) < 0) return _State.late;
  if (t.row.dueDate == today) {
    final hm =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
    if (t.row.pickupTime.compareTo(hm) < 0) return _State.late;
  }
  return _State.pending;
}

/// What the customer still pays at pickup, after their balance.
int _toCollect(TillTicket t) =>
    (t.row.totalCents - t.balanceCents).clamp(0, 1 << 31);

String _lineText(AppLocalizations l10n, Map<String, dynamic> l) {
  final v = '${l['variantName'] ?? ''}';
  final name = v.isEmpty || v == 'Pieza'
      ? '${l['productName']}'
      : '${l['productName']} · $v';
  return l10n.ordersLine(name, l['quantity'] as int);
}

/// Pedidos on the till (M6 brief 5, redesigned in M25): the day's orders by
/// pickup time with their state, a panel to hand one over or take money,
/// and new orders from the same product grid as Ventas. Works offline from
/// the pulled tickets; taking or editing an order needs the server.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  _Day _day = _Day.today;
  _State? _filter;
  String _query = '';
  String? _selectedId;

  bool _onDay(TillTicket t, DateTime now) {
    final today = localDayOf(now);
    final tomorrow = localDayOf(now.add(const Duration(days: 1)));
    return switch (_day) {
      // Yesterday's leftovers still waiting count as today's, late.
      _Day.today =>
        t.row.dueDate == today ||
            (t.row.dueDate.compareTo(today) < 0 && t.pending),
      _Day.tomorrow => t.row.dueDate == tomorrow,
      _Day.later => t.row.dueDate.compareTo(tomorrow) > 0,
    };
  }

  bool _matches(TillTicket t) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return t.row.customerName.toLowerCase().contains(q) ||
        (t.row.customerPhone ?? '').replaceAll(' ', '').contains(q) ||
        t.lines.any((l) => '${l['productName']}'.toLowerCase().contains(q));
  }

  Future<void> _newOrder() async {
    if (await startOrder(context)) refreshTickets(ref);
  }

  Future<void> _customers() async {
    final l10n = AppLocalizations.of(context)!;
    final mayManage =
        ref.read(tillSessionProvider)?.hasPermission('orders.manage') == true;
    final c = await showDialog<Customer>(
      context: context,
      builder: (_) =>
          CustomerPickerDialog(title: l10n.pdCustomers, allowNew: mayManage),
    );
    if (c == null || !mounted) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                l10n.pdCustomerActions(c.name),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ListTile(
              key: const Key('customer-action-prepay'),
              leading: const Icon(Icons.payments_outlined),
              title: Text(l10n.ordersPrepay),
              onTap: () => Navigator.of(context).pop('prepay'),
            ),
            if (mayManage)
              ListTile(
                key: const Key('customer-action-order'),
                leading: const Icon(Icons.add_shopping_cart_outlined),
                title: Text(l10n.pdNew),
                onTap: () => Navigator.of(context).pop('order'),
              ),
            if (mayManage)
              ListTile(
                key: const Key('customer-action-edit'),
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.pdEditCustomerTitle),
                onTap: () => Navigator.of(context).pop('edit'),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'prepay':
        await _prepay(
          customerId: c.id,
          customerName: c.name,
          balanceCents: c.balanceCents,
        );
      case 'order':
        if (await startOrder(context, customer: c)) refreshTickets(ref);
      case 'edit':
        await editCustomer(context, c);
    }
  }

  Future<void> _prepay({
    required String customerId,
    required String customerName,
    required int balanceCents,
    int? suggested,
    List<String> orderLines = const [],
  }) async {
    final l10n = AppLocalizations.of(context)!;
    if (!await hasOpenShift(context, ref) || !mounted) return;
    final amount = await showDialog<int>(
      context: context,
      builder: (_) => AmountDialog(
        title: l10n.ordersPrepayTitle(customerName),
        initialCents: suggested,
      ),
    );
    if (amount == null || !mounted) return;
    await recordPrepayment(
      context,
      ref,
      customerId: customerId,
      customerName: customerName,
      balanceCents: balanceCents,
      amountCents: amount,
      orderLines: orderLines,
    );
  }

  /// Entregar, or collect what is missing first and then hand it over.
  Future<void> _deliver(TillTicket t) async {
    final l10n = AppLocalizations.of(context)!;
    final missing = _toCollect(t);
    if (missing > 0) {
      if (!await hasOpenShift(context, ref) || !mounted) return;
      final amount = await showDialog<int>(
        context: context,
        builder: (_) => AmountDialog(
          title: l10n.ordersPrepayTitle(t.row.customerName),
          initialCents: missing,
          confirmLabel: l10n.pdCollectAndHandOver(formatCents(missing)),
        ),
      );
      if (amount == null || !mounted) return;
      final ok = await recordPrepayment(
        context,
        ref,
        customerId: t.row.customerId,
        customerName: t.row.customerName,
        balanceCents: t.balanceCents,
        amountCents: amount,
        orderLines: [for (final l in t.lines) _lineText(l10n, l)],
      );
      if (!ok || !mounted) return;
    }
    await handOverTicket(context, ref, t);
  }

  Future<void> _editOrder(TillTicket t) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    CustomerOrder order;
    try {
      order = await ref
          .read(restClientProvider)
          .orders
          .getOrder(orderId: t.row.orderId);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.pdNeedsServer)));
      return;
    }
    if (!mounted) return;
    if (await showOrderChange(context, order)) refreshTickets(ref);
  }

  Future<void> _editCustomerOf(TillTicket t) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final c = await ref
          .read(restClientProvider)
          .orders
          .getCustomer(customerId: t.row.customerId);
      if (!mounted) return;
      final saved = await editCustomer(
        context,
        Customer(
          id: c.id,
          name: c.name,
          phone: c.phone,
          rfc: c.rfc,
          notes: c.notes,
          isActive: c.isActive,
          balanceCents: c.balanceCents,
        ),
      );
      if (saved != null) {
        try {
          await ref.read(ordersRepositoryProvider).pull();
        } catch (_) {}
        refreshTickets(ref);
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.ordersNeedsServer)));
    }
  }

  Widget _pill(String label, bool on, VoidCallback tap, {Key? key}) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: ChoiceChip(
      key: key,
      label: Text(label),
      selected: on,
      showCheckmark: false,
      onSelected: (_) => tap(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(tillSessionProvider);
    final mayManage = session?.hasPermission('orders.manage') == true;
    final mayPrepay = session?.hasPermission('orders.pickup') == true;
    final now = ref.watch(saleClockProvider)();
    final all = ref.watch(upcomingTicketsProvider).value ?? const [];
    final today = localDayOf(now);
    final tomorrow = localDayOf(now.add(const Duration(days: 1)));
    final countToday = all
        .where((t) => t.row.dueDate == today || _stateOf(t, now) == _State.late)
        .length;
    final countTomorrow = all.where((t) => t.row.dueDate == tomorrow).length;
    final countLater = all
        .where((t) => t.row.dueDate.compareTo(tomorrow) > 0)
        .length;

    final ofDay = [
      for (final t in all)
        if (_onDay(t, now) && _matches(t)) t,
    ];
    final counts = {
      for (final s in _State.values)
        s: ofDay.where((t) => _stateOf(t, now) == s).length,
    };
    final shown = [
      for (final t in ofDay)
        if (_filter == null || _stateOf(t, now) == _filter) t,
    ];
    final selected =
        shown.where((t) => t.row.id == _selectedId).firstOrNull ??
        shown.where((t) => t.pending).firstOrNull ??
        shown.firstOrNull;

    return Row(
      key: const Key('orders-screen'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.pdTitle,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (mayPrepay)
                      OutlinedButton.icon(
                        key: const Key('prepay-other'),
                        icon: const Icon(Icons.person_search_outlined),
                        label: Text(l10n.pdCustomers),
                        onPressed: _customers,
                      ),
                    if (mayManage) ...[
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          key: const Key('orders-take'),
                          icon: const Icon(Icons.add),
                          label: Text(l10n.pdNew),
                          onPressed: _newOrder,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SegmentedButton<_Day>(
                      key: const Key('orders-day'),
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: _Day.today,
                          label: Text(l10n.pdToday('$countToday')),
                        ),
                        ButtonSegment(
                          value: _Day.tomorrow,
                          label: Text(l10n.pdTomorrow('$countTomorrow')),
                        ),
                        ButtonSegment(
                          value: _Day.later,
                          label: Text(l10n.pdLater('$countLater')),
                        ),
                      ],
                      selected: {_day},
                      onSelectionChanged: (s) => setState(() {
                        _day = s.first;
                        _filter = null;
                        _selectedId = null;
                      }),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        key: const Key('orders-search'),
                        decoration: InputDecoration(
                          isDense: true,
                          prefixIcon: const Icon(Icons.search, size: 20),
                          hintText: l10n.pdSearch,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 6,
                  children: [
                    _pill(
                      l10n.pdLateCount('${counts[_State.late]}'),
                      _filter == _State.late,
                      () => setState(
                        () => _filter = _filter == _State.late
                            ? null
                            : _State.late,
                      ),
                      key: const Key('orders-filter-late'),
                    ),
                    _pill(
                      l10n.pdPendingCount('${counts[_State.pending]}'),
                      _filter == _State.pending,
                      () => setState(
                        () => _filter = _filter == _State.pending
                            ? null
                            : _State.pending,
                      ),
                      key: const Key('orders-filter-pending'),
                    ),
                    _pill(
                      l10n.pdDoneCount('${counts[_State.done]}'),
                      _filter == _State.done,
                      () => setState(
                        () => _filter = _filter == _State.done
                            ? null
                            : _State.done,
                      ),
                      key: const Key('orders-filter-done'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: shown.isEmpty
                      ? Center(
                          child: Text(
                            ofDay.isEmpty && _query.isEmpty
                                ? (_day == _Day.today
                                      ? l10n.ordersEmpty
                                      : l10n.pdNothing)
                                : l10n.pdNoMatch,
                            key: const Key('orders-empty'),
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : ListView.separated(
                          key: const Key('orders-list'),
                          padding: const EdgeInsets.only(bottom: 20),
                          itemCount: shown.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final t = shown[i];
                            return _TicketRow(
                              ticket: t,
                              state: _stateOf(t, now),
                              now: now,
                              showDay: _day != _Day.today,
                              selected: t.row.id == selected?.row.id,
                              onTap: () =>
                                  setState(() => _selectedId = t.row.id),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 1, color: AppColors.surfaceHighlight),
        SizedBox(
          width: 400,
          child: selected == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.pdPickOne,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                )
              : _TicketPanel(
                  key: ValueKey('panel-${selected.row.id}'),
                  ticket: selected,
                  state: _stateOf(selected, now),
                  now: now,
                  mayManage: mayManage,
                  mayPrepay: mayPrepay,
                  onDeliver: () => _deliver(selected),
                  onPrepay: () => _prepay(
                    customerId: selected.row.customerId,
                    customerName: selected.row.customerName,
                    balanceCents: selected.balanceCents,
                    orderLines: [
                      for (final l in selected.lines) _lineText(l10n, l),
                    ],
                  ),
                  onEditOrder: () => _editOrder(selected),
                  onEditCustomer: () => _editCustomerOf(selected),
                ),
        ),
      ],
    );
  }
}

Widget _stateChip(AppLocalizations l10n, _State s, {Key? key}) {
  final (label, fg, bg) = switch (s) {
    _State.late => (l10n.pdLate, AppColors.alertRed, AppColors.alertRedBg),
    _State.pending => (
      l10n.pdPending,
      AppColors.warningOrange,
      const Color(0xFFFFFAEB),
    ),
    _State.done => (
      l10n.pdDone,
      AppColors.successGreen,
      AppColors.successGreenBg,
    ),
  };
  return Container(
    key: key,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12.5),
    ),
  );
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({
    required this.ticket,
    required this.state,
    required this.now,
    required this.showDay,
    required this.selected,
    required this.onTap,
  });

  final TillTicket ticket;
  final _State state;
  final DateTime now;
  final bool showDay;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = ticket;
    final collect = _toCollect(t);
    final favor = t.balanceCents - t.row.totalCents;
    return Material(
      key: Key('ticket-${t.row.id}'),
      color: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? AppColors.primaryAmber : AppColors.surfaceHighlight,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.row.pickupTime,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (showDay)
                      Text(
                        shortDay(l10n, DateTime.parse(t.row.dueDate), now),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.row.customerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      [for (final l in t.lines) _lineText(l10n, l)].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatCents(t.row.totalCents),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    !t.pending
                        ? l10n.pdPaid
                        : collect > 0
                        ? l10n.pdOwes(formatCents(collect))
                        : favor > 0
                        ? l10n.pdFavor(formatCents(favor))
                        : l10n.pdPaid,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: t.pending && collect > 0
                          ? AppColors.alertRed
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 116,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _stateChip(
                    l10n,
                    state,
                    key: Key(
                      t.pending ? 'state-${t.row.id}' : 'handed-${t.row.id}',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketPanel extends ConsumerStatefulWidget {
  const _TicketPanel({
    super.key,
    required this.ticket,
    required this.state,
    required this.now,
    required this.mayManage,
    required this.mayPrepay,
    required this.onDeliver,
    required this.onPrepay,
    required this.onEditOrder,
    required this.onEditCustomer,
  });

  final TillTicket ticket;
  final _State state;
  final DateTime now;
  final bool mayManage;
  final bool mayPrepay;
  final VoidCallback onDeliver;
  final VoidCallback onPrepay;
  final VoidCallback onEditOrder;
  final VoidCallback onEditCustomer;

  @override
  ConsumerState<_TicketPanel> createState() => _TicketPanelState();
}

class _TicketPanelState extends ConsumerState<_TicketPanel> {
  /// The order's note and schedule, when the server answers; the ticket
  /// itself works offline without them.
  CustomerOrder? _order;

  @override
  void initState() {
    super.initState();
    ref
        .read(restClientProvider)
        .orders
        .getOrder(orderId: widget.ticket.row.orderId)
        .then((o) {
          if (mounted) setState(() => _order = o);
        })
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = widget.ticket;
    final collect = _toCollect(t);
    final low = t.pending && t.balanceCents < t.row.totalCents;
    final o = _order;
    String? schedule;
    if (o != null) {
      if (o.kind == OrderKind.standing) {
        final letters = l10n.ordersWeekdayLetters.split(',');
        schedule = l10n.pdWeekly(
          [
            for (var i = 0; i < 7; i++)
              if (o.weekdays & (1 << i) != 0) letters[i],
          ].join(' '),
        );
      } else {
        schedule = l10n.pdOnce;
      }
    }
    Widget money(String a, String b, {bool big = false, Key? key, Color? c}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  a,
                  style: TextStyle(
                    fontSize: big ? 20 : 15,
                    fontWeight: big ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
              Text(
                b,
                key: key,
                style: TextStyle(
                  fontSize: big ? 20 : 15,
                  fontWeight: big ? FontWeight.w700 : FontWeight.w600,
                  color: c,
                ),
              ),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        key: const Key('order-panel'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.pdDayTime(
                    shortDay(l10n, DateTime.parse(t.row.dueDate), widget.now),
                    t.row.pickupTime,
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              _stateChip(l10n, widget.state),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            decoration: BoxDecoration(
              color: AppColors.backgroundDeep,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                CustomerBadge(name: t.row.customerName, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.row.customerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        [
                          if (t.row.customerPhone != null) t.row.customerPhone!,
                          ?schedule,
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.mayManage)
                  OutlinedButton.icon(
                    key: Key('edit-customer-${t.row.id}'),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(l10n.pdEditCustomer),
                    onPressed: widget.onEditCustomer,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.ordersProducts,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView(
              children: [
                for (final l in t.lines)
                  money(
                    _lineText(l10n, l),
                    formatCents(
                      (l['unitPriceCents'] as int) * (l['quantity'] as int),
                    ),
                  ),
                if (o?.note != null && o!.note!.trim().isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFAEB),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      l10n.pdNote(o.note!),
                      key: const Key('order-note'),
                      style: const TextStyle(color: AppColors.warningOrange),
                    ),
                  ),
                const Divider(height: 24),
                money(l10n.pdTotal, formatCents(t.row.totalCents)),
                money(
                  l10n.pdBalanceFavor,
                  formatCents(t.balanceCents),
                  key: Key('balance-${t.row.id}'),
                  c: low ? AppColors.alertRed : null,
                ),
                if (low)
                  Text(
                    l10n.ordersLowBalance,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.alertRed,
                    ),
                  ),
                if (t.pending)
                  money(
                    l10n.pdToCollect,
                    formatCents(collect),
                    big: true,
                    key: Key('collect-${t.row.id}'),
                  ),
              ],
            ),
          ),
          if (t.pending && widget.mayPrepay)
            SizedBox(
              height: 56,
              child: FilledButton(
                key: Key('handover-${t.row.id}'),
                onPressed: widget.onDeliver,
                child: Text(
                  collect > 0
                      ? l10n.pdCollectAndHandOver(formatCents(collect))
                      : l10n.pdHandOver,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.mayPrepay)
                Expanded(
                  child: OutlinedButton(
                    key: Key('prepay-${t.row.id}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: widget.onPrepay,
                    child: Text(l10n.ordersPrepay),
                  ),
                ),
              if (widget.mayManage && t.pending) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    key: Key('change-order-${t.row.id}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: widget.onEditOrder,
                    child: Text(l10n.ocTitle),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
