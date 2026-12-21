import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/generated/models/lines2.dart';
import 'package:bakery_pos/core/api/generated/models/lines3.dart';
import 'package:bakery_pos/core/api/generated/models/stock_check.dart';
import 'package:bakery_pos/core/api/generated/models/stock_event.dart';
import 'package:bakery_pos/core/api/generated/models/stock_event_kind.dart';
import 'package:bakery_pos/core/api/generated/models/stock_level.dart';
import 'package:bakery_pos/core/api/generated/models/stock_summary.dart';
import 'package:bakery_pos/core/api/generated/models/waste_by_reason.dart';
import 'package:bakery_pos/core/api/generated/models/waste_reason.dart';
import 'package:bakery_pos/core/api/generated/models/transfer.dart';
import 'package:bakery_pos/core/api/generated/models/transfer_create.dart';
import 'package:bakery_pos/core/api/generated/models/transfer_receive.dart';
import 'package:bakery_pos/core/api/generated/models/transfer_status.dart';
import 'package:bakery_pos/core/api/catalog_writes.dart';
import 'package:bakery_pos/core/api/generated/models/variant_cost.dart';
import 'package:bakery_pos/core/api/generated/models/waste_page.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/auth/data/backoffice_auth_service.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/features/reports/presentation/reports_screen.dart'
    show exportReport;
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _levelsProvider = FutureProvider.autoDispose<List<StockLevel>>((
  ref,
) async {
  final res = await ref.read(restClientProvider).stock.listStockLevels();
  return res.items;
});

final _checkProvider = FutureProvider.autoDispose<StockCheck>(
  (ref) => ref.read(restClientProvider).stock.latestStockCheck(),
);

final _transfersProvider = FutureProvider.autoDispose<List<Transfer>>((
  ref,
) async {
  final res = await ref.read(restClientProvider).stock.listTransfers();
  return res.items;
});

final _costsProvider = FutureProvider.autoDispose<List<VariantCost>>((
  ref,
) async {
  final res = await ref.read(restClientProvider).catalog.listCosts();
  return res.items;
});

final _wasteProvider = FutureProvider.autoDispose<WastePage>(
  (ref) => ref.read(restClientProvider).stock.listWaste(),
);

String stockEventLabel(StockEventKind kind, AppLocalizations l10n) =>
    switch (kind) {
      StockEventKind.production => l10n.stockEventProduction,
      StockEventKind.sale => l10n.stockEventSale,
      StockEventKind.refundReturn => l10n.stockEventRefund,
      StockEventKind.waste => l10n.stockEventWaste,
      StockEventKind.transferOut => l10n.stockEventTransferOut,
      StockEventKind.transferIn => l10n.stockEventTransferIn,
      StockEventKind.countAdjust => l10n.stockEventCount,
      _ => kind.json ?? '—',
    };

String _wasteReason(String reason, AppLocalizations l10n) => switch (reason) {
  'BURNT' => l10n.wasteReasonBurnt,
  'EXPIRED' => l10n.wasteReasonExpired,
  'DAMAGED' => l10n.wasteReasonDamaged,
  _ => l10n.wasteReasonUnsold,
};

/// Which branch and how many days the Inventario page shows (M21).
typedef _Filter = ({String? branchId, int days});

final _summaryProvider = FutureProvider.autoDispose
    .family<StockSummary, _Filter>((ref, f) {
      final to = DateTime.now().toUtc();
      return ref
          .read(restClientProvider)
          .stock
          .getStockSummary(
            branchId: f.branchId,
            from: to.subtract(Duration(days: f.days)),
            to: to,
          );
    });

final _eventsProvider = FutureProvider.autoDispose
    .family<List<StockEvent>, ({String branchId, StockEventKind? kind})>((
      ref,
      q,
    ) async {
      final res = await ref
          .read(restClientProvider)
          .stock
          .listStockEvents(branchId: q.branchId, kind: q.kind, limit: 100);
      return res.items;
    });

/// Back office Inventario (M21 design): Resumen with value, waste and the
/// nightly check; stock by product; the branch's movements and counts;
/// waste with its cost; transfers; and costs for whoever may see them.
class StockAdminScreen extends ConsumerStatefulWidget {
  const StockAdminScreen({super.key});

