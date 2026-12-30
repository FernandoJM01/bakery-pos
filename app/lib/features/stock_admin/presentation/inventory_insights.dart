import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/catalog_writes.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/reports/presentation/pulse_tab.dart';
import 'package:bakery_pos/features/reports/presentation/report_tabs.dart';
import 'package:bakery_pos/features/reports/presentation/reports_screen.dart'
    show exportReport;
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Inventario's Merma, Conteos and Costos tabs (M29): what was thrown away
/// and why, how the counts compare with the system, and the costs.

typedef InvQuery = ({String? branchId, String from, String to});

String _ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The last [days] local days, today included.
InvQuery invQuery(String? branchId, int days, [DateTime? now]) {
  final today = now ?? DateTime.now();
  return (
    branchId: branchId,
    from: _ymd(today.subtract(Duration(days: days - 1))),
    to: _ymd(today),
  );
}

Future<Map<String, dynamic>> _get(Ref ref, String path, InvQuery? q) async {
  final res = await ref
      .read(dioProvider)
      .get<Map<String, dynamic>>(
        path,
        queryParameters: q == null
            ? null
            : {
                'from': q.from,
                'to': q.to,
                if (q.branchId != null) 'branchId': q.branchId,
              },
      );
  return res.data!;
}

final wasteOverviewProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, InvQuery>(
      (ref, q) => _get(ref, '/v1/reports/waste', q),
    );

final countsOverviewProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, InvQuery>(
      (ref, q) => _get(ref, '/v1/reports/counts', q),
    );

final costsOverviewProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => _get(ref, '/v1/costs/overview', null),
);

int _i(Object? v) => (v as num?)?.toInt() ?? 0;
List<Map<String, dynamic>> _list(Object? v) => [
  for (final x in (v as List? ?? const [])) x as Map<String, dynamic>,
];

String wasteReasonLabel(String reason, AppLocalizations l10n) =>
    switch (reason) {
      'BURNT' => l10n.wasteReasonBurnt,
      'EXPIRED' => l10n.wasteReasonExpired,
      'DAMAGED' => l10n.wasteReasonDamaged,
      'EMPLOYEE' => l10n.wasteReasonEmployee,
      'DEFECTIVE' => l10n.wasteReasonDefective,
      _ => l10n.wasteReasonUnsold,
    };

Color wasteReasonColor(String reason) => switch (reason) {
  'BURNT' => BoColors.danger,
  'EXPIRED' => BoColors.warningDot,
  'DAMAGED' => BoColors.neutralDot,
  'EMPLOYEE' => BoColors.successDot,
  'DEFECTIVE' => BoColors.accentInk,
  _ => BoColors.accent,
};

/// "Para Luis · Lo autorizó el dueño · M-T1-000012" under a merma line.
String? _extra(AppLocalizations l10n, Map<String, dynamic> w) {
  final parts = [
    if (w['recipient'] case final String r when r.isNotEmpty)
      l10n.ivWasteFor(r),
    if (w['note'] case final String n when n.isNotEmpty) n,
    if (w['folio'] case final String f when f.isNotEmpty) f,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

String _pct(AppLocalizations l10n, double v) =>
    l10n.rrPercent(v.toStringAsFixed(1));

String _signed(int n) => n > 0 ? '+$n' : '$n';

String _signedCents(int c) => c > 0 ? '+${formatCents(c)}' : formatCents(c);

/// "Hoy", "Ayer" or the date, for a day heading.
String _dayHeading(AppLocalizations l10n, DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return l10n.ivToday;
  if (diff == 1) return l10n.ivYesterday;
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

Widget _loading(
  AppLocalizations l10n,
  AsyncValue<Map<String, dynamic>> v,
  Widget Function(Map<String, dynamic>) build,
) => v.when(
  loading: () => const Center(child: CircularProgressIndicator()),
  error: (e, _) => Padding(
    padding: const EdgeInsets.all(24),
    child: AdminErrorBanner(message: commonAdminError(l10n, e)),
  ),
  data: build,
);

/// A small rounded chip that filters a list.
class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    showCheckmark: false,
    selectedColor: BoColors.ink,
    backgroundColor: BoColors.surface,
    side: BorderSide(color: selected ? BoColors.ink : BoColors.border),
    labelStyle: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: selected ? Colors.white : BoColors.ink,
    ),
  );
}

/// The change against the period before, as a chip; up is bad for waste.
Widget _changeChip(AppLocalizations l10n, int now, int before) {
  final (text, tone) = changeOf(l10n, now, before);
  final bad = tone == 'good'; // more waste than before
  final good = tone == 'bad';
  final label = tone == 'flat' ? text : l10n.ivChangeVs(text);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: bad
          ? BoColors.dangerBg
          : good
          ? BoColors.successBg
          : BoColors.neutralBg,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: bad
            ? BoColors.danger
            : good
            ? BoColors.success
            : BoColors.neutral,
      ),
    ),
  );
}

