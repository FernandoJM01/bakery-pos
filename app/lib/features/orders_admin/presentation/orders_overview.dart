import 'dart:convert';

import 'package:bakery_pos/core/api/generated/models/customer.dart';
import 'package:bakery_pos/core/api/generated/models/customer_detail.dart';
import 'package:bakery_pos/core/api/generated/models/customer_order.dart';
import 'package:bakery_pos/core/api/generated/models/order_status.dart';
import 'package:bakery_pos/core/api/generated/models/v1_orders_order_id_pause_request_body.dart';
import 'package:bakery_pos/core/api/generated/models/v1_orders_order_id_skips_request_body.dart';
import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/download/save_file.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/customers_overview.dart';
import 'orders_admin_screen.dart';

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "lun 21 dic" from YYYY-MM-DD.
String shortDay(AppLocalizations l10n, String day) {
  final d = DateTime.parse(day);
  final wd = l10n.oaWeekdaysShort.split(',')[d.weekday - 1];
  final mo = l10n.oaMonthsShort.split(',')[d.month - 1];
  return '$wd ${d.day} $mo';
}

/// When the customer next picks up: "Hoy 07:00", "Mañana 07:00",
/// "lun 21 dic 07:00", or a dash.
String nextPickupLabel(AppLocalizations l10n, CustomerRow c, String today) {
  final date = c.nextDate, time = c.nextTime;
  if (date == null || time == null) return '—';
  if (date == today) return l10n.oaNextToday(time);
  final tomorrow = _iso(DateTime.parse(today).add(const Duration(days: 1)));
  if (date == tomorrow) return l10n.oaNextTomorrow(time);
  return l10n.oaNextOn(shortDay(l10n, date), time);
}

String orderStateLabel(AppLocalizations l10n, CustomerRow c) =>
    switch (c.orderState) {
      OrderState.active => l10n.oaStateActive,
      OrderState.paused =>
        c.pausedUntil == null
            ? l10n.oaStatePaused
            : l10n.oaStatePausedUntil(shortDay(l10n, c.pausedUntil!)),
      OrderState.none => l10n.oaStateNone,
    };

String balanceLabel(AppLocalizations l10n, int cents) => cents < 0
    ? l10n.oaOwes(formatCents(-cents))
    : cents > 0
    ? l10n.oaInFavor(formatCents(cents))
    : l10n.oaUpToDate;

String _initials(String name) => name
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => w.characters.first.toUpperCase())
    .join();

/// The list as a CSV file, as shown: one row per customer, the balance as
/// a signed number. Starts with a BOM so Excel reads the accents.
Uint8List customersCsv(
  AppLocalizations l10n,
  List<CustomerRow> rows,
  String today,
) {
  final lines = [
    l10n.oaCsvHeader,
    for (final c in rows)
      [
        c.name,
        c.phone ?? '',
        weekdayLetters(l10n, c.standingWeekdays),
        nextPickupLabel(l10n, c, today),
        orderStateLabel(l10n, c),
        (c.balanceCents / 100).toStringAsFixed(2),
      ].map(csvCell).join(','),
  ];
  return Uint8List.fromList([
    0xEF,
    0xBB,
    0xBF,
    ...utf8.encode('${lines.join('\r\n')}\r\n'),
  ]);
}

enum _Filter { all, owing, standing, today, paused }

/// Table or cards, kept while the back office is open.
bool _cardsView = false;

/// Back office Pedidos (M28 redesign of M6 brief 5): the figures, customers
/// as a table or cards with their standing days, next pickup, state and
/// balance, and the chosen customer beside the list.
class OrdersAdminScreen extends ConsumerStatefulWidget {
  const OrdersAdminScreen({super.key});

  @override
  ConsumerState<OrdersAdminScreen> createState() => _OrdersAdminScreenState();
}