  @override
  ConsumerState<StockAdminScreen> createState() => _StockAdminScreenState();
}

class _StockAdminScreenState extends ConsumerState<StockAdminScreen> {
  String? _branchId;
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final costs =
        ref
            .watch(backofficeAuthServiceProvider)
            .currentSession
            ?.permissions
            .contains('catalog.cost') ==
        true;
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final f = (branchId: _branchId, days: _days);
    // Movements need one branch: the chosen one, or the first.
    final moveBranch = _branchId ?? branches.firstOrNull?.id;
    final transfersPending =
        (ref.watch(_transfersProvider).value ?? const <Transfer>[])
            .where((t) => t.status == TransferStatus.sent)
            .length;

    Widget tab(String key, String text, [int? badge]) => Tab(
      key: Key(key),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text),
          if (badge != null && badge > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: BoColors.infoBg,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                badge.toString(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: BoColors.info,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return DefaultTabController(
      length: costs ? 7 : 6,
      child: Scaffold(
        backgroundColor: BoColors.page,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: BoColors.surface,
              padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.stockInventory,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: BoColors.ink,
                        ),
                      ),
                      Wrap(
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _Choice<String?>(
                            key: const Key('inv-branch'),
                            value: _branchId,
                            options: {
                              null: l10n.invAllBranches,
                              for (final b in branches) b.id: b.name,
                            },
                            onChanged: (v) => setState(() => _branchId = v),
                          ),
                          _Choice<int>(
                            key: const Key('inv-period'),
                            value: _days,
                            options: {
                              1: l10n.invPeriodToday,
                              7: l10n.invPeriodWeek,
                              30: l10n.invPeriodMonth,
                            },
                            onChanged: (v) => setState(() => _days = v ?? 7),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: BoColors.ink,
                    unselectedLabelColor: BoColors.muted,
                    indicatorColor: BoColors.accent,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                    tabs: [
                      tab('tab-summary', l10n.invTabSummary),
                      tab('tab-levels', l10n.stockByAge),
                      tab('tab-moves', l10n.invTabMoves),
                      tab('tab-waste', l10n.stockWaste),
                      tab(
                        'tab-transfers',
                        l10n.stockTransfers,
                        transfersPending,
                      ),
                      tab('tab-counts', l10n.invTabCounts),
                      if (costs) tab('tab-costs', l10n.stockCosts),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: BoColors.border),
            Expanded(
              child: TabBarView(
                children: [
                  _SummaryTab(filter: f, moveBranch: moveBranch, costs: costs),
                  _LevelsTab(branchId: _branchId, costs: costs),
                  _MovesTab(branchId: moveBranch),
                  const _WasteTab(),
                  const _TransfersTab(),
                  _MovesTab(
                    branchId: moveBranch,
                    kind: StockEventKind.countAdjust,
                  ),
                  if (costs) const _CostsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: BoColors.surface,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: BoColors.border),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        items: [
          for (final e in options.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: onChanged,
      ),
    ),
  );
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    super.key,
    required this.title,
    required this.value,
    required this.sub,
    this.color = BoColors.ink,
  });

  final String title;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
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
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: BoColors.body,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          sub,
          maxLines: 2,
          style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
        ),
      ],
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({
    super.key,
    required this.title,
    this.hint,
    required this.child,
  });

  final String title;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: BoColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: BoColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: BoColors.ink,
          ),
        ),
        if (hint != null)
          Text(
            hint!,
            style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
          ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

Color _reasonColor(WasteReason r) => switch (r) {
  WasteReason.expired => const Color(0xFFD9A441),
  WasteReason.burnt => BoColors.danger,
  WasteReason.damaged => BoColors.info,
  _ => const Color(0xFF8C8378),
};

class _SummaryTab extends ConsumerWidget {
  const _SummaryTab({
    required this.filter,
    required this.moveBranch,
    required this.costs,
  });

  final _Filter filter;
  final String? moveBranch;
  final bool costs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final summary = ref.watch(_summaryProvider(filter));
    final levels = ref.watch(_levelsProvider).value ?? const <StockLevel>[];
    final check = ref.watch(_checkProvider).value;
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final transfers = ref.watch(_transfersProvider).value ?? const [];
    final names = {for (final b in branches) b.id: b.name};
    final mine = [
      for (final l in levels)
        if (filter.branchId == null || l.branchId == filter.branchId) l,
    ];
    final dueByBranch = <String, int>{};
    for (final l in mine) {
      dueByBranch[l.branchId] =
          (dueByBranch[l.branchId] ?? 0) + l.wasteDueUnits;
    }
    final due = dueByBranch.values.fold(0, (a, b) => a + b);
    final s = summary.value;
    final pct = s == null || s.producedUnits <= 0
        ? null
        : s.wastedUnits * 1000 ~/ s.producedUnits / 10;

    final kpis = [
      _Kpi(
        key: const Key('kpi-value'),
        title: l10n.invKpiValue,
        value: s == null ? '—' : formatCents(s.stockValueCents),
        sub: s == null || s.uncostedVariants == 0
            ? l10n.invKpiValueSub
            : l10n.invKpiValueMissing(s.uncostedVariants),
      ),
      _Kpi(
        key: const Key('kpi-waste'),
        title: l10n.invKpiWaste,
        value: s == null ? '—' : formatCents(s.wasteCostCents),
        sub: s == null
            ? ''
            : pct == null
            ? l10n.invKpiWastePieces(s.wastedUnits)
            : l10n.invKpiWastePct(s.wastedUnits, pct.toStringAsFixed(1)),
        color: (s?.wasteCostCents ?? 0) > 0 ? BoColors.danger : BoColors.ink,
      ),
      _Kpi(
        key: const Key('kpi-due'),
        title: l10n.stockWasteList,
        value: l10n.invPieces(due),
        sub: [
          for (final e in dueByBranch.entries)
            '${names[e.key] ?? '—'} ${e.value}',
        ].join(' · '),
      ),
      _Kpi(
        key: const Key('stock-check'),
        title: l10n.invKpiCheck,
        value: check?.checkedAt == null
            ? '—'
            : check!.mismatches == 0
            ? l10n.invCheckOk
            : l10n.stockCheckBad(check.mismatches),
        sub: check?.checkedAt == null
            ? ''
            : formatAdminDateTime(check!.checkedAt!),
        color: (check?.mismatches ?? 0) == 0
            ? BoColors.success
            : BoColors.danger,
      ),
    ];

    final reasons = s?.wasteByReason ?? const <WasteByReason>[];
    final reasonTotal = reasons.fold(0, (a, r) => a + r.units);
    // What was made, sold and thrown away per product in these days, for
    // the accountant (moved here from Reportes, M28).
    String ymd(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final today = DateTime.now();
    final exportQuery = {
      'from': ymd(today.subtract(Duration(days: filter.days))),
      'to': ymd(today),
      'branchId': ?filter.branchId,
    };
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              l10n.rrStockExport,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            OutlinedButton.icon(
              key: const Key('export-stock-xlsx'),
              icon: const Icon(Icons.table_view_outlined),
              label: Text(l10n.reportsExportExcel),
              onPressed: () =>
                  exportReport(context, ref, 'stock', exportQuery, 'xlsx'),
            ),
            OutlinedButton.icon(
              key: const Key('export-stock-csv'),
              icon: const Icon(Icons.description_outlined),
              label: Text(l10n.reportsExportCsv),
              onPressed: () =>
                  exportReport(context, ref, 'stock', exportQuery, 'csv'),
            ),
            OutlinedButton.icon(
              key: const Key('export-stock-pdf'),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(l10n.reportsExportPdf),
              onPressed: () =>
                  exportReport(context, ref, 'stock', exportQuery, 'pdf'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Panel(
          key: const Key('waste-reasons'),
          title: l10n.invByReason,
          hint: l10n.invByReasonHint,
          child: reasons.isEmpty
              ? Text(
                  l10n.stockNoWaste,
                  style: const TextStyle(color: BoColors.muted),
                )
              : Column(
                  children: [
                    for (final r in reasons)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 96,
                              child: Text(_wasteReason(r.reason.json!, l10n)),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  minHeight: 10,
                                  value: reasonTotal == 0
                                      ? 0
                                      : r.units / reasonTotal,
                                  backgroundColor: BoColors.divider,
                                  color: _reasonColor(r.reason),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 56,
                              child: Text(
                                l10n.invPieces(r.units),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (s!.topWaste.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.invTopWaste(
                          s.topWaste
                              .take(3)
                              .map(
                                (t) => t.costCents > 0
                                    ? '${t.productName} (${formatCents(t.costCents)})'
                                    : '${t.productName} (${t.units})',
                              )
                              .join(', '),
                        ),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: BoColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _Panel(
          title: l10n.stockTransfers,
          child: transfers.isEmpty
              ? Text(
                  l10n.stockNoTransfers,
                  style: const TextStyle(color: BoColors.muted),
                )
              : Column(
                  children: [
                    for (final t in transfers.take(3))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            AdminStatusChip(
                              label: t.flagged
                                  ? l10n.invTransferFlagged
                                  : t.status == TransferStatus.sent
                                  ? l10n.invTransferOnTheWay
                                  : l10n.invTransferDone,
                              tone: t.flagged
                                  ? BoTone.danger
                                  : t.status == TransferStatus.sent
                                  ? BoTone.info
                                  : BoTone.success,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.stockTransferLine(
                                  names[t.fromBranchId] ?? '—',
                                  names[t.toBranchId] ?? '—',
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              formatAdminTime(t.sentAt),
                              style: const TextStyle(color: BoColors.muted),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        if (moveBranch != null)
          _Panel(
            title: l10n.invLatestMoves,
            child: _MovesList(branchId: moveBranch!, limit: 6, dense: true),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 1100;
        return ListView(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          children: [
            if (summary.hasError)
              AdminErrorBanner(message: commonAdminError(l10n, summary.error!)),
            LayoutBuilder(
              builder: (context, cc) {
                final per = cc.maxWidth >= 900 ? 4 : 2;
                final w = (cc.maxWidth - 12 * (per - 1)) / per;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final k in kpis) SizedBox(width: w, child: k),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _LevelsTable(
                      levels: mine,
                      costs: costs,
                      title: l10n.invLevelsTitle,
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(width: 380, child: side),
                ],
              )
            else ...[
              _LevelsTable(
                levels: mine,
                costs: costs,
                title: l10n.invLevelsTitle,
              ),
              const SizedBox(height: 16),
              side,
            ],
          ],
        );
      },
    );
  }
}

/// Stock by product: fresh, day-old, due for waste, total and its value.
class _LevelsTable extends ConsumerStatefulWidget {
  const _LevelsTable({
    required this.levels,
    required this.costs,
    required this.title,
    this.showBranch = false,
  });

  final List<StockLevel> levels;
  final bool costs;
  final String title;
  final bool showBranch;

  @override
  ConsumerState<_LevelsTable> createState() => _LevelsTableState();
}

class _LevelsTableState extends ConsumerState<_LevelsTable> {
  String _query = '';
  bool _onlyDue = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final costs = widget.costs
        ? {
            for (final c
                in ref.watch(_costsProvider).value ?? const <VariantCost>[])
              c.variantId: c.costCents,
          }
        : const <String, int?>{};
    final names = {
      for (final b in ref.watch(branchesServiceProvider).value ?? const [])
        b.id: b.name,
    };
    final q = _query.trim().toLowerCase();
    final rows = [
      for (final s in widget.levels)
        if ((!_onlyDue || s.wasteDueUnits > 0) &&
            (q.isEmpty ||
                '${s.productName} ${s.variantName}'.toLowerCase().contains(q)))
          s,
    ];
    return Container(
      decoration: BoxDecoration(
        color: BoColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BoColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 200,
                      child: TextField(
                        key: const Key('levels-search'),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search, size: 18),
                          hintText: l10n.prodSearch,
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                    FilterChip(
                      key: const Key('levels-only-due'),
                      label: Text(l10n.invOnlyDue),
                      selected: _onlyDue,
                      onSelected: (v) => setState(() => _onlyDue = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(l10n.stockEmpty, key: const Key('stock-empty')),
              ),
            )
          else
            AdminTableScroll(
              child: DataTable(
                showCheckboxColumn: false,
                headingRowColor: const WidgetStatePropertyAll(BoColors.header),
                columns: [
                  DataColumn(label: Text(l10n.stockProduct)),
                  if (widget.showBranch)
                    DataColumn(label: Text(l10n.staffBranch)),
                  DataColumn(label: Text(l10n.stockFresh), numeric: true),
                  DataColumn(label: Text(l10n.stockDayOld), numeric: true),
                  DataColumn(label: Text(l10n.stockWasteDue), numeric: true),
                  DataColumn(label: Text(l10n.stockTotal), numeric: true),
                  if (widget.costs)
                    DataColumn(label: Text(l10n.invValue), numeric: true),
                ],
                rows: [
                  for (final s in rows)
                    DataRow(
                      key: ValueKey('level-${s.branchId}-${s.variantId}'),
                      onSelectChanged: (_) => showDialog<void>(
                        context: context,
                        builder: (_) => _LedgerDialog(level: s),
                      ),
                      cells: [
                        DataCell(
                          Text(
                            l10n.saleLineTitle(s.productName, s.variantName),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (widget.showBranch)
                          DataCell(Text(names[s.branchId] ?? '—')),
                        DataCell(Text(s.freshUnits.toString())),
                        DataCell(Text(s.dayOldUnits.toString())),
                        DataCell(
                          s.wasteDueUnits > 0
                              ? AdminStatusChip(
                                  label: s.wasteDueUnits.toString(),
                                  tone: BoTone.danger,
                                )
                              : Text(
                                  s.wasteDueUnits.toString(),
                                  style: const TextStyle(
                                    color: BoColors.disabled,
                                  ),
                                ),
                        ),
                        DataCell(
                          Text(
                            s.onHand.toString(),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: s.onHand < 0 ? BoColors.danger : null,
                            ),
                          ),
                        ),
                        if (widget.costs)
                          DataCell(
                            Text(
                              costs[s.variantId] == null || s.onHand <= 0
                                  ? '—'
                                  : formatCents(costs[s.variantId]! * s.onHand),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              l10n.invLevelsHint,
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelsTab extends ConsumerWidget {
  const _LevelsTab({required this.branchId, required this.costs});

  final String? branchId;
  final bool costs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final levels = ref.watch(_levelsProvider);
    return levels.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AdminErrorBanner(message: commonAdminError(l10n, e)),
      data: (rows) => ListView(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
        children: [
          _LevelsTable(
            levels: [
              for (final l in rows)
                if (branchId == null || l.branchId == branchId) l,
            ],
            costs: costs,
            title: l10n.stockByAge,
            showBranch: branchId == null,
          ),
        ],
      ),
    );
  }
}

String _signed(int n) => n > 0 ? '+$n' : n.toString();

/// The branch's ledger, newest first: every product, or one kind.
class _MovesList extends ConsumerWidget {
  const _MovesList({
    required this.branchId,
    this.kind,
    this.limit,
    this.dense = false,
  });

  final String branchId;
  final StockEventKind? kind;
  final int? limit;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final events = ref.watch(_eventsProvider((branchId: branchId, kind: kind)));
    return events.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => AdminErrorBanner(message: commonAdminError(l10n, e)),
      data: (all) {
        final rows = limit == null ? all : all.take(limit!).toList();
        if (rows.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.stockEmpty,
              style: const TextStyle(color: BoColors.muted),
            ),
          );
        }
        return Column(
          key: Key('moves-${kind?.json ?? 'all'}'),
          children: [
            for (final e in rows)
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: dense ? 4 : 10,
                  horizontal: dense ? 0 : 16,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: dense ? 48 : 140,
                      child: Text(
                        dense
                            ? formatAdminTime(e.occurredAt)
                            : formatAdminDateTime(e.occurredAt),
                        style: const TextStyle(color: BoColors.muted),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        [
                          stockEventLabel(e.kind, l10n),
                          if (e.productName != null)
                            l10n.saleLineTitle(
                              e.productName!,
                              e.variantName ?? '',
                            ),
                          ?e.staffName,
                        ].join(' · '),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      _signed(e.quantity),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: e.quantity > 0
                            ? BoColors.success
                            : e.kind == StockEventKind.sale
                            ? BoColors.body
                            : BoColors.danger,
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

class _MovesTab extends StatefulWidget {
  const _MovesTab({required this.branchId, this.kind});

  final String? branchId;

  /// Fixed for Conteos; otherwise the chips pick it.
  final StockEventKind? kind;

  @override
  State<_MovesTab> createState() => _MovesTabState();
}

class _MovesTabState extends State<_MovesTab> {
  StockEventKind? _kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final branchId = widget.branchId;
    final kind = widget.kind ?? _kind;
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
      children: [
        if (widget.kind == null)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in [
                null,
                StockEventKind.production,
                StockEventKind.sale,
                StockEventKind.waste,
                StockEventKind.countAdjust,
                StockEventKind.transferOut,
                StockEventKind.transferIn,
                StockEventKind.refundReturn,
              ])
                ChoiceChip(
                  key: Key('moves-kind-${k?.json ?? 'all'}'),
                  label: Text(
                    k == null ? l10n.gridAll : stockEventLabel(k, l10n),
                  ),
                  selected: _kind == k,
                  onSelected: (_) => setState(() => _kind = k),
                ),
            ],
          )
        else
          Text(
            l10n.invCountsHint,
            style: const TextStyle(color: BoColors.muted),
          ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: BoColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: BoColors.border),
          ),
          child: branchId == null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.stockEmpty),
                )
              : _MovesList(branchId: branchId, kind: kind),
        ),
      ],
    );
  }
}

class _LedgerDialog extends ConsumerWidget {
  const _LedgerDialog({required this.level});

  final StockLevel level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.saleLineTitle(level.productName, level.variantName)),
      content: SizedBox(
        width: 460,
        height: 420,
        child: FutureBuilder<List<StockEvent>>(
          future: ref
              .read(restClientProvider)
              .stock
              .listStockEvents(
                branchId: level.branchId,
                variantId: level.variantId,
              )
              .then((p) => p.items),
          builder: (context, snap) {
            if (snap.hasError) {
              return AdminErrorBanner(
                message: commonAdminError(l10n, snap.error!),
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              key: const Key('ledger'),
              children: [
                for (final e in snap.data!)
                  ListTile(
                    dense: true,
                    title: Text(stockEventLabel(e.kind, l10n)),
                    subtitle: Text(formatAdminDateTime(e.occurredAt)),
                    trailing: Text(e.quantity.toString()),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonClose),
        ),
      ],
    );
  }
}

class _TransfersTab extends ConsumerWidget {
  const _TransfersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final transfers = ref.watch(_transfersProvider);
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final names = {for (final b in branches) b.id: b.name};
    return ListView(
      padding: const EdgeInsets.all(AppDimensions.paddingMedium),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('transfer-new'),
            icon: const Icon(Icons.local_shipping_outlined),
            label: Text(l10n.stockSendTransfer),
            onPressed: () async {
              await showDialog<void>(
                context: context,
                builder: (_) => const _SendDialog(),
              );
              ref
                ..invalidate(_transfersProvider)
                ..invalidate(_levelsProvider);
            },
          ),
        ),
        const SizedBox(height: AppDimensions.paddingSmall),
        transfers.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => AdminErrorBanner(message: commonAdminError(l10n, e)),
          data: (rows) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (rows.isEmpty) Center(child: Text(l10n.stockNoTransfers)),
              for (final t in rows)
                Card(
                  child: ListTile(
                    key: Key('transfer-${t.id}'),
                    leading: t.flagged
                        ? Icon(
                            Icons.flag,
                            color: BoColors.danger,
                            semanticLabel: l10n.stockTransferFlagged,
                          )
                        : null,
                    title: Text(
                      l10n.stockTransferLine(
                        names[t.fromBranchId] ?? '—',
                        names[t.toBranchId] ?? '—',
                      ),
                    ),
                    subtitle: Text(
                      [
                        for (final l in t.lines)
                          l10n.stockTransferUnits(
                            l.productName,
                            l.quantityReceived?.toString() ?? '—',
                            l.quantitySent,
                          ),
                      ].join(' · '),
                    ),
                    trailing: t.status == TransferStatus.sent
                        ? TextButton(
                            key: Key('receive-${t.id}'),
                            onPressed: () async {
                              await showDialog<void>(
                                context: context,
                                builder: (_) => _ReceiveDialog(transfer: t),
                              );
                              ref
                                ..invalidate(_transfersProvider)
                                ..invalidate(_levelsProvider);
                            },
                            child: Text(l10n.stockReceive),
                          )
                        : Text(formatAdminDateTime(t.receivedAt!)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SendDialog extends ConsumerStatefulWidget {
  const _SendDialog();

  @override
  ConsumerState<_SendDialog> createState() => _SendDialogState();
}

class _SendDialogState extends ConsumerState<_SendDialog> {
  String? _from;
  String? _to;
  final _fields = <String, TextEditingController>{};
  String? _error;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context)!;
    final lines = [
      for (final e in _fields.entries)
        if ((int.tryParse(e.value.text) ?? 0) > 0)
          Lines2(variantId: e.key, quantity: int.parse(e.value.text)),
    ];
    if (_from == null || _to == null || _from == _to || lines.isEmpty) {
      setState(() => _error = l10n.stockTransferIncomplete);
      return;
    }
    try {
      await ref
          .read(restClientProvider)
          .stock
          .sendTransfer(
            body: TransferCreate(
              fromBranchId: _from!,
              toBranchId: _to!,
              lines: lines,
            ),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = apiErrorCode(e) == 'CONFLICT'
              ? l10n.stockNotEnough
              : commonAdminError(l10n, e),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final levels = ref.watch(_levelsProvider).value ?? const <StockLevel>[];
    final mine = levels.where((s) => s.branchId == _from && s.onHand > 0);
    Widget pick(String label, String key, ValueChanged<String?> set) =>
        DropdownButtonFormField<String>(
          key: Key(key),
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final b in branches)
              DropdownMenuItem(value: b.id, child: Text(b.name)),
          ],
          onChanged: set,
        );
    return AlertDialog(
      title: Text(l10n.stockSendTransfer),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              pick(
                l10n.stockFromBranch,
                'transfer-from',
                (v) => setState(() => _from = v),
              ),
              pick(
                l10n.stockToBranch,
                'transfer-to',
                (v) => setState(() => _to = v),
              ),
              for (final s in mine)
                TextField(
                  key: Key('transfer-${s.variantId}'),
                  controller: _fields[s.variantId] ??= TextEditingController(),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: l10n.stockTransferField(
                      l10n.saleLineTitle(s.productName, s.variantName),
                      s.onHand,
                    ),
                  ),
                ),
              if (_error != null)
                Text(
                  _error!,
                  key: const Key('transfer-error'),
                  style: const TextStyle(color: BoColors.danger),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('transfer-send'),
          onPressed: _send,
          child: Text(l10n.stockSendTransfer),
        ),
      ],
    );
  }
}

class _ReceiveDialog extends ConsumerStatefulWidget {
  const _ReceiveDialog({required this.transfer});

  final Transfer transfer;

  @override
  ConsumerState<_ReceiveDialog> createState() => _ReceiveDialogState();
}

class _ReceiveDialogState extends ConsumerState<_ReceiveDialog> {
  late final _fields = [
    for (final l in widget.transfer.lines)
      TextEditingController(text: l.quantitySent.toString()),
  ];
  String? _error;

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _receive() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref
          .read(restClientProvider)
          .stock
          .receiveTransfer(
            transferId: widget.transfer.id,
            body: TransferReceive(
              lines: [
                for (final (i, l) in widget.transfer.lines.indexed)
                  Lines3(
                    variantId: l.variantId,
                    producedOn: l.producedOn,
                    quantityReceived: int.tryParse(_fields[i].text) ?? 0,
                  ),
              ],
            ),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = commonAdminError(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.stockReceive),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.stockReceiveHint),
              for (final (i, l) in widget.transfer.lines.indexed)
                TextField(
                  key: Key('receive-line-$i'),
                  controller: _fields[i],
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: l10n.stockReceiveField(
                      l10n.saleLineTitle(l.productName, l.variantName),
                      l.quantitySent,
                    ),
                  ),
                ),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: BoColors.danger)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('receive-save'),
          onPressed: _receive,
          child: Text(l10n.stockReceive),
        ),
      ],
    );
  }
}

class _WasteTab extends ConsumerWidget {
  const _WasteTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return ref
        .watch(_wasteProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => AdminErrorBanner(message: commonAdminError(l10n, e)),
          data: (page) => ListView(
            padding: const EdgeInsets.all(AppDimensions.paddingMedium),
            children: [
              Text(
                l10n.stockWasteTotal(formatCents(page.totalCostCents)),
                key: const Key('waste-total'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (page.items.isEmpty) Center(child: Text(l10n.stockNoWaste)),
              for (final w in page.items)
                ListTile(
                  key: Key('waste-${w.id}'),
                  title: Text(l10n.saleLineTitle(w.productName, w.variantName)),
                  subtitle: Text(
                    l10n.stockWasteLine(
                      _wasteReason(w.reason.json ?? w.reason.name, l10n),
                      formatAdminDateTime(w.occurredAt),
                      w.quantity,
                    ),
                  ),
                  trailing: Text(
                    w.costCents == null
                        ? '—'
                        : formatCents(w.costCents! * w.quantity),
                  ),
                ),
            ],
          ),
        );
  }
}

/// Branch managers enter the cost per piece for the waste report (decided
/// 4 Nov 2026). An empty field clears it.
class _CostsTab extends ConsumerWidget {
  const _CostsTab();

  Future<void> _edit(BuildContext context, WidgetRef ref, VariantCost v) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final cents = await showDialog<int?>(
      context: context,
      builder: (_) => _CostDialog(variant: v),
    );
    if (cents == v.costCents || (cents != null && cents < 1)) return;
    try {
      await ref.read(catalogWritesProvider).setCost(v.variantId, cents);
      ref.invalidate(_costsProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.stockCostSaved)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return ref
        .watch(_costsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => AdminErrorBanner(message: commonAdminError(l10n, e)),
          data: (rows) => ListView(
            key: const Key('costs-list'),
            padding: const EdgeInsets.all(AppDimensions.paddingMedium),
            children: [
              Text(l10n.stockCostHint),
              for (final v in rows)
                ListTile(
                  key: Key('cost-${v.variantId}'),
                  title: Text(l10n.saleLineTitle(v.productName, v.variantName)),
                  subtitle: Text(v.categoryName),
                  trailing: Text(
                    v.costCents == null ? '—' : formatCents(v.costCents!),
                  ),
                  onTap: () => _edit(context, ref, v),
                ),
            ],
          ),
        );
  }
}

/// Owns its field, so the closing animation never reads a disposed one.
class _CostDialog extends StatefulWidget {
  const _CostDialog({required this.variant});

  final VariantCost variant;

  @override
  State<_CostDialog> createState() => _CostDialogState();
}

class _CostDialogState extends State<_CostDialog> {
  late final _field = TextEditingController(
    text: widget.variant.costCents == null
        ? ''
        : centsToInput(widget.variant.costCents!),
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final v = widget.variant;
    return AlertDialog(
      title: Text(
        l10n.stockCostLabel(l10n.saleLineTitle(v.productName, v.variantName)),
      ),
      content: TextField(
        key: const Key('cost-field'),
        controller: _field,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          helperText: l10n.stockCostPrice(formatCents(v.priceCents)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(v.costCents),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('cost-save'),
          onPressed: () => Navigator.of(context)
              .pop(_field.text.trim().isEmpty ? null : parseCents(_field.text)),
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
