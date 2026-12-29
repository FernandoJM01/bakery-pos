import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/generated/models/sales_group.dart';
import 'package:bakery_pos/core/api/generated/models/sales_report.dart';
import 'package:bakery_pos/core/api/generated/models/sales_report_row.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/orders_admin/presentation/orders_overview.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'bar_chart.dart';
import 'pulse_tab.dart';

/// [v], or 1 when it is not positive: a safe divisor. (`1 << 62` is 0 on
/// the web, so an upper bound like that broke the clamp there.)
int atLeastOne(int v) => v < 1 ? 1 : v;

/// What a row sold after refunds.
int _net(SalesReportRow r) => r.netCents - r.refundCents;

String _ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The period just before [from]..[to], as long as it.
(String, String) previousPeriod(String from, String to) {
  final f = DateTime.parse(from);
  final t = DateTime.parse(to);
  final days = t.difference(f).inDays + 1;
  return (
    _ymd(f.subtract(Duration(days: days))),
    _ymd(f.subtract(const Duration(days: 1))),
  );
}

/// ▲ / ▼ and the percent change, and whether that is good.
(String, String) changeOf(AppLocalizations l10n, num now, num before) {
  if (before == 0) return (l10n.rpNoCompare, 'flat');
  final pct = ((now - before) * 100 / before).round();
  if (pct == 0) return (l10n.rpSame, 'flat');
  return ('${pct > 0 ? '▲' : '▼'} ${pct.abs()}%', pct > 0 ? 'good' : 'bad');
}

Widget _load<T>(
  AppLocalizations l10n,
  Future<T> future,
  Widget Function(T data) build,
) => FutureBuilder<T>(
  future: future,
  builder: (context, snap) {
    if (snap.hasError) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: AdminErrorBanner(message: commonAdminError(l10n, snap.error!)),
      );
    }
    if (!snap.hasData) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return build(snap.data as T);
  },
);

/// A big figure with its label and, under it, how it moved.
class Tile extends StatelessWidget {
  const Tile({
    super.key,
    required this.label,
    required this.value,
    this.valueKey,
    this.chip,
    this.note,
    this.alert = false,
  });

  final String label;
  final String value;
  final Key? valueKey;
  final Widget? chip;
  final String? note;
  final bool alert;

  @override
  Widget build(BuildContext context) => Card2(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: BoColors.muted),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            key: valueKey,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: alert ? BoColors.danger : BoColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 6),
        ?chip,
        if (note != null)
          Text(
            note!,
            style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
          ),
      ],
    ),
  );
}

/// Tiles four across on a wide screen, two on a narrow one.
Widget tileGrid(List<Widget> tiles) => LayoutBuilder(
  builder: (context, c) {
    final per = c.maxWidth >= 900 ? 4 : 2;
    final w = (c.maxWidth - 12 * (per - 1)) / per;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [for (final t in tiles) SizedBox(width: w, child: t)],
    );
  },
);

/// A ranked row: label, a bar for its share and the amount.
class ShareRow extends StatelessWidget {
  const ShareRow({
    super.key,
    required this.label,
    required this.share,
    required this.trailing,
    this.color = BoColors.accent,
  });

  final String label;