class _OrdersAdminScreenState extends ConsumerState<OrdersAdminScreen> {
  final _q = TextEditingController();
  late Future<List<CustomerRow>> _rows = _loadRows();
  late Future<CustomersSummary> _summary = _loadSummary();
  _Filter _filter = _Filter.all;
  String? _selected;

  Future<List<CustomerRow>> _loadRows() => ref
      .read(customersApiProvider)
      .list(q: _q.text.trim().isEmpty ? null : _q.text.trim());

  Future<CustomersSummary> _loadSummary() =>
      ref.read(customersApiProvider).summary();

  void _reload() => setState(() {
    _rows = _loadRows();
    _summary = _loadSummary();
  });

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  String get _today => _iso(DateTime.now());

  List<CustomerRow> _filtered(List<CustomerRow> rows, String today) => [
    for (final c in rows)
      if (switch (_filter) {
        _Filter.all => true,
        _Filter.owing => c.owes,
        _Filter.standing => c.standingWeekdays != 0,
        _Filter.today => c.nextDate == today,
        _Filter.paused => c.orderState == OrderState.paused,
      })
        c,
  ];

  Future<void> _newCustomer() async {
    final created = await showDialog<Customer>(
      context: context,
      builder: (_) => const CustomerFormDialog(),
    );
    if (created != null) _reload();
  }