Widget _bar(double share, Color color) => ClipRRect(
  borderRadius: BorderRadius.circular(99),
  child: LinearProgressIndicator(
    value: share.clamp(0, 1).toDouble(),
    minHeight: 8,
    color: color,
    backgroundColor: BoColors.divider,
  ),
);

TextStyle get _head => const TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w700,
  color: BoColors.muted,
);

/// Two columns on a wide screen, one under the other on a narrow one.
Widget _split(Widget main, Widget side, {int mainFlex = 3, int sideFlex = 2}) =>
    LayoutBuilder(
      builder: (context, c) => c.maxWidth < 900
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [main, const SizedBox(height: 16), side],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: mainFlex, child: main),
                const SizedBox(width: 16),
                Expanded(flex: sideFlex, child: side),
              ],
            ),
    );

/// Excel, CSV and PDF of one Inventario report, on the right.
Widget exportRow(
  BuildContext context,
  WidgetRef ref,
  String path,
  Map<String, String> query,
) {
  final l10n = AppLocalizations.of(context)!;
  return Align(
    alignment: Alignment.centerRight,
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (format, icon, label) in [
          ('xlsx', Icons.table_view_outlined, l10n.reportsExportExcel),
          ('csv', Icons.description_outlined, l10n.reportsExportCsv),
          ('pdf', Icons.picture_as_pdf_outlined, l10n.reportsExportPdf),
        ])
          OutlinedButton.icon(
            key: Key('export-$path-$format'),
            icon: Icon(icon),
            label: Text(label),
            onPressed: () => exportReport(context, ref, path, query, format),
          ),
      ],
    ),
  );
}

Map<String, String> _exportQuery(InvQuery q) => {
  'from': q.from,
  'to': q.to,
  if (q.branchId != null) 'branchId': q.branchId!,
};

// ------------------------------------------------------------------ Merma

class WasteTab extends ConsumerStatefulWidget {
  const WasteTab({super.key, required this.query});

  final InvQuery query;

  @override
  ConsumerState<WasteTab> createState() => _WasteTabState();
}