  /// 0..1 of the largest (or of the total).
  final double share;
  final String trailing;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox(
          width: 150,
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: share.clamp(0, 1).toDouble(),
              minHeight: 10,
              color: color,
              backgroundColor: BoColors.divider,
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 110,
          child: Text(
            trailing,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- Resumen

/// Resumen (M28): the chosen period at a glance, against the period just
/// before it: the big figures, the days, the branches, what sold most and
/// least, and the hours.
class PeriodSummaryTab extends ConsumerStatefulWidget {
  const PeriodSummaryTab({
    super.key,
    this.branchId,
    required this.from,
    required this.to,
  });

  final String? branchId;
  final String from;
  final String to;

  @override
  ConsumerState<PeriodSummaryTab> createState() => _PeriodSummaryTabState();
}

typedef _Summary = ({
  SalesReport days,
  SalesReport before,
  SalesReport branches,
  SalesReport products,
  SalesReport hours,
});

class _PeriodSummaryTabState extends ConsumerState<PeriodSummaryTab> {
  late final Future<_Summary> _data = _fetch();

  Future<SalesReport> _get(SalesGroup g, String from, String to) => ref
      .read(restClientProvider)
      .reports
      .getSalesReport(
        from: from,
        to: to,
        groupBy: g,
        branchId: widget.branchId,
      );

  Future<_Summary> _fetch() async {
    final (pf, pt) = previousPeriod(widget.from, widget.to);
    final r = await Future.wait([
      _get(SalesGroup.day, widget.from, widget.to),
      _get(SalesGroup.day, pf, pt),
      _get(SalesGroup.branch, widget.from, widget.to),
      _get(SalesGroup.product, widget.from, widget.to),
      _get(SalesGroup.hour, widget.from, widget.to),
    ]);
    return (
      days: r[0],
      before: r[1],
      branches: r[2],
      products: r[3],
      hours: r[4],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _load(l10n, _data, (_Summary s) {
      final now = s.days.totals;
      final was = s.before.totals;
      final avg = now.saleCount == 0 ? 0 : _net(now) ~/ now.saleCount;
      final avgWas = was.saleCount == 0 ? 0 : _net(was) ~/ was.saleCount;
      Widget chip(num a, num b, {bool lowerIsBetter = false}) {
        final (text, tone) = changeOf(l10n, a, b);
        final t = lowerIsBetter && tone != 'flat'
            ? (tone == 'good' ? 'bad' : 'good')
            : tone;
        return Chip2(l10n.rrVsPrevious(text), t);
      }

      final products = [...s.products.items]
        ..sort((a, b) => _net(b).compareTo(_net(a)));
      final top = products.take(5).toList();
      final bottom = products.length > 5
          ? products.reversed.take(5).toList()
          : <SalesReportRow>[];
      final topNet = top.isEmpty ? 1 : atLeastOne(_net(top.first));
      final branchTotal = atLeastOne(_net(s.branches.totals));

      return ListView(
        key: const Key('summary'),
        padding: const EdgeInsets.all(16),
        children: [
          tileGrid([
            Tile(
              label: l10n.reportsNetSales,
              value: formatCents(_net(now)),
              valueKey: const Key('kpi-net'),
              chip: chip(_net(now), _net(was)),
            ),
            Tile(
              label: l10n.reportsTickets,
              value: '${now.saleCount}',
              valueKey: const Key('kpi-tickets'),
              chip: chip(now.saleCount, was.saleCount),
            ),
            Tile(
              label: l10n.reportsAverageTicket,
              value: formatCents(avg),
              valueKey: const Key('kpi-average'),
              chip: chip(avg, avgWas),
            ),
            Tile(
              label: l10n.reportsRefunds,
              value: formatCents(now.refundCents),
              valueKey: const Key('kpi-refunds'),
              chip: chip(now.refundCents, was.refundCents, lowerIsBetter: true),
            ),
          ]),
          const SizedBox(height: 16),
          Card2(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(l10n.rrTrend),
                Text(
                  l10n.rrTrendLegend,
                  style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
                ),
                const SizedBox(height: 10),
                if (s.days.items.isEmpty)
                  Text(l10n.rrNoSales)
                else
                  _Trend(
                    key: const Key('chart-days'),
                    now: s.days.items,
                    before: s.before.items,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              if (s.branches.items.length > 1 && widget.branchId == null)
                SizedBox(
                  width: 520,
                  child: Card2(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CardTitle(l10n.reportsByBranch),
                        for (final b in s.branches.items)
                          ShareRow(
                            label: b.label,
                            share: _net(b) / branchTotal,
                            trailing:
                                '${formatCents(_net(b))} · ${(_net(b) * 100 / branchTotal).round()}%',
                          ),
                      ],
                    ),
                  ),
                ),
              SizedBox(
                width: 520,
                child: Card2(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CardTitle(l10n.reportsTopProducts),
                      if (top.isEmpty) Text(l10n.rrNoSales),
                      for (final p in top)
                        ShareRow(
                          label: p.label,
                          share: _net(p) / topNet,
                          trailing: formatCents(_net(p)),
                        ),
                    ],
                  ),
                ),
              ),
              if (bottom.isNotEmpty)
                SizedBox(
                  width: 520,
                  child: Card2(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CardTitle(l10n.rrBottom),
                        for (final p in bottom)
                          ShareRow(
                            label: p.label,
                            share: _net(p) / topNet,
                            color: BoColors.warningDot,
                            trailing: formatCents(_net(p)),
                          ),
                      ],
                    ),
                  ),
                ),
              SizedBox(
                width: 520,
                child: Card2(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CardTitle(l10n.reportsByHour),
                      BarChart(
                        key: const Key('chart-hours'),
                        height: 160,
                        bars: [
                          for (final h in s.hours.items)
                            Bar(
                              h.label,
                              _net(h),
                              formatCents(_net(h)).split('.').first,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}

/// This period's days as bars with the period before behind them in grey,
/// day by day in order.
class _Trend extends StatelessWidget {
  const _Trend({super.key, required this.now, required this.before});

  final List<SalesReportRow> now;
  final List<SalesReportRow> before;

  @override
  Widget build(BuildContext context) {
    final days = [...now]..sort((a, b) => a.key.compareTo(b.key));
    final was = [...before]..sort((a, b) => a.key.compareTo(b.key));
    var top = 1;
    for (final d in [...days, ...was]) {
      if (_net(d) > top) top = _net(d);
    }
    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: Tooltip(
                message: AppLocalizations.of(context)!.rrTrendTip(
                  days[i].label,
                  formatCents(_net(days[i])),
                  i < was.length ? formatCents(_net(was[i])) : '—',
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        height: 160,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (i < was.length)
                              Expanded(
                                child: Container(
                                  height: 160 * _net(was[i]) / top,
                                  decoration: const BoxDecoration(
                                    color: BoColors.border,
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            Expanded(
                              child: Container(
                                height: 160 * _net(days[i]) / top,
                                decoration: const BoxDecoration(
                                  color: BoColors.accent,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        child: Text(
                          days[i].key.length >= 10
                              ? days[i].key.substring(8)
                              : days[i].label,
                          style: const TextStyle(
                            fontSize: 11,
                            color: BoColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------- Ventas

String salesGroupLabel(AppLocalizations l10n, SalesGroup g) => switch (g) {
  SalesGroup.day => l10n.reportsByDay,
  SalesGroup.hour => l10n.reportsHour,
  SalesGroup.branch => l10n.staffBranch,
  SalesGroup.device => l10n.reportsTill,
  SalesGroup.cashier => l10n.reportsCashier,
  SalesGroup.product => l10n.reportsProduct,
  _ => l10n.reportsTaxRate,
};

/// Ventas (M28): sales grouped any way, as a chart and a table that sorts
/// by any column, with each row's share of the total.
class SalesTab extends ConsumerStatefulWidget {
  const SalesTab({
    super.key,
    this.branchId,
    required this.from,
    required this.to,
    this.exportButtons,
    this.initialGroup = SalesGroup.day,
  });

  final String? branchId;
  final String from;
  final String to;

  /// The Excel and CSV buttons for a query; none on the tablet.
  final Widget Function(Map<String, String> query)? exportButtons;

  /// How the sales are grouped at first (the tablet opens by product).
  final SalesGroup initialGroup;

  @override
  ConsumerState<SalesTab> createState() => _SalesTabState();
}

class _SalesTabState extends ConsumerState<SalesTab> {
  late SalesGroup _group = widget.initialGroup;
  late Future<SalesReport> _data = _fetch();
  int? _sortColumn;
  bool _ascending = false;
  String _search = '';

  Future<SalesReport> _fetch() => ref
      .read(restClientProvider)
      .reports
      .getSalesReport(
        from: widget.from,
        to: widget.to,
        groupBy: _group,
        branchId: widget.branchId,
      );

  bool get _timeline => _group == SalesGroup.day || _group == SalesGroup.hour;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = {
      'from': widget.from,
      'to': widget.to,
      'groupBy': _group.json ?? _group.name,
      if (widget.branchId != null) 'branchId': widget.branchId!,
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in SalesGroup.values.where(
                    (g) => g != SalesGroup.$unknown,
                  ))
                    ChoiceChip(
                      key: Key('sales-group-${g.json ?? g.name}'),
                      label: Text(salesGroupLabel(l10n, g)),
                      selected: _group == g,
                      onSelected: (_) => setState(() {
                        _group = g;
                        _sortColumn = null;
                        _search = '';
                        _data = _fetch();
                      }),
                    ),
                ],
              ),
            ),
            if (widget.exportButtons != null) ...[
              const SizedBox(width: 12),
              widget.exportButtons!(query),
            ],
          ],
        ),
        const SizedBox(height: 16),
        _load(l10n, _data, (SalesReport r) {
          if (r.groupBy == SalesGroup.taxRate) return _taxTable(l10n, r);
          final total = atLeastOne(_net(r.totals));
          var rows = [
            for (final x in r.items)
              if (_search.isEmpty ||
                  x.label.toLowerCase().contains(_search.toLowerCase()))
                x,
          ];
          final product = r.groupBy == SalesGroup.product;
          // Columns: 0 label, 1 tickets, [2 pieces], then sold, refunds,
          // net, share.
          num keyOf(SalesReportRow x, int c) {
            final cols = <num>[
              0,
              x.saleCount,
              if (product) x.quantity ?? 0,
              x.netCents,
              x.refundCents,
              _net(x),
              _net(x),
            ];
            return cols[c];
          }

          if (_sortColumn != null) {
            final c = _sortColumn!;
            rows.sort((a, b) {
              final v = c == 0
                  ? a.label.compareTo(b.label)
                  : keyOf(a, c).compareTo(keyOf(b, c));
              return _ascending ? v : -v;
            });
          } else if (!_timeline) {
            rows = rows..sort((a, b) => _net(b).compareTo(_net(a)));
          }
          void sort(int c, bool asc) => setState(() {
            _sortColumn = c;
            _ascending = asc;
          });
          final top = rows.isEmpty
              ? 1
              : atLeastOne(rows.map(_net).reduce((a, b) => a > b ? a : b));

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card2(
                child: r.items.isEmpty
                    ? Text(
                        AppLocalizations.of(context)!.rrNoSales,
                        key: const Key('sales-chart'),
                        style: const TextStyle(color: BoColors.muted),
                      )
                    : _timeline
                    ? BarChart(
                        key: const Key('sales-chart'),
                        bars: [
                          for (final x in r.items)
                            Bar(
                              x.key.length >= 10 ? x.key.substring(8) : x.label,
                              _net(x),
                              formatCents(_net(x)).split('.').first,
                            ),
                        ],
                      )
                    : Column(
                        key: const Key('sales-chart'),
                        children: [
                          for (final x in rows.take(10))
                            ShareRow(
                              label: x.label,
                              share: _net(x) / top,
                              trailing: formatCents(_net(x)),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              if (product)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SizedBox(
                    width: 320,
                    child: TextField(
                      key: const Key('sales-search'),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: l10n.rrSearchProduct,
                        isDense: true,
                      ),
                      onChanged: (v) => setState(() => _search = v.trim()),
                    ),
                  ),
                ),
              Card2(
                padding: 0,
                child: AdminTableScroll(
                  child: DataTable(
                    key: const Key('sales-table'),
                    sortColumnIndex: _sortColumn,
                    sortAscending: _ascending,
                    headingRowColor: const WidgetStatePropertyAll(
                      BoColors.header,
                    ),
                    columns: [
                      DataColumn(
                        label: Text(salesGroupLabel(l10n, r.groupBy)),
                        onSort: sort,
                      ),
                      DataColumn(
                        label: Text(l10n.reportsTickets),
                        numeric: true,
                        onSort: sort,
                      ),
                      if (product)
                        DataColumn(
                          label: Text(l10n.stockUnits),
                          numeric: true,
                          onSort: sort,
                        ),
                      DataColumn(
                        label: Text(l10n.reportsNet),
                        numeric: true,
                        onSort: sort,
                      ),
                      DataColumn(
                        label: Text(l10n.reportsRefunds),
                        numeric: true,
                        onSort: sort,
                      ),
                      DataColumn(
                        label: Text(l10n.rrNetAfterRefunds),
                        numeric: true,
                        onSort: sort,
                      ),
                      DataColumn(label: Text(l10n.rrShare), onSort: sort),
                    ],
                    rows: [
                      for (final x in rows) _row(x, product, total),
                      _row(
                        r.totals,
                        product,
                        total,
                        label: l10n.reportsTotal,
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  DataRow _row(
    SalesReportRow x,
    bool product,
    int total, {
    String? label,
    bool bold = false,
  }) {
    final style = bold ? const TextStyle(fontWeight: FontWeight.w800) : null;
    final share = _net(x) / total;
    return DataRow(
      color: bold ? const WidgetStatePropertyAll(BoColors.header) : null,
      cells: [
        DataCell(Text(label ?? x.label, style: style)),
        DataCell(Text(x.saleCount.toString(), style: style)),
        if (product) DataCell(Text((x.quantity ?? 0).toString(), style: style)),
        DataCell(Text(formatCents(x.netCents), style: style)),
        DataCell(Text(formatCents(x.refundCents), style: style)),
        DataCell(Text(formatCents(_net(x)), style: style)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 70,
                child: LinearProgressIndicator(
                  value: share.clamp(0, 1).toDouble(),
                  minHeight: 6,
                  color: BoColors.accent,
                  backgroundColor: BoColors.divider,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!
                    .rrPercent((share * 100).toStringAsFixed(1)),
                style: style,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _taxTable(AppLocalizations l10n, SalesReport r) => Card2(
    padding: 0,
    child: AdminTableScroll(
      child: DataTable(
        key: const Key('sales-table'),
        headingRowColor: const WidgetStatePropertyAll(BoColors.header),
        columns: [
          DataColumn(label: Text(l10n.reportsTaxRate)),
          DataColumn(label: Text(l10n.reportsBase), numeric: true),
          DataColumn(label: Text(l10n.reportsTax), numeric: true),
        ],
        rows: [
          for (final x in [...r.items, r.totals])
            DataRow(
              cells: [
                DataCell(Text(x == r.totals ? l10n.reportsTotal : x.label)),
                DataCell(Text(formatCents(x.baseCents ?? 0))),
                DataCell(Text(formatCents(x.taxCents ?? 0))),
              ],
            ),
        ],
      ),
    ),
  );
}

// --------------------------------------------------------------- Cobranza

typedef _Debtor = ({
  String id,
  String name,
  String? phone,
  int balanceCents,
  int debtDays,
  DateTime? lastPayment,
});

class _Collections {
  _Collections(Map<String, dynamic> j)
    : owedCents = j['owedCents'] as int,
      owingCount = j['owingCount'] as int,
      creditCents = j['creditCents'] as int,
      collected = [
        for (final c in j['collected'] as List)
          (
            method: (c as Map)['method'] as String,
            cents: c['cents'] as int,
            count: c['count'] as int,
          ),
      ],
      aging = [
        for (final a in j['aging'] as List)
          (
            bucket: (a as Map)['bucket'] as String,
            cents: a['cents'] as int,
            count: a['count'] as int,
          ),
      ],
      debtors = [
        for (final d in j['debtors'] as List)
          (
            id: (d as Map)['customerId'] as String,
            name: d['name'] as String,
            phone: d['phone'] as String?,
            balanceCents: d['balanceCents'] as int,
            debtDays: d['debtDays'] as int,
            lastPayment: d['lastPaymentAt'] == null
                ? null
                : DateTime.parse(d['lastPaymentAt'] as String).toLocal(),
          ),
      ];

  final int owedCents;
  final int owingCount;
  final int creditCents;
  final List<({String method, int cents, int count})> collected;
  final List<({String bucket, int cents, int count})> aging;
  final List<_Debtor> debtors;
}

/// The colour of a debt by its age: fresh, a month, two, older.
Color agingColor(int days) => days <= 7
    ? BoColors.successDot
    : days <= 30
    ? BoColors.warningDot
    : days <= 60
    ? BoColors.accent
    : BoColors.dangerDot;

/// Cobranza (M28): what customers owe and since when, the credit they have,
/// and what came in during the period by how it was paid.
class CollectionsTab extends ConsumerStatefulWidget {
  const CollectionsTab({
    super.key,
    this.branchId,
    required this.from,
    required this.to,
    required this.exportButtons,
  });

  final String? branchId;
  final String from;
  final String to;
  final Widget exportButtons;

  @override
  ConsumerState<CollectionsTab> createState() => _CollectionsTabState();
}

class _CollectionsTabState extends ConsumerState<CollectionsTab> {
  late Future<_Collections> _data = _fetch();

  Future<_Collections> _fetch() async {
    final r = await ref
        .read(dioProvider)
        .get<Map<String, dynamic>>(
          '/v1/reports/collections',
          queryParameters: {
            'from': widget.from,
            'to': widget.to,
            'branchId': ?widget.branchId,
          },
        );
    return _Collections(r.data!);
  }

  String _method(AppLocalizations l10n, String m) => switch (m) {
    'CASH' => l10n.rrMethodCash,
    'TRANSFER' => l10n.rrMethodTransfer,
    'CARD' => l10n.rrMethodCard,
    _ => l10n.rrMethodTill,
  };

  String _bucket(AppLocalizations l10n, String b) => switch (b) {
    '0-7' => l10n.rrAging07,
    '8-30' => l10n.rrAging830,
    '31-60' => l10n.rrAging3160,
    _ => l10n.rrAging61,
  };

  int _bucketDays(String b) => switch (b) {
    '0-7' => 0,
    '8-30' => 8,
    '31-60' => 31,
    _ => 61,
  };

  Future<void> _pay(_Debtor d) async {
    final paid = await showDialog<bool>(
      context: context,
      builder: (_) => PaymentDialog(
        customerId: d.id,
        customerName: d.name,
        owedCents: -d.balanceCents,
      ),
    );
    if (paid == true) setState(() => _data = _fetch());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _load(l10n, _data, (_Collections c) {
      final collected = c.collected.fold(0, (a, x) => a + x.cents);
      final agingTop = c.aging.fold(1, (a, x) => x.cents > a ? x.cents : a);
      return ListView(
        key: const Key('collections'),
        padding: const EdgeInsets.all(16),
        children: [
          Align(alignment: Alignment.centerRight, child: widget.exportButtons),
          const SizedBox(height: 12),
          tileGrid([
            Tile(
              label: l10n.rrOwed,
              value: formatCents(c.owedCents),
              valueKey: const Key('kpi-owed'),
              alert: c.owedCents > 0,
            ),
            Tile(
              label: l10n.rrOwing,
              value: '${c.owingCount}',
              valueKey: const Key('kpi-owing'),
            ),
            Tile(
              label: l10n.rrCredit,
              value: formatCents(c.creditCents),
              valueKey: const Key('kpi-credit'),
            ),
            Tile(
              label: l10n.rrCollected,
              value: formatCents(collected),
              valueKey: const Key('kpi-collected'),
              chip: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in c.collected)
                    Chip2(
                      '${_method(l10n, m.method)} ${formatCents(m.cents)}',
                      'flat',
                    ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Card2(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(l10n.rrAging),
                for (final a in c.aging)
                  ShareRow(
                    key: Key('aging-${a.bucket}'),
                    label: l10n.rrAgingLabel(
                      _bucket(l10n, a.bucket),
                      l10n.rrCustomersCount(a.count),
                    ),
                    share: a.cents / agingTop,
                    color: agingColor(_bucketDays(a.bucket)),
                    trailing: formatCents(a.cents),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card2(
            padding: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: CardTitle(l10n.rrDebtors),
                ),
                if (c.debtors.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l10n.rrNobodyOwes,
                      key: const Key('nobody-owes'),
                      style: const TextStyle(color: BoColors.success),
                    ),
                  )
                else
                  AdminTableScroll(
                    child: DataTable(
                      key: const Key('debtors-table'),
                      headingRowColor: const WidgetStatePropertyAll(
                        BoColors.header,
                      ),
                      columns: [
                        DataColumn(label: Text(l10n.rrCustomer)),
                        DataColumn(label: Text(l10n.rrBalance), numeric: true),
                        DataColumn(label: Text(l10n.rrDebtSince)),
                        DataColumn(label: Text(l10n.rrLastPayment)),
                        const DataColumn(label: SizedBox.shrink()),
                      ],
                      rows: [
                        for (final d in c.debtors)
                          DataRow(
                            key: ValueKey('debtor-${d.id}'),
                            cells: [
                              DataCell(
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (d.phone != null)
                                      Text(
                                        d.phone!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: BoColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              DataCell(
                                Text(
                                  formatCents(d.balanceCents),
                                  key: Key('balance-${d.id}'),
                                  style: const TextStyle(
                                    color: BoColors.danger,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: agingColor(d.debtDays),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(l10n.rrDays(d.debtDays)),
                                  ],
                                ),
                              ),
                              DataCell(
                                Text(
                                  d.lastPayment == null
                                      ? l10n.rrNever
                                      : MaterialLocalizations.of(context)
                                            .formatMediumDate(d.lastPayment!),
                                ),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FilledButton.tonal(
                                      key: Key('pay-${d.id}'),
                                      onPressed: () => _pay(d),
                                      child: Text(l10n.oaPay),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: () => context.go(
                                        AppRoutes.backofficeOrders,
                                      ),
                                      child: Text(l10n.rrSeeOrders),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    });
  }
}