  Future<void> _open(CustomerRow c, bool wide) async {
    if (wide) {
      setState(() => _selected = c.id);
      return;
    }
    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (context) => AdminDialog(
        maxWidth: 520,
        maxHeight: 720,
        child: CustomerPanel(
          customerId: c.id,
          onChanged: _reload,
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  Future<void> _export(List<CustomerRow> rows, String today) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final name = 'clientes-pedidos-$today.csv';
    final bytes = customersCsv(l10n, rows, today);
    try {
      await saveFile(name, bytes, 'text/csv');
      messenger.showSnackBar(SnackBar(content: Text(l10n.oaExported(name))));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<CustomersSummary>(
      future: _summary,
      builder: (context, summarySnap) {
        final summary = summarySnap.data;
        final today = summary?.today ?? _today;
        return FutureBuilder<List<CustomerRow>>(
          future: _rows,
          builder: (context, snap) {
            final rows = snap.hasData ? _filtered(snap.data!, today) : null;
            if (isAdminPhone(context)) {
              return _phone(context, snap, rows, summary, today);
            }
            return Scaffold(
              backgroundColor: BoColors.page,
              appBar: AppBar(
                title: Text(l10n.navOrders),
                actions: [
                  OutlinedButton.icon(
                    key: const Key('customers-export'),
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: Text(l10n.oaExport),
                    onPressed: rows == null || rows.isEmpty
                        ? null
                        : () => _export(rows, today),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    key: const Key('customer-new'),
                    icon: const Icon(Icons.person_add_alt, size: 18),
                    label: Text(l10n.ordersNewCustomer),
                    onPressed: _newCustomer,
                  ),
                  const SizedBox(width: 16),
                ],
              ),
              body: LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth >= 1100;
                  final list = _list(context, snap, rows, today, wide);
                  final main = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (summary != null) _Kpis(summary),
                      const SizedBox(height: 14),
                      _bar(context, snap.data, today),
                      const SizedBox(height: 12),
                      Expanded(child: list),
                    ],
                  );
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: main),
                              const SizedBox(width: 16),
                              SizedBox(
                                width: 400,
                                child: _Box(
                                  child: _selected == null
                                      ? Center(
                                          child: Padding(
                                            padding: const EdgeInsets.all(24),
                                            child: Text(
                                              l10n.oaPickCustomer,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: BoColors.muted,
                                              ),
                                            ),
                                          ),
                                        )
                                      : CustomerPanel(
                                          key: ValueKey(_selected),
                                          customerId: _selected!,
                                          onChanged: _reload,
                                          onClose: () =>
                                              setState(() => _selected = null),
                                        ),
                                ),
                              ),
                            ],
                          )
                        : main,
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  /// The phone page: buttons, figures two by two, the search with the
  /// filters in a sheet, and one row per customer that opens their card on
  /// the whole screen.
  Widget _phone(
    BuildContext context,
    AsyncSnapshot<List<CustomerRow>> snap,
    List<CustomerRow>? rows,
    CustomersSummary? summary,
    String today,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final all = snap.data;
    int count(_Filter f) {
      if (all == null) return 0;
      final keep = _filter;
      _filter = f;
      final n = _filtered(all, today).length;
      _filter = keep;
      return n;
    }

    final filters = [
      (_Filter.all, l10n.oaFilterAll),
      (_Filter.owing, l10n.oaFilterOwing),
      (_Filter.standing, l10n.oaFilterStanding),
      (_Filter.today, l10n.oaFilterToday),
      (_Filter.paused, l10n.oaFilterPaused),
    ];
    Widget list;
    if (snap.hasError) {
      list = AdminErrorBanner(message: commonAdminError(l10n, snap.error!));
    } else if (rows == null) {
      list = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (all!.isEmpty || rows.isEmpty) {
      list = Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            all.isEmpty ? l10n.ordersNoCustomers : l10n.oaNoMatches,
            key: all.isEmpty ? const Key('customers-empty') : null,
            style: const TextStyle(color: BoColors.muted),
          ),
        ),
      );
    } else {
      list = _Box(
        child: Column(
          key: const Key('customers-list'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, c) in rows.indexed)
              AdminListRow(
                key: Key('customer-${c.id}'),
                leading: _Avatar(c.name, size: 40),
                title: c.name,
                subtitle: c.phone,
                trailing: nextPickupLabel(l10n, c, today),
                trailingBelow: _balancePill(l10n, c.balanceCents),
                showDivider: i > 0,
                onTap: () => _open(c, false),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: BoColors.page,
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            AdminPageHeader(
              title: l10n.navOrders,
              actions: [
                IconButton(
                  key: const Key('customers-export'),
                  icon: const Icon(Icons.download_outlined),
                  tooltip: l10n.oaExport,
                  onPressed: rows == null || rows.isEmpty
                      ? null
                      : () => _export(rows, today),
                ),
                FilledButton.icon(
                  key: const Key('customer-new'),
                  icon: const Icon(Icons.person_add_alt, size: 18),
                  label: Text(l10n.ordersNewCustomer),
                  onPressed: _newCustomer,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (summary != null) ...[
              _Kpis(summary),
              const SizedBox(height: 12),
            ],
            AdminFilterBar(
              key: const Key('customers-filter-bar'),
              activeCount: _filter == _Filter.all ? 0 : 1,
              onClear: () => setState(() => _filter = _Filter.all),
              leading: SizedBox(
                height: 44,
                child: TextField(
                  key: const Key('customers-search'),
                  controller: _q,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _reload(),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: BoColors.surface,
                    hintText: l10n.ordersSearchCustomer,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: const BorderSide(color: BoColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: const BorderSide(color: BoColors.border),
                    ),
                  ),
                ),
              ),
              builder: (_) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (f, label) in filters)
                    ChoiceChip(
                      key: Key('customers-filter-${f.name}'),
                      label: Text(l10n.oaFilterCount(label, count(f))),
                      selected: _filter == f,
                      showCheckmark: false,
                      selectedColor: BoColors.ink,
                      labelStyle: TextStyle(
                        color: _filter == f ? Colors.white : BoColors.body,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            list,
          ],
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, List<CustomerRow>? all, String today) {
    final l10n = AppLocalizations.of(context)!;
    int count(_Filter f) {
      if (all == null) return 0;
      final keep = _filter;
      _filter = f;
      final n = _filtered(all, today).length;
      _filter = keep;
      return n;
    }

    final filters = [
      (_Filter.all, l10n.oaFilterAll),
      (_Filter.owing, l10n.oaFilterOwing),
      (_Filter.standing, l10n.oaFilterStanding),
      (_Filter.today, l10n.oaFilterToday),
      (_Filter.paused, l10n.oaFilterPaused),
    ];
    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 260,
          child: TextField(
            key: const Key('customers-search'),
            controller: _q,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _reload(),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: BoColors.surface,
              hintText: l10n.ordersSearchCustomer,
              prefixIcon: const Icon(Icons.search, size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: BoColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: BoColors.border),
              ),
            ),
          ),
        ),
        for (final (f, label) in filters)
          ChoiceChip(
            key: Key('customers-filter-${f.name}'),
            label: Text(l10n.oaFilterCount(label, count(f))),
            selected: _filter == f,
            showCheckmark: false,
            selectedColor: BoColors.ink,
            labelStyle: TextStyle(
              color: _filter == f ? Colors.white : BoColors.body,
              fontWeight: FontWeight.w600,
            ),
            onSelected: (_) => setState(() => _filter = f),
          ),
      ],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: chips),
        const SizedBox(width: 8),
        SegmentedButton<bool>(
          key: const Key('customers-view'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: false,
              icon: const Icon(Icons.table_rows_outlined, size: 18),
              label: Text(l10n.oaViewTable),
            ),
            ButtonSegment(
              value: true,
              icon: const Icon(Icons.grid_view_outlined, size: 18),
              label: Text(l10n.oaViewCards),
            ),
          ],
          selected: {_cardsView},
          onSelectionChanged: (s) => setState(() => _cardsView = s.first),
        ),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    AsyncSnapshot<List<CustomerRow>> snap,
    List<CustomerRow>? rows,
    String today,
    bool wide,
  ) {
    final l10n = AppLocalizations.of(context)!;
    if (snap.hasError) {
      return Align(
        alignment: Alignment.topCenter,
        child: AdminErrorBanner(message: commonAdminError(l10n, snap.error!)),
      );
    }
    if (rows == null) return const Center(child: CircularProgressIndicator());
    if (snap.data!.isEmpty) {
      return Center(
        child: Text(l10n.ordersNoCustomers, key: const Key('customers-empty')),
      );
    }
    if (rows.isEmpty) {
      return Center(
        child: Text(
          l10n.oaNoMatches,
          style: const TextStyle(color: BoColors.muted),
        ),
      );
    }
    if (_cardsView) {
      return LayoutBuilder(
        builder: (context, box) {
          final n = (box.maxWidth / 300).floor().clamp(1, 6);
          final w = (box.maxWidth - (n - 1) * 12) / n;
          return SingleChildScrollView(
            key: const Key('customers-list'),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final c in rows)
                  SizedBox(
                    width: w,
                    child: _CustomerCard(
                      key: Key('customer-${c.id}'),
                      c: c,
                      today: today,
                      selected: c.id == _selected,
                      onTap: () => _open(c, wide),
                    ),
                  ),
              ],
            ),
          );
        },
      );
    }
    return _Box(
      child: Column(
        children: [
          const _TableHeader(),
          Expanded(
            child: ListView.separated(
              key: const Key('customers-list'),
              itemCount: rows.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: BoColors.divider),
              itemBuilder: (context, i) => _CustomerTableRow(
                key: Key('customer-${rows[i].id}'),
                c: rows[i],
                today: today,
                selected: rows[i].id == _selected,
                onTap: () => _open(rows[i], wide),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: BoColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: BoColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class _Kpis extends StatelessWidget {
  const _Kpis(this.s);
  final CustomersSummary s;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final phone = isAdminPhone(context);
    Widget tile(
      String key,
      String title,
      String value,
      String sub, {
      bool bad = false,
    }) => _Fill(
      fill: !phone,
      child: Container(
        key: Key(key),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: BoColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: BoColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: BoColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: bad ? BoColors.danger : BoColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: BoColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
    final tiles = [
      tile(
        'kpi-customers',
        l10n.oaKpiCustomers,
        '${s.customers}',
        l10n.oaKpiCustomersSub(s.standingCustomers),
      ),
      const SizedBox(width: 12),
      tile(
        'kpi-owed',
        l10n.oaKpiOwed,
        formatCents(s.owedCents),
        l10n.oaKpiOwedSub(s.owingCustomers),
        bad: s.owedCents > 0,
      ),
      const SizedBox(width: 12),
      tile(
        'kpi-today',
        l10n.oaKpiToday,
        '${s.todayOrders}',
        l10n.oaKpiTodaySub(s.todayPickedUp, s.todayOrders - s.todayPickedUp),
      ),
      const SizedBox(width: 12),
      tile(
        'kpi-weekly',
        l10n.oaKpiWeekly,
        formatCents(s.weeklyCents),
        l10n.oaKpiWeeklySub,
      ),
    ];
    if (phone) {
      return AdminTileGrid(
        spacing: 8,
        children: [
          for (final t in tiles)
            if (t is! SizedBox) t,
        ],
      );
    }
    return Row(children: tiles);
  }
}

class _Fill extends StatelessWidget {
  const _Fill({required this.fill, required this.child});

  final bool fill;
  final Widget child;

  @override
  Widget build(BuildContext context) => fill ? Expanded(child: child) : child;
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.name, {this.size = 34});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: BoColors.accentSoft,
      shape: BoxShape.circle,
    ),
    child: Text(
      _initials(name),
      style: TextStyle(
        color: BoColors.accentInk,
        fontWeight: FontWeight.w700,
        fontSize: size * 0.38,
      ),
    ),
  );
}

/// The seven days, the standing ones filled.
class DayChips extends StatelessWidget {
  const DayChips(this.bits, {super.key});
  final int bits;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (bits == 0) return _Pill(l10n.oaNoStanding, _Tone.mute);
    final letters = l10n.ordersWeekdayLetters.split(',');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 7; i++)
          Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.only(right: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bits & (1 << i) != 0 ? BoColors.accent : BoColors.hover,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              letters[i],
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: bits & (1 << i) != 0 ? Colors.white : BoColors.disabled,
              ),
            ),
          ),
      ],
    );
  }
}