class _WasteTabState extends ConsumerState<WasteTab> {
  bool _byShare = false;
  String? _reason;
  int _shown = 40;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _loading(
      l10n,
      ref.watch(wasteOverviewProvider(widget.query)),
      (d) => _body(context, l10n, d),
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations l10n,
    Map<String, dynamic> d,
  ) {
    final totals = d['totals'] as Map<String, dynamic>;
    final prev = d['previous'] as Map<String, dynamic>;
    final cost = _i(totals['costCents']);
    final units = _i(totals['units']);
    final produced = _i(totals['producedUnits']);
    final branches = _list(d['byBranch']);
    final reasons = _list(d['byReason']);
    final top = _list(d['top']);
    final items = _list(d['items']);

    return ListView(
      key: const Key('waste-tab'),
      padding: const EdgeInsets.all(24),
      children: [
        exportRow(context, ref, 'waste', _exportQuery(widget.query)),
        const SizedBox(height: 12),
        tileGrid([
          Tile(
            label: l10n.ivWasteCost,
            value: formatCents(cost),
            valueKey: const Key('waste-total'),
            alert: cost > 0,
            chip: _changeChip(l10n, cost, _i(prev['costCents'])),
          ),
          Tile(
            label: l10n.ivWasteUnits,
            value: l10n.invPieces(units),
            valueKey: const Key('waste-units'),
            note: branches
                .take(3)
                .map(
                  (b) => l10n.auPair(
                    b['name'] as String,
                    _i(b['units']).toString(),
                  ),
                )
                .join('   '),
          ),
          Tile(
            label: l10n.ivWasteShare,
            value: produced == 0 ? '—' : _pct(l10n, units * 100 / produced),
            valueKey: const Key('waste-share'),
            alert: produced > 0 && units * 100 / produced > 5,
            note: produced == 0
                ? l10n.ivWasteNoProduction
                : l10n.ivWasteShareNote(produced),
          ),
          Tile(
            label: l10n.ivUncosted,
            value: l10n.invPieces(_i(totals['uncostedUnits'])),
            valueKey: const Key('waste-uncosted'),
            note: l10n.ivUncostedNote(_i(totals['uncostedProducts'])),
          ),
        ]),
        const SizedBox(height: 16),
        if (units == 0)
          Card2(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                l10n.ivNoWaste,
                key: const Key('waste-empty'),
                style: const TextStyle(color: BoColors.muted),
              ),
            ),
          )
        else ...[
          _split(
            _days(l10n, _list(d['byDay']), cost > 0),
            _reasons(l10n, reasons, units, cost, top),
          ),
          const SizedBox(height: 16),
          _split(
            _top(context, l10n, top),
            _records(l10n, items),
            mainFlex: 5,
            sideFlex: 4,
          ),
          if (_list(d['byRecipient']) case final people
              when people.isNotEmpty) ...[
            const SizedBox(height: 16),
            _people(l10n, people),
          ],
        ],
      ],
    );
  }

  /// Pan para empleados, por persona (30 Dec 2026).
  Widget _people(AppLocalizations l10n, List<Map<String, dynamic>> people) {
    const head = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: BoColors.muted,
    );
    Widget row(List<Widget> cells, {Key? key, Color? color}) => Container(
      key: key,
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          Expanded(flex: 4, child: cells[0]),
          Expanded(flex: 2, child: cells[1]),
          Expanded(
            flex: 2,
            child: Align(alignment: Alignment.centerRight, child: cells[2]),
          ),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: cells[3]),
          ),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: cells[4]),
          ),
          const SizedBox(width: 16),
          Expanded(flex: 4, child: cells[5]),
        ],
      ),
    );
    return Card2(
      key: const Key('waste-people'),
      padding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
            child: Text(
              l10n.ivWasteByPerson,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(
              l10n.ivWasteByPersonHint,
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
          ),
          row([
            Text(l10n.ivWastePerson, style: head),
            Text(l10n.ivWasteTimes, style: head),
            Text(l10n.ivWastePiecesCol, style: head),
            Text(l10n.ivWasteValue, style: head),
            Text(l10n.ivWasteCostCol, style: head),
            Text(l10n.ivWasteRecordedBy, style: head),
          ], color: BoColors.header),
          for (final (i, p) in people.indexed)
            row([
              Text(
                p['name'] as String,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(_i(p['times']).toString()),
              Text(_i(p['units']).toString()),
              Text(formatCents(_i(p['valueCents']))),
              Text(
                _i(p['uncostedUnits']) == _i(p['units'])
                    ? '—'
                    : formatCents(_i(p['costCents'])),
              ),
              Text(
                p['recordedBy'] as String? ?? '',
                style: const TextStyle(color: BoColors.muted),
                overflow: TextOverflow.ellipsis,
              ),
            ], key: Key('waste-person-$i')),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _days(
    AppLocalizations l10n,
    List<Map<String, dynamic>> days,
    bool inPesos,
  ) {
    int value(Map<String, dynamic> day) =>
        inPesos ? _i(day['costCents']) : _i(day['units']);
    final max = days.fold(0, (a, d) => value(d) > a ? value(d) : a);
    final every = days.length <= 10 ? 1 : (days.length / 8).ceil();
    return Card2(
      key: const Key('waste-days'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle(
            l10n.ivByDay,
            trailing: Text(
              inPesos ? l10n.ivByDayHint : l10n.ivByDayHintUnits,
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
          ),
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in days)
                  Expanded(
                    child: Tooltip(
                      message: l10n.auPair(
                        (day['date'] as String).substring(5),
                        inPesos
                            ? formatCents(_i(day['costCents']))
                            : l10n.invPieces(_i(day['units'])),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: days.length > 15 ? 1.5 : 5,
                        ),
                        child: _stack(day, inPesos, max),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (i, day) in days.indexed)
                Expanded(
                  child: Text(
                    i % every == 0 ? (day['date'] as String).substring(8) : '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: BoColors.muted),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// One day's bar, a segment per reason, the costliest at the bottom.
  Widget _stack(Map<String, dynamic> day, bool inPesos, int max) {
    final total = inPesos ? _i(day['costCents']) : _i(day['units']);
    if (total == 0 || max == 0) return const SizedBox.shrink();
    final height = 150.0 * total / max;
    final parts = [
      for (final e in (day['byReason'] as Map? ?? const {}).entries)
        MapEntry('${e.key}', _i(e.value)),
    ]..sort((a, b) => b.value.compareTo(a.value));
    final partTotal = parts.fold(0, (a, e) => a + _i(e.value));
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      child: SizedBox(
        height: height < 3 ? 3 : height,
        child: Column(
          children: [
            if (!inPesos || partTotal == 0)
              Expanded(child: Container(color: BoColors.accent))
            else
              for (final e in parts.reversed)
                if (_i(e.value) > 0)
                  Expanded(
                    flex: _i(e.value),
                    child: Container(color: wasteReasonColor(e.key)),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _reasons(
    AppLocalizations l10n,
    List<Map<String, dynamic>> reasons,
    int units,
    int cost,
    List<Map<String, dynamic>> top,
  ) {
    final first = top.isEmpty ? null : top.first;
    return Card2(
      key: const Key('waste-reasons'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle(l10n.ivByReason),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  for (final r in reasons)
                    if (_i(r['units']) > 0)
                      Expanded(
                        flex: _i(r['units']),
                        child: Container(
                          color: wasteReasonColor(r['reason'] as String),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final r in reasons)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: wasteReasonColor(r['reason'] as String),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(wasteReasonLabel(r['reason'] as String, l10n)),
                  ),
                  Text(
                    l10n.invPieces(_i(r['units'])),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(
                    width: 96,
                    child: Text(
                      formatCents(_i(r['costCents'])),
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: BoColors.muted),
                    ),
                  ),
                ],
              ),
            ),
          if (first != null && _i(first['costCents']) > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: BoColors.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                l10n.ivWasteTopInsight(
                  l10n.saleLineTitle(
                    first['productName'] as String,
                    first['variantName'] as String,
                  ),
                  formatCents(_i(first['costCents'])),
                ),
                style: const TextStyle(fontSize: 12.5, color: BoColors.body),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _top(
    BuildContext context,
    AppLocalizations l10n,
    List<Map<String, dynamic>> top,
  ) {
    double share(Map<String, dynamic> r) {
      final p = _i(r['producedUnits']);
      return p == 0 ? 0 : _i(r['units']) * 100 / p;
    }

    final rows = [...top];
    if (_byShare) rows.sort((a, b) => share(b).compareTo(share(a)));
    final maxShare = rows.fold<double>(
      0,
      (a, r) => share(r) > a ? share(r) : a,
    );
    return Card2(
      key: const Key('waste-top'),
      padding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.ivTopWaste,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    _Pill(
                      key: const Key('waste-sort-cost'),
                      label: l10n.ivSortCost,
                      selected: !_byShare,
                      onTap: () => setState(() => _byShare = false),
                    ),
                    _Pill(
                      key: const Key('waste-sort-share'),
                      label: l10n.ivSortShare,
                      selected: _byShare,
                      onTap: () => setState(() => _byShare = true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            color: BoColors.header,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              children: [
                Expanded(flex: 4, child: Text(l10n.ivColProduct, style: _head)),
                SizedBox(
                  width: 64,
                  child: Text(
                    l10n.ivColPieces,
                    style: _head,
                    textAlign: TextAlign.right,
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: Text(
                    l10n.ivColCost,
                    style: _head,
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(flex: 4, child: Text(l10n.ivColShare, style: _head)),
              ],
            ),
          ),
          for (final r in rows.take(12))
            Container(
              key: Key('waste-top-${r['variantId']}'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: BoColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      l10n.saleLineTitle(
                        r['productName'] as String,
                        r['variantName'] as String,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      _i(r['units']).toString(),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  SizedBox(
                    width: 90,
                    child: Text(
                      formatCents(_i(r['costCents'])),
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 4,
                    child: _i(r['producedUnits']) == 0
                        ? const Text(
                            '—',
                            style: TextStyle(color: BoColors.muted),
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: _bar(
                                  maxShare == 0 ? 0 : share(r) / maxShare,
                                  share(r) > 10
                                      ? BoColors.danger
                                      : share(r) > 5
                                      ? BoColors.warningDot
                                      : BoColors.successDot,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 48,
                                child: Text(
                                  _pct(l10n, share(r)),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: share(r) > 10
                                        ? BoColors.danger
                                        : BoColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('waste-dayold-link'),
                icon: const Icon(Icons.schedule_outlined, size: 18),
                label: Text(l10n.ivDayOldLink),
                onPressed: () => context.go(AppRoutes.backofficeDayOld),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _records(AppLocalizations l10n, List<Map<String, dynamic>> items) {
    final reasons = {for (final i in items) i['reason'] as String}.toList();
    final shown = [
      for (final i in items)
        if (_reason == null || i['reason'] == _reason) i,
    ];
    final rows = <Widget>[];
    String? lastDay;
    for (final w in shown.take(_shown)) {
      final at = DateTime.parse(w['occurredAt'] as String).toLocal();
      final day = _dayHeading(l10n, at);
      if (day != lastDay) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(day.toUpperCase(), style: _head),
          ),
        );
        lastDay = day;
      }
      final reason = w['reason'] as String;
      rows.add(
        Padding(
          key: Key('waste-${w['id']}'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          child: Row(
            children: [
              SizedBox(
                width: 46,
                child: Text(
                  _hm(at),
                  style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.auPair(
                        l10n.invPieces(_i(w['quantity'])),
                        l10n.saleLineTitle(
                          w['productName'] as String,
                          w['variantName'] as String,
                        ),
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      l10n.ivRecordLine(
                        wasteReasonLabel(reason, l10n),
                        w['staffName'] as String,
                        w['branchName'] as String,
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: reason == 'BURNT'
                            ? BoColors.danger
                            : BoColors.muted,
                      ),
                    ),
                    if (_extra(l10n, w) case final extra?)
                      Text(
                        extra,
                        key: Key('waste-extra-${w['id']}'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: BoColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                w['costCents'] == null ? '—' : formatCents(_i(w['costCents'])),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );
    }
    return Card2(
      key: const Key('waste-records'),
      padding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              l10n.ivRecords,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _Pill(
                  key: const Key('waste-reason-all'),
                  label: l10n.ivAllReasons,
                  selected: _reason == null,
                  onTap: () => setState(() => _reason = null),
                ),
                for (final r in reasons)
                  _Pill(
                    key: Key('waste-reason-$r'),
                    label: wasteReasonLabel(r, l10n),
                    selected: _reason == r,
                    onTap: () => setState(() => _reason = r),
                  ),
              ],
            ),
          ),
          ...rows,
          if (shown.length > _shown)
            TextButton(
              key: const Key('waste-more'),
              onPressed: () => setState(() => _shown += 40),
              child: Text(l10n.ivShowMore(shown.length - _shown)),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Conteos

class CountsTab extends ConsumerStatefulWidget {
  const CountsTab({super.key, required this.query});

  final InvQuery query;

  @override
  ConsumerState<CountsTab> createState() => _CountsTabState();
}

class _CountsTabState extends ConsumerState<CountsTab> {
  String _filter = 'all';
  int _shown = 60;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _loading(
      l10n,
      ref.watch(countsOverviewProvider(widget.query)),
      (d) => _body(l10n, d),
    );
  }

  Widget _body(AppLocalizations l10n, Map<String, dynamic> d) {
    final t = d['totals'] as Map<String, dynamic>;
    final lines = _list(d['lines']);
    final total = _i(t['lines']);
    final exact = _i(t['exact']);
    final net = _i(t['netUnits']);
    final netCost = _i(t['netCostCents']);
    final uncounted = _list(d['uncounted']);

    return ListView(
      key: const Key('counts-tab'),
      padding: const EdgeInsets.all(24),
      children: [
        exportRow(context, ref, 'counts', _exportQuery(widget.query)),
        const SizedBox(height: 12),
        Container(
          key: const Key('counts-how'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BoColors.infoBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: BoColors.info, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.ivHowCountsTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: BoColors.info,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.ivHowCountsBody,
                      style: const TextStyle(
                        fontSize: 13,
                        color: BoColors.body,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        tileGrid([
          Tile(
            label: l10n.ivAccuracy,
            value: total == 0 ? '—' : _pct(l10n, exact * 100 / total),
            valueKey: const Key('counts-accuracy'),
            note: l10n.ivAccuracyNote(exact, total),
          ),
          Tile(
            label: l10n.ivNetDiff,
            value: l10n.invPieces(net),
            valueKey: const Key('counts-net'),
            alert: net < 0,
            note: l10n.ivNetDiffNote(
              '${_i(t['shortUnits']).abs()}',
              '${_i(t['overUnits'])}',
            ),
          ),
          Tile(
            label: l10n.ivNetCost,
            value: formatCents(netCost),
            valueKey: const Key('counts-cost'),
            alert: netCost < 0,
            note: l10n.ivNetCostNote,
          ),
          Tile(
            label: l10n.ivUncounted,
            value: l10n.ivProductsCount(uncounted.length),
            valueKey: const Key('counts-uncounted'),
            note: l10n.ivUncountedNote,
          ),
        ]),
        const SizedBox(height: 16),
        _split(
          _table(l10n, lines, t),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _repeat(l10n, _list(d['repeat'])),
              const SizedBox(height: 16),
              _uncounted(l10n, uncounted),
            ],
          ),
          mainFlex: 2,
          sideFlex: 1,
        ),
      ],
    );
  }

  Widget _table(
    AppLocalizations l10n,
    List<Map<String, dynamic>> lines,
    Map<String, dynamic> t,
  ) {
    bool keep(Map<String, dynamic> l) {
      final diff = _i(l['difference']);
      return switch (_filter) {
        'short' => diff < 0,
        'over' => diff > 0,
        'exact' => diff == 0,
        _ => true,
      };
    }

    final shown = lines.where(keep).toList();
    Widget cell(String text, double w, {TextStyle? style}) => SizedBox(
      width: w,
      child: Text(text, textAlign: TextAlign.right, style: style),
    );

    return Card2(
      key: const Key('counts-table'),
      padding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.ivCountsTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (key, label) in [
                      ('all', l10n.ivFilterAll(_i(t['lines']))),
                      ('short', l10n.ivFilterShort(_i(t['short']))),
                      ('over', l10n.ivFilterOver(_i(t['over']))),
                      ('exact', l10n.ivFilterExact(_i(t['exact']))),
                    ])
                      _Pill(
                        key: Key('counts-filter-$key'),
                        label: label,
                        selected: _filter == key,
                        onTap: () => setState(() => _filter = key),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (lines.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.ivNoCounts,
                key: const Key('counts-empty'),
                style: const TextStyle(color: BoColors.muted),
              ),
            )
          else
            AdminTableScroll(
              child: SizedBox(
                width: 760,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      color: BoColors.header,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 110,
                            child: Text(l10n.ivColWhen, style: _head),
                          ),
                          Expanded(
                            child: Text(l10n.ivColProduct, style: _head),
                          ),
                          cell(l10n.ivColExpected, 74, style: _head),
                          cell(l10n.ivColCounted, 70, style: _head),
                          cell(l10n.ivColDiff, 86, style: _head),
                          cell(l10n.ivColPesos, 86, style: _head),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 90,
                            child: Text(l10n.ivColWho, style: _head),
                          ),
                        ],
                      ),
                    ),
                    for (final l in shown.take(_shown)) _line(l10n, l, cell),
                  ],
                ),
              ),
            ),
          if (shown.length > _shown)
            TextButton(
              key: const Key('counts-more'),
              onPressed: () => setState(() => _shown += 60),
              child: Text(l10n.ivShowMore(shown.length - _shown)),
            ),
          if (lines.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: BoColors.border)),
              ),
              child: Text(
                l10n.ivCountsLegend,
                style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _line(
    AppLocalizations l10n,
    Map<String, dynamic> l,
    Widget Function(String, double, {TextStyle? style}) cell,
  ) {
    final diff = _i(l['difference']);
    final at = DateTime.parse(l['occurredAt'] as String).toLocal();
    final color = diff < 0
        ? BoColors.danger
        : diff > 0
        ? BoColors.info
        : BoColors.success;
    final big = diff.abs() >= 10;
    return Container(
      key: Key('count-${l['countId']}-${l['variantId']}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: big && diff < 0 ? BoColors.dangerBg : null,
        border: const Border(top: BorderSide(color: BoColors.divider)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              l10n.auPair(_dayHeading(l10n, at), _hm(at)),
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.saleLineTitle(
                    l['productName'] as String,
                    l['variantName'] as String,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  l['branchName'] as String,
                  style: const TextStyle(fontSize: 12, color: BoColors.muted),
                ),
              ],
            ),
          ),
          cell(_i(l['expected']).toString(), 74),
          cell(_i(l['counted']).toString(), 70),
          cell(
            diff == 0 ? l10n.ivExact : _signed(diff),
            86,
            style: TextStyle(fontWeight: FontWeight.w800, color: color),
          ),
          cell(
            l['costCents'] == null || diff == 0
                ? '—'
                : _signedCents(_i(l['costCents'])),
            86,
            style: TextStyle(color: diff == 0 ? BoColors.muted : color),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 90,
            child: Text(
              l['staffName'] as String,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _repeat(AppLocalizations l10n, List<Map<String, dynamic>> repeat) =>
      Card2(
        key: const Key('counts-repeat'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardTitle(l10n.ivRepeat),
            Text(
              l10n.ivRepeatHint,
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
            const SizedBox(height: 8),
            if (repeat.isEmpty)
              Text(
                l10n.ivRepeatNone,
                style: const TextStyle(color: BoColors.muted),
              ),
            for (final r in repeat)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.auPair(
                              l10n.saleLineTitle(
                                r['productName'] as String,
                                r['variantName'] as String,
                              ),
                              r['branchName'] as String,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            l10n.ivRepeatLine(_i(r['misses']), _i(r['counts'])),
                            style: const TextStyle(
                              fontSize: 12,
                              color: BoColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final s in (r['pattern'] as List))
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(left: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _i(s) < 0
                              ? BoColors.dangerDot
                              : _i(s) > 0
                              ? BoColors.infoDot
                              : BoColors.successDot,
                        ),
                      ),
                    SizedBox(
                      width: 56,
                      child: Text(
                        _signed(_i(r['netUnits'])),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _i(r['netUnits']) < 0
                              ? BoColors.danger
                              : BoColors.info,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );

  Widget _uncounted(AppLocalizations l10n, List<Map<String, dynamic>> list) =>
      Card2(
        key: const Key('counts-uncounted-list'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardTitle(l10n.ivUncounted),
            Text(
              list.isEmpty ? l10n.ivUncountedNone : l10n.ivUncountedHint,
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final u in list.take(30))
                  Tooltip(
                    message: u['branchName'] as String,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: BoColors.border),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        l10n.auPair(
                          l10n.saleLineTitle(
                            u['productName'] as String,
                            u['variantName'] as String,
                          ),
                          l10n.invPieces(_i(u['onHand'])),
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
}

// ----------------------------------------------------------------- Costos

/// Pesos typed as "4.50", "$4.50" or "4": cents, null when blank, -1 when
/// it is not a price.
int? parseCostCents(String text) {
  final t = text.replaceAll(r'$', '').replaceAll(',', '').trim();
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  if (v == null || v <= 0 || v > 100000) return -1;
  return (v * 100).round();
}

/// Margin over the price, 0..100, or null without a cost or a price.
double? marginOf(int? price, int? cost) =>
    cost == null || price == null || price <= 0
    ? null
    : (price - cost) * 100 / price;

class CostsTab extends ConsumerStatefulWidget {
  const CostsTab({super.key});

  @override
  ConsumerState<CostsTab> createState() => _CostsTabState();
}

class _CostsTabState extends ConsumerState<CostsTab> {
  String? _filter;
  String _search = '';
  String? _category;
  final _selected = <String>{};
  final _bulk = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _bulk.dispose();
    super.dispose();
  }

  Future<bool> _save(List<String> ids, String text) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final cents = parseCostCents(text);
    if (cents == -1) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.ivCostInvalid)));
      return false;
    }
    setState(() => _saving = true);
    try {
      final writes = ref.read(catalogWritesProvider);
      for (final id in ids) {
        await writes.setCost(id, cents);
      }
      ref.invalidate(costsOverviewProvider);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.ivCostsApplied(ids.length))),
      );
      return true;
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _loading(
      l10n,
      ref.watch(costsOverviewProvider),
      (d) => _body(l10n, _list(d['items'])),
    );
  }

  Widget _body(AppLocalizations l10n, List<Map<String, dynamic>> items) {
    int? cost(Map<String, dynamic> v) => (v['costCents'] as num?)?.toInt();
    double? margin(Map<String, dynamic> v) =>
        marginOf((v['priceCents'] as num?)?.toInt(), cost(v));
    final missing = items.where((v) => cost(v) == null).toList();
    final costed = items.where((v) => cost(v) != null).toList();
    final low = costed.where((v) => (margin(v) ?? 100) < 30).toList();
    final avg = costed.isEmpty
        ? null
        : costed.fold<double>(0, (a, v) => a + (margin(v) ?? 0)) /
              costed.length;
    final filter = _filter ?? (missing.isEmpty ? 'all' : 'missing');
    final categories = {
      for (final v in items) v['categoryName'] as String,
    }.toList()..sort();

    var rows = switch (filter) {
      'missing' => [
        ...missing,
      ]..sort((a, b) => _i(b['soldUnits30']).compareTo(_i(a['soldUnits30']))),
      'low' => [
        ...low,
      ]..sort((a, b) => (margin(a) ?? 0).compareTo(margin(b) ?? 0)),
      _ => items,
    };
    final q = _search.trim().toLowerCase();
    rows = [
      for (final v in rows)
        if ((_category == null || v['categoryName'] == _category) &&
            (q.isEmpty ||
                '${v['productName']} ${v['variantName']}'
                    .toLowerCase()
                    .contains(q)))
          v,
    ];

    return ListView(
      key: const Key('costs-list'),
      padding: const EdgeInsets.all(24),
      children: [
        exportRow(context, ref, 'costs', const {}),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 900;
            final progress = Card2(
              key: const Key('costs-progress'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.ivCostsCaptured,
                          style: const TextStyle(
                            fontSize: 13,
                            color: BoColors.muted,
                          ),
                        ),
                      ),
                      Text(
                        l10n.ivCostsCapturedValue(costed.length, items.length),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: items.isEmpty ? 0 : costed.length / items.length,
                      minHeight: 12,
                      color: BoColors.accent,
                      backgroundColor: BoColors.divider,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.ivCostsCapturedNote,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: BoColors.muted,
                    ),
                  ),
                ],
              ),
            );
            final avgTile = Tile(
              label: l10n.ivAvgMargin,
              value: avg == null ? '—' : _pct(l10n, avg),
              valueKey: const Key('costs-avg'),
              note: l10n.ivAvgMarginNote,
            );
            final lowTile = Tile(
              label: l10n.ivLowMargin,
              value: '${low.length}',
              valueKey: const Key('costs-low'),
              alert: low.isNotEmpty,
              note: l10n.ivLowMarginNote,
            );
            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  progress,
                  const SizedBox(height: 12),
                  tileGrid([avgTile, lowTile]),
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 2, child: progress),
                  const SizedBox(width: 12),
                  Expanded(child: avgTile),
                  const SizedBox(width: 12),
                  Expanded(child: lowTile),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        Card2(
          padding: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _Pill(
                          key: const Key('costs-filter-missing'),
                          label: l10n.ivFilterMissing(missing.length),
                          selected: filter == 'missing',
                          onTap: () => setState(() => _filter = 'missing'),
                        ),
                        _Pill(
                          key: const Key('costs-filter-low'),
                          label: l10n.ivFilterLow(low.length),
                          selected: filter == 'low',
                          onTap: () => setState(() => _filter = 'low'),
                        ),
                        _Pill(
                          key: const Key('costs-filter-all'),
                          label: l10n.ivFilterAll(items.length),
                          selected: filter == 'all',
                          onTap: () => setState(() => _filter = 'all'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 220,
                          child: TextField(
                            key: const Key('costs-search'),
                            onChanged: (v) => setState(() => _search = v),
                            decoration: InputDecoration(
                              isDense: true,
                              prefixIcon: const Icon(Icons.search, size: 18),
                              hintText: l10n.ivSearch,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        DropdownButton<String?>(
                          key: const Key('costs-category'),
                          value: _category,
                          underline: const SizedBox.shrink(),
                          items: [
                            DropdownMenuItem(
                              value: null,
                              child: Text(l10n.ivAllCategories),
                            ),
                            for (final c in categories)
                              DropdownMenuItem(value: c, child: Text(c)),
                          ],
                          onChanged: (v) => setState(() => _category = v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_selected.isNotEmpty)
                Container(
                  key: const Key('costs-bulk'),
                  color: BoColors.accentSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.ivSelected(_selected.length),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          key: const Key('costs-bulk-field'),
                          controller: _bulk,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.ivCostForAll,
                            prefixText: r'$',
                            filled: true,
                            fillColor: BoColors.surface,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      FilledButton(
                        key: const Key('costs-bulk-apply'),
                        style: FilledButton.styleFrom(
                          backgroundColor: BoColors.accent,
                        ),
                        onPressed: _saving
                            ? null
                            : () async {
                                final ok = await _save(
                                  _selected.toList(),
                                  _bulk.text,
                                );
                                if (ok && mounted) {
                                  setState(() {
                                    _selected.clear();
                                    _bulk.clear();
                                  });
                                }
                              },
                        child: Text(l10n.ivApply),
                      ),
                      TextButton(
                        key: const Key('costs-bulk-clear'),
                        onPressed: () => setState(_selected.clear),
                        child: Text(l10n.ivClearSelection),
                      ),
                    ],
                  ),
                ),
              AdminTableScroll(
                child: SizedBox(
                  width: 960,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        color: BoColors.header,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 9,
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 44),
                            Expanded(
                              flex: 3,
                              child: Text(l10n.ivColProduct, style: _head),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(l10n.ivColCategory, style: _head),
                            ),
                            SizedBox(
                              width: 90,
                              child: Text(
                                l10n.ivColPrice,
                                style: _head,
                                textAlign: TextAlign.right,
                              ),
                            ),
                            const SizedBox(width: 16),
                            SizedBox(
                              width: 130,
                              child: Text(l10n.ivColCostPiece, style: _head),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(l10n.ivColMargin, style: _head),
                            ),
                            SizedBox(
                              width: 80,
                              child: Text(
                                l10n.ivColSold,
                                style: _head,
                                textAlign: TextAlign.right,
                              ),
                            ),
                            SizedBox(
                              width: 96,
                              child: Text(
                                l10n.ivColUpdated,
                                style: _head,
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (rows.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l10n.ivNoMatches,
                            style: const TextStyle(color: BoColors.muted),
                          ),
                        ),
                      for (final v in rows)
                        _CostRow(
                          key: ValueKey('cost-row-${v['variantId']}'),
                          v: v,
                          selected: _selected.contains(v['variantId']),
                          enabled: !_saving,
                          onSelect: (on) => setState(
                            () => on
                                ? _selected.add(v['variantId'] as String)
                                : _selected.remove(v['variantId']),
                          ),
                          onSave: (text) =>
                              _save([v['variantId'] as String], text),
                        ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: BoColors.border)),
                ),
                child: Text(
                  l10n.ivCostsHelp,
                  style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One size: a checkbox, its price, the cost typed in place and its margin.
class _CostRow extends StatefulWidget {
  const _CostRow({
    super.key,
    required this.v,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    required this.onSave,
  });

  final Map<String, dynamic> v;
  final bool selected;
  final bool enabled;
  final ValueChanged<bool> onSelect;
  final Future<bool> Function(String text) onSave;

  @override
  State<_CostRow> createState() => _CostRowState();
}

class _CostRowState extends State<_CostRow> {
  late final _field = TextEditingController(text: _text);
  final _focus = FocusNode();

  int? get _cost => (widget.v['costCents'] as num?)?.toInt();
  String get _text => _cost == null ? '' : (_cost! / 100).toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(covariant _CostRow old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _field.text != _text) _field.text = _text;
  }

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _commit() async {
    if (parseCostCents(_field.text) == _cost) return;
    final ok = await widget.onSave(_field.text);
    if (!ok && mounted) _field.text = _text;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final v = widget.v;
    final price = (v['priceCents'] as num?)?.toInt();
    final margin = marginOf(price, _cost);
    final updated = v['costUpdatedAt'] == null
        ? null
        : DateTime.now()
              .difference(DateTime.parse(v['costUpdatedAt'] as String))
              .inDays;
    final color = margin == null
        ? BoColors.muted
        : margin < 30
        ? BoColors.warningDot
        : BoColors.successDot;
    return Container(
      key: Key('cost-${v['variantId']}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: widget.selected ? BoColors.accentSoft : null,
        border: const Border(top: BorderSide(color: BoColors.divider)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Checkbox(
              key: Key('cost-select-${v['variantId']}'),
              value: widget.selected,
              activeColor: BoColors.accent,
              onChanged: (on) => widget.onSelect(on == true),
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v['productName'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  v['variantName'] as String,
                  style: const TextStyle(fontSize: 12, color: BoColors.muted),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              v['categoryName'] as String,
              style: const TextStyle(fontSize: 13, color: BoColors.muted),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              price == null ? '—' : formatCents(price),
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 130,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 112,
                child: TextField(
                  key: Key('cost-field-${v['variantId']}'),
                  controller: _field,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onSubmitted: (_) => _commit(),
                  decoration: InputDecoration(
                    isDense: true,
                    prefixText: r'$',
                    hintText: l10n.ivNoCost,
                    filled: _cost == null,
                    fillColor: BoColors.warningBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: _cost == null
                            ? BoColors.warningDot
                            : BoColors.border,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: margin == null
                ? const Text('—', style: TextStyle(color: BoColors.muted))
                : Row(
                    children: [
                      Expanded(child: _bar(margin / 100, color)),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 48,
                        child: Text(
                          _pct(l10n, margin),
                          key: Key('cost-margin-${v['variantId']}'),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: margin < 30
                                ? BoColors.warning
                                : BoColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          SizedBox(
            width: 80,
            child: Text(
              _i(v['soldUnits30']).toString(),
              textAlign: TextAlign.right,
            ),
          ),
          SizedBox(
            width: 96,
            child: Text(
              updated == null
                  ? '—'
                  : updated == 0
                  ? l10n.ivToday
                  : l10n.ivDaysAgo(updated),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