enum _Tone { ok, warn, bad, mute }

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.tone);
  final String text;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      _Tone.ok => (BoColors.successBg, BoColors.success),
      _Tone.warn => (BoColors.warningBg, BoColors.warning),
      _Tone.bad => (BoColors.dangerBg, BoColors.danger),
      _Tone.mute => (BoColors.hover, BoColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

Widget _statePill(AppLocalizations l10n, CustomerRow c) =>
    _Pill(orderStateLabel(l10n, c), switch (c.orderState) {
      OrderState.active => _Tone.ok,
      OrderState.paused => _Tone.warn,
      OrderState.none => _Tone.mute,
    });

Widget _balancePill(AppLocalizations l10n, int cents) =>
    _Pill(balanceLabel(l10n, cents), cents < 0 ? _Tone.bad : _Tone.ok);

const _flex = [4, 3, 2, 3, 2];

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cols = [
      l10n.oaColCustomer,
      l10n.oaColStanding,
      l10n.oaColNext,
      l10n.oaColState,
      l10n.oaColBalance,
    ];
    return Container(
      color: BoColors.header,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          for (final (i, c) in cols.indexed)
            Expanded(
              flex: _flex[i],
              child: Text(
                c,
                textAlign: i == cols.length - 1 ? TextAlign.end : null,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: BoColors.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CustomerTableRow extends StatelessWidget {
  const _CustomerTableRow({
    super.key,
    required this.c,
    required this.today,
    required this.selected,
    required this.onTap,
  });

  final CustomerRow c;
  final String today;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: selected ? BoColors.accentSoft : BoColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: selected ? BoColors.accent : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(13, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                flex: _flex[0],
                child: Row(
                  children: [
                    _Avatar(c.name),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: BoColors.ink,
                            ),
                          ),
                          if (c.phone != null)
                            Text(
                              c.phone!,
                              style: const TextStyle(
                                color: BoColors.muted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: _flex[1],
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DayChips(c.standingWeekdays),
                  ),
                ),
              ),
              Expanded(
                flex: _flex[2],
                child: Text(nextPickupLabel(l10n, c, today)),
              ),
              Expanded(
                flex: _flex[3],
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _statePill(l10n, c),
                ),
              ),
              Expanded(
                flex: _flex[4],
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _balancePill(l10n, c.balanceCents),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({
    super.key,
    required this.c,
    required this.today,
    required this.selected,
    required this.onTap,
  });

  final CustomerRow c;
  final String today;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: BoColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? BoColors.accent : BoColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Avatar(c.name),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          c.phone ?? '',
                          style: const TextStyle(
                            color: BoColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.oaColBalance,
                          style: const TextStyle(
                            color: BoColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          c.owes
                              ? formatCents(-c.balanceCents)
                              : balanceLabel(l10n, c.balanceCents),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: c.owes ? BoColors.danger : BoColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _statePill(l10n, c),
                ],
              ),
              const Divider(height: 20, color: BoColors.divider),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: DayChips(c.standingWeekdays),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.oaColNext,
                      style: const TextStyle(
                        color: BoColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    nextPickupLabel(l10n, c, today),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One customer: balance with Registrar pago, their orders with what can
/// change on each, and the last movements (M28).
class CustomerPanel extends ConsumerStatefulWidget {
  const CustomerPanel({
    super.key,
    required this.customerId,
    required this.onChanged,
    this.onClose,
  });

  final String customerId;

  /// Something changed that the list shows (balance, orders, name).
  final VoidCallback onChanged;
  final VoidCallback? onClose;

  @override
  ConsumerState<CustomerPanel> createState() => _CustomerPanelState();
}

class _CustomerPanelState extends ConsumerState<CustomerPanel> {
  late Future<(CustomerDetail, Map<String, EntryExtra>)> _detail = _load();

  Future<(CustomerDetail, Map<String, EntryExtra>)> _load() async {
    final raw = await ref.read(customersApiProvider).detail(widget.customerId);
    final extras = <String, EntryExtra>{
      for (final e in (raw['entries'] as List? ?? const []))
        (e as Map)['id'] as String: (
          method: e['method'] as String?,
          note: e['note'] as String?,
        ),
    };
    return (CustomerDetail.fromJson(raw), extras);
  }

  void _reload({bool listToo = true}) {
    setState(() {
      _detail = _load();
    });
    if (listToo) widget.onChanged();
  }

  Future<void> _act(Future<Object?> Function() call) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await call();
      _reload();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
    }
  }

  Future<String?> _pickDay() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
    );
    return d == null ? null : _iso(d);
  }

  String _method(AppLocalizations l10n, String m) => switch (m) {
    'TRANSFER' => l10n.oaMethodTransfer,
    'CARD' => l10n.oaMethodCard,
    _ => l10n.oaMethodCash,
  };

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: BoColors.muted,
      ),
    ),
  );

  Widget _orderTile(CustomerOrder o) {
    final l10n = AppLocalizations.of(context)!;
    final api = ref.read(restClientProvider).orders;
    final ended = o.status == OrderStatus.ended;
    return Container(
      key: Key('order-${o.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: BoColors.border),
        color: ended ? BoColors.header : BoColors.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.ordersScheduleStatus(
              orderSchedule(l10n, o),
              orderStatusLabel(l10n, o),
            ),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: ended ? BoColors.muted : BoColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          for (final l in o.lines)
            Text(
              l10n.ordersLine(l.productName, l.quantity),
              style: const TextStyle(color: BoColors.body),
            ),
          if (!ended) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  key: Key('order-skip-${o.id}'),
                  label: Text(l10n.ordersSkipDay),
                  onPressed: () async {
                    final day = await _pickDay();
                    if (day == null) return;
                    await _act(
                      () => api.skipOrderDate(
                        orderId: o.id,
                        body: V1OrdersOrderIdSkipsRequestBody(date: day),
                      ),
                    );
                  },
                ),
                if (o.status == OrderStatus.paused)
                  ActionChip(
                    key: Key('order-resume-${o.id}'),
                    label: Text(l10n.ordersResume),
                    onPressed: () => _act(() => api.resumeOrder(orderId: o.id)),
                  )
                else
                  ActionChip(
                    key: Key('order-pause-${o.id}'),
                    label: Text(l10n.ordersPause),
                    onPressed: () async {
                      final day = await _pickDay();
                      if (day == null) return;
                      await _act(
                        () => api.pauseOrder(
                          orderId: o.id,
                          body: V1OrdersOrderIdPauseRequestBody(from: day),
                        ),
                      );
                    },
                  ),
                ActionChip(
                  key: Key('order-end-${o.id}'),
                  label: Text(l10n.ordersEnd),
                  onPressed: () => _act(() => api.endOrder(orderId: o.id)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<(CustomerDetail, Map<String, EntryExtra>)>(
      future: _detail,
      builder: (context, snap) {
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: AdminErrorBanner(
              message: commonAdminError(l10n, snap.error!),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final (c, extras) = snap.data!;
        final b = c.balanceCents;
        final (bg, fg, label) = b < 0
            ? (BoColors.dangerBg, BoColors.danger, l10n.oaBalanceOwes)
            : b > 0
            ? (BoColors.successBg, BoColors.success, l10n.oaBalanceFavor)
            : (BoColors.hover, BoColors.muted, l10n.oaBalanceZero);
        // Open orders first, ended ones after.
        final orders = [
          ...c.orders.where((o) => o.status != OrderStatus.ended),
          ...c.orders.where((o) => o.status == OrderStatus.ended),
        ];
        return ListView(
          key: const Key('customer-detail'),
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                _Avatar(c.name, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: BoColors.ink,
                        ),
                      ),
                      Text(
                        [
                          ?c.phone,
                          if (c.rfc != null) 'RFC ${c.rfc}',
                        ].join(' · '),
                        style: const TextStyle(color: BoColors.muted),
                      ),
                    ],
                  ),
                ),
                if (widget.onClose != null)
                  IconButton(
                    tooltip: l10n.commonClose,
                    icon: const Icon(Icons.close),
                    onPressed: widget.onClose,
                  ),
              ],
            ),
            if (c.notes != null && c.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(c.notes!, style: const TextStyle(color: BoColors.body)),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        formatCents(b.abs()),
                        key: const Key('customer-balance'),
                        style: TextStyle(
                          color: fg,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    key: const Key('customer-pay'),
                    icon: const Icon(Icons.payments_outlined, size: 18),
                    label: Text(l10n.oaPay),
                    onPressed: () async {
                      final paid = await showDialog<bool>(
                        context: context,
                        builder: (_) => PaymentDialog(
                          customerId: c.id,
                          customerName: c.name,
                          owedCents: b < 0 ? -b : 0,
                        ),
                      );
                      if (paid == true) _reload();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('order-new'),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l10n.ordersNewOrder),
                    onPressed: () async {
                      final saved = await showDialog<bool>(
                        context: context,
                        builder: (_) => OrderFormDialog(customerId: c.id),
                      );
                      if (saved == true) _reload();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('customer-edit'),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(l10n.pdEditCustomer),
                    onPressed: () async {
                      final saved = await showDialog<Customer>(
                        context: context,
                        builder: (_) => CustomerFormDialog(
                          customer: Customer(
                            id: c.id,
                            name: c.name,
                            phone: c.phone,
                            rfc: c.rfc,
                            notes: c.notes,
                            isActive: c.isActive,
                            balanceCents: c.balanceCents,
                          ),
                        ),
                      );
                      if (saved != null) _reload();
                    },
                  ),
                ),
              ],
            ),
            _section(l10n.oaOrdersTitle),
            if (orders.isEmpty)
              Text(
                l10n.oaNoOrders,
                style: const TextStyle(color: BoColors.muted),
              ),
            for (final o in orders) _orderTile(o),
            _section(l10n.oaMovementsTitle),
            if (c.entries.isEmpty)
              Text(
                l10n.oaNoMovements,
                style: const TextStyle(color: BoColors.muted),
              ),
            for (final e in c.entries.take(20))
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: BoColors.divider)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            extras[e.id]?.method == null
                                ? prepaidKindLabel(l10n, e.kind)
                                : l10n.oaEntryMethod(
                                    l10n.oaEntryPayment,
                                    _method(l10n, extras[e.id]!.method!),
                                  ),
                            style: const TextStyle(color: BoColors.ink),
                          ),
                          Text(
                            [
                              formatAdminDateTime(e.occurredAt),
                              ?extras[e.id]?.note,
                            ].join(' · '),
                            style: const TextStyle(
                              color: BoColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatCents(e.amountCents),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: e.amountCents < 0
                            ? BoColors.danger
                            : BoColors.success,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A payment taken in the back office (M28): how much, how it came in and
/// a note. It never goes into a shift's cash.
class PaymentDialog extends ConsumerStatefulWidget {
  const PaymentDialog({
    super.key,
    required this.customerId,
    required this.customerName,
    required this.owedCents,
  });

  final String customerId;
  final String customerName;
  final int owedCents;

  @override
  ConsumerState<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<PaymentDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  PaymentMethod _method = PaymentMethod.transfer;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final cents = parseCents(_amount.text.trim());
    if (cents == null || cents <= 0) {
      setState(() => _error = l10n.oaPayInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(customersApiProvider)
          .pay(
            widget.customerId,
            amountCents: cents,
            method: _method,
            note: _note.text,
          );
      messenger.showSnackBar(SnackBar(content: Text(l10n.oaPayDone)));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = commonAdminError(l10n, e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      key: const Key('pay-dialog'),
      title: Text(l10n.oaPayTitle(widget.customerName)),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.oaPayHint,
              style: const TextStyle(color: BoColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('pay-amount'),
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,$ ]')),
              ],
              decoration: InputDecoration(
                labelText: l10n.oaPayAmount,
                prefixText: r'$ ',
              ),
              onSubmitted: (_) => _save(),
            ),
            if (widget.owedCents > 0) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  key: const Key('pay-all'),
                  label: Text(l10n.oaPayAll(formatCents(widget.owedCents))),
                  onPressed: () => setState(
                    () => _amount.text = (widget.owedCents / 100)
                        .toStringAsFixed(2),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              l10n.oaPayMethod,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            SegmentedButton<PaymentMethod>(
              key: const Key('pay-method'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: PaymentMethod.transfer,
                  label: Text(l10n.oaMethodTransfer),
                ),
                ButtonSegment(
                  value: PaymentMethod.cash,
                  label: Text(l10n.oaMethodCash),
                ),
                ButtonSegment(
                  value: PaymentMethod.card,
                  label: Text(l10n.oaMethodCard),
                ),
              ],
              selected: {_method},
              onSelectionChanged: (s) => setState(() => _method = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('pay-note'),
              controller: _note,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: l10n.oaPayNote,
                hintText: l10n.oaPayNoteHint,
              ),
            ),
            if (_error != null)
              Text(
                _error!,
                key: const Key('pay-error'),
                style: const TextStyle(color: BoColors.danger),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('pay-save'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.oaPay),
        ),
      ],
    );
  }
}
