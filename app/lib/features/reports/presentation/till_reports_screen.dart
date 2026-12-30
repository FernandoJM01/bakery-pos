import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/models/branch.dart';
import '../../../core/api/generated/models/sales_group.dart';
import '../../../core/api/generated/models/sales_report.dart';
import '../../../core/api/generated/models/shift_detail.dart';
import '../../../core/api/generated/models/shift_summary.dart';
import '../../../core/api/generated/models/shift_status.dart';
import '../../../core/money/money.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../backoffice/common/admin_ui.dart';
import '../../shifts_admin/presentation/shifts_admin_screen.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/business_info.dart';
import '../../printing/domain/escpos.dart';
import '../../printing/domain/z_document.dart';
import '../../sale/domain/ticket.dart';
import '../../sales_history/presentation/date_range_dialog.dart';
import '../data/insights.dart';
import 'pulse_tab.dart';
import 'report_tabs.dart';

String _day(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _two(int n) => n.toString().padLeft(2, '0');
String _hm(DateTime t) {
  final l = t.toLocal();
  return '${_two(l.hour)}:${_two(l.minute)}';
}

/// The server's reports on a connected tablet: an alert never opens a
/// back office screen, there is none here.
class TillServerInsights extends ServerInsights {
  TillServerInsights(super.dio);

  @override
  bool get backoffice => false;
}

enum TillRange { today, yesterday, week, date }

/// What the day summary prints: the period's figures, each shift and what
/// sold most.
class DaySummary {
  const DaySummary({
    required this.totals,
    required this.products,
    required this.shifts,
  });

  final SalesReport totals;
  final SalesReport products;
  final List<ShiftDetail> shifts;
}

/// The figures a printed summary needs, from the server or from a Light
/// tablet's own records.
class SummaryFigures {
  const SummaryFigures({
    required this.netCents,
    required this.tickets,
    required this.pieces,
    required this.refundCents,
    required this.discountCents,
    required this.shifts,
    required this.top,
  });

  /// From the server's reports and shifts (connected tablet).
  factory SummaryFigures.fromServer(AppLocalizations l10n, DaySummary s) {
    final t = s.totals.totals;
    final top = [...s.products.items]
      ..sort(
        (a, b) => (b.netCents - b.refundCents) - (a.netCents - a.refundCents),
      );
    return SummaryFigures(
      netCents: t.netCents - t.refundCents,
      tickets: t.saleCount,
      pieces: s.products.items.fold<int>(0, (a, r) => a + (r.quantity ?? 0)),
      refundCents: t.refundCents,
      discountCents: t.discountCents,
      shifts: [
        for (final sh in s.shifts)
          (
            '${_hm(sh.openedAt)} ${sh.openedByName}',
            '${formatCents(sh.salesCents)} '
                '${shiftOutcome(l10n, sh.status, sh.varianceCents)}',
          ),
      ],
      top: [
        for (final r in top)
          (r.quantity ?? 0, r.label, r.netCents - r.refundCents),
      ],
    );
  }

  final int netCents;
  final int tickets;
  final int pieces;
  final int refundCents;
  final int discountCents;

  /// Each shift: who and when, then what it sold or how it closed.
  final List<(String, String)> shifts;

  /// Pieces, name and amount, best seller first.
  final List<(int, String, int)> top;

  int get averageCents => tickets == 0 ? 0 : netCents ~/ tickets;
}

/// The day summary for the ticket printer (Reportes on the tablet).
List<PrintLine> daySummaryDocument(
  AppLocalizations l10n,
  SummaryFigures f, {
  required String period,
  String? branch,
  BusinessInfo business = BusinessInfo.demo,
  required String printedBy,
  required DateTime now,
}) => [
  PrintLine(business.tradeName, bold: true, center: true, large: true),
  if (branch != null) PrintLine(branch, center: true),
  const PrintLine.rule(),
  PrintLine(l10n.trTicketTitle, bold: true, center: true, large: true),
  PrintLine(period, center: true),
  const PrintLine.rule(),
  PrintLine(
    l10n.trSold,
    right: formatCents(f.netCents),
    bold: true,
    large: true,
  ),
  PrintLine(l10n.hiTickets, right: '${f.tickets}'),
  PrintLine(l10n.hiAverage, right: formatCents(f.averageCents)),
  PrintLine(l10n.trPieces, right: '${f.pieces}'),
  if (f.shifts.isNotEmpty) ...[
    const PrintLine.rule(),
    PrintLine(l10n.trByShift, bold: true),
    for (final (who, how) in f.shifts) PrintLine(who, right: how),
  ],
  if (f.top.isNotEmpty) ...[
    const PrintLine.rule(),
    PrintLine(l10n.trTopProducts, bold: true),
    for (final (qty, name, cents) in f.top.take(10))
      PrintLine(l10n.receiptLineQty(qty, name), right: formatCents(cents)),
  ],
  const PrintLine.rule(),
  PrintLine(l10n.trRefunds, right: formatCents(f.refundCents)),
  if (f.discountCents > 0)
    PrintLine(l10n.hiDiscount, right: formatCents(f.discountCents)),
  const PrintLine.rule(),
  PrintLine(l10n.trPrintedBy(printedBy, formatPrintDate(now)), center: true),
];

/// How a shift ended, in a word or two: still open, balanced, short or over.
String shiftOutcome(AppLocalizations l10n, ShiftStatus status, int? variance) {
  if (status == ShiftStatus.open) return l10n.trShiftOpen;
  final v = variance ?? 0;
  if (v == 0) return l10n.trBalanced;
  return v < 0 ? l10n.trShort(formatCents(-v)) : l10n.trOver(formatCents(v));
}

/// **Reportes** on a connected tablet: what the owner and the managers see
/// on the server's website (¿Cómo vamos?, Resumen, Ventas por producto),
/// for the tablet's branch or, for the owner, any branch. Needs the server;
/// Historial keeps showing this till's sales while offline.
class TillReportsScreen extends ConsumerStatefulWidget {
  const TillReportsScreen({super.key});

  @override
  ConsumerState<TillReportsScreen> createState() => _TillReportsScreenState();
}

class _TillReportsScreenState extends ConsumerState<TillReportsScreen> {
  TillRange _range = TillRange.today;
  DateTimeRange? _custom;
  String? _branchId;
  bool _branchReady = false;
  List<Branch> _branches = const [];
  bool _printing = false;
  late final InsightsSource _source = TillServerInsights(ref.read(dioProvider));

  bool get _allBranches =>
      ref.read(tillSessionProvider)?.hasPermission('reports.all') == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    String? branch;
    try {
      branch = await ref.read(enrolledBranchIdProvider.future);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _branchId = branch;
      _branchReady = true;
    });
    if (_allBranches) {
      try {
        final list = await ref.read(restClientProvider).branches.listBranches();
        if (mounted) {
          setState(
            () => _branches = [
              for (final b in list)
                if (b.isActive) b,
            ],
          );
        }
      } catch (_) {}
    }
  }

  DateTime get _today => dayOf(ref.read(saleClockProvider)().toLocal());

  DateTimeRange get _window {
    final today = _today;
    return switch (_range) {
      TillRange.today => DateTimeRange(start: today, end: today),
      TillRange.yesterday => DateTimeRange(
        start: today.subtract(const Duration(days: 1)),
        end: today.subtract(const Duration(days: 1)),
      ),
      TillRange.week => DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      ),
      TillRange.date => _custom!,
    };
  }

  Future<void> _pickDate() async {
    final today = _today;
    final picked = await showSalesRangeDialog(
      context,
      today: today,
      first: DateTime(today.year - 2),
      initial: _custom ?? _window,
    );
    if (picked != null && mounted) {
      setState(() {
        _custom = picked;
        _range = TillRange.date;
      });
    }
  }

  String _periodLabel(DateTimeRange w) {
    final m = MaterialLocalizations.of(context);
    if (w.start == w.end) return m.formatMediumDate(w.start);
    return '${m.formatShortMonthDay(w.start)} – ${m.formatShortMonthDay(w.end)}';
  }

  Future<DaySummary> _summary(DateTimeRange w) async {
    final api = ref.read(restClientProvider);
    final from = _day(w.start), to = _day(w.end);
    final r = await Future.wait([
      api.reports.getSalesReport(
        from: from,
        to: to,
        groupBy: SalesGroup.day,
        branchId: _branchId,
      ),
      api.reports.getSalesReport(
        from: from,
        to: to,
        groupBy: SalesGroup.product,
        branchId: _branchId,
      ),
    ]);
    final page = await api.shifts.listShifts(
      from: w.start,
      to: w.end.add(const Duration(days: 1)),
      branchId: _branchId,
      limit: 20,
    );
    final shifts = await Future.wait([
      for (final s in page.items) api.shifts.getShift(shiftId: s.id),
    ]);
    shifts.sort((a, b) => a.openedAt.compareTo(b.openedAt));
    return DaySummary(totals: r[0], products: r[1], shifts: shifts);
  }

  Future<void> _print() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final w = _window;
    final period = _periodLabel(w);
    final branch = _branches
        .where((b) => b.id == _branchId)
        .map((b) => b.name)
        .firstOrNull;
    final who = ref.read(tillSessionProvider)?.staff.displayName ?? '';
    setState(() => _printing = true);
    var ok = false;
    try {
      final s = await _summary(w);
      ok = await ref
          .read(printerServiceProvider)
          .print(
            daySummaryDocument(
              l10n,
              SummaryFigures.fromServer(l10n, s),
              period: period,
              branch: branch,
              business: ref.read(businessInfoProvider),
              printedBy: who,
              now: ref.read(saleClockProvider)(),
            ),
          );
    } on DioException {
      ok = false;
    } on Object {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _printing = false);
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? l10n.trPrinted : l10n.hiPrintFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (!_branchReady) {
      return const Center(child: CircularProgressIndicator());
    }
    final w = _window;
    final from = _day(w.start), to = _day(w.end);
    final isToday = w.end == _today;
    final key = '$_branchId$from$to';
    Widget chip(TillRange r, String label) => ChoiceChip(
      key: Key('tr-range-${r.name}'),
      label: Text(label),
      selected: _range == r,
      onSelected: (_) {
        if (r == TillRange.date) {
          _pickDate();
        } else {
          setState(() => _range = r);
        }
      },
    );
    return Theme(
      data: AppTheme.backoffice(),
      child: ColoredBox(
        color: BoColors.page,
        child: DefaultTabController(
          length: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_allBranches && _branches.length > 1)
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String?>(
                          key: const Key('tr-branch'),
                          isExpanded: true,
                          initialValue: _branchId,
                          decoration: InputDecoration(
                            labelText: l10n.staffBranch,
                            isDense: true,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: null,
                              child: Text(l10n.allBranches),
                            ),
                            for (final b in _branches)
                              DropdownMenuItem(
                                value: b.id,
                                child: Text(b.name),
                              ),
                          ],
                          onChanged: (v) => setState(() => _branchId = v),
                        ),
                      ),
                    chip(TillRange.today, l10n.hiToday),
                    chip(TillRange.yesterday, l10n.hiYesterday),
                    chip(TillRange.week, l10n.hiWeek),
                    chip(
                      TillRange.date,
                      _range == TillRange.date
                          ? _periodLabel(w)
                          : l10n.trPickDate,
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      key: const Key('tr-print'),
                      onPressed: _printing ? null : _print,
                      icon: _printing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.print_outlined),
                      label: Text(l10n.trPrint),
                    ),
                  ],
                ),
              ),
              Material(
                color: BoColors.page,
                child: TabBar(
                  key: const Key('tr-tabs'),
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    Tab(key: const Key('tr-tab-pulse'), text: l10n.rpTabPulse),
                    Tab(
                      key: const Key('tr-tab-summary'),
                      text: l10n.reportsDashboard,
                    ),
                    Tab(
                      key: const Key('tr-tab-products'),
                      text: l10n.trTabProducts,
                    ),
                    Tab(
                      key: const Key('tr-tab-shifts'),
                      text: l10n.tuTabShifts,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: TabBarView(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isToday)
                          CashNowCard(
                            key: ValueKey('cn$_branchId'),
                            branchId: _branchId,
                          ),
                        Expanded(
                          child: PulseTab(
                            key: ValueKey('p$_branchId$to'),
                            branchId: _branchId,
                            date: to,
                            source: _source,
                          ),
                        ),
                      ],
                    ),
                    PeriodSummaryTab(
                      key: ValueKey('d$key'),
                      branchId: _branchId,
                      from: from,
                      to: to,
                    ),
                    SalesTab(
                      key: ValueKey('s$key'),
                      branchId: _branchId,
                      from: from,
                      to: to,
                      initialGroup: SalesGroup.product,
                    ),
                    TillShiftsTab(
                      key: ValueKey('t$key'),
                      branchId: _branchId,
                      range: w,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// **Caja ahora**: each open shift of the branch, its sales, the float and
/// how much cash should be in the drawer. Only reports.branch sees it; the
/// cashier still counts blind.
class CashNowCard extends ConsumerStatefulWidget {
  const CashNowCard({super.key, this.branchId});

  final String? branchId;

  @override
  ConsumerState<CashNowCard> createState() => _CashNowCardState();
}

class _CashNowCardState extends ConsumerState<CashNowCard> {
  late final Future<List<ShiftDetail>> _data = _fetch();

  Future<List<ShiftDetail>> _fetch() async {
    final api = ref.read(restClientProvider).shifts;
    final page = await api.listShifts(
      status: ShiftStatus.open,
      branchId: widget.branchId,
      limit: 10,
    );
    return Future.wait([
      for (final s in page.items) api.getShift(shiftId: s.id),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<List<ShiftDetail>>(
      future: _data,
      builder: (context, snap) {
        // A failure shows nothing here: ¿Cómo vamos? below says why.
        if (!snap.hasData) return const SizedBox.shrink();
        final shifts = snap.data!;
        Widget figure(String label, String value, {Color? color}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: BoColors.muted),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color ?? BoColors.ink,
              ),
            ),
          ],
        );
        return Container(
          key: const Key('cash-now'),
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: BoColors.surface,
            border: Border.all(color: BoColors.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.trCashNow,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              if (shifts.isEmpty)
                Text(
                  l10n.trNoOpenShift,
                  style: const TextStyle(color: BoColors.muted),
                ),
              for (final s in shifts)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    spacing: 28,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      SizedBox(
                        width: 220,
                        child: Text(
                          l10n.trShiftSince(
                            s.deviceName,
                            s.openedByName,
                            _hm(s.openedAt),
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      figure(l10n.trShiftSales, formatCents(s.salesCents)),
                      figure(l10n.trFloat, formatCents(s.cash.floatCents)),
                      figure(
                        l10n.trExpected,
                        formatCents(s.cash.expectedCents),
                        color: BoColors.accentInk,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// **Turnos** on the tablet: the shifts of the period, how each close came
/// out, and the ones whose difference is still to review. A shift opens the
/// same corte and review as the back office (notes, reasons, charge to the
/// cashier), so a review here is the one the website shows.
class TillShiftsTab extends ConsumerStatefulWidget {
  const TillShiftsTab({super.key, this.branchId, required this.range});

  final String? branchId;
  final DateTimeRange range;

  @override
  ConsumerState<TillShiftsTab> createState() => _TillShiftsTabState();
}

class _TillShiftsTabState extends ConsumerState<TillShiftsTab> {
  late Future<List<ShiftSummary>> _data = _fetch();
  bool _onlyReview = false;

  Future<List<ShiftSummary>> _fetch() async {
    final page = await ref
        .read(restClientProvider)
        .shifts
        .listShifts(
          limit: 200,
          branchId: widget.branchId,
          from: widget.range.start.toUtc(),
          to: widget.range.end.add(const Duration(days: 1)).toUtc(),
        );
    return page.items;
  }

  void _refresh() => setState(() => _data = _fetch());

  Future<void> _openCorte(ShiftSummary s) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => ShiftDetailDialog(shiftId: s.id, branch: s.branchName),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _openReview(ShiftSummary s) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => ShiftReviewDialog(shift: s),
    );
    if (done == true && mounted) _refresh();
  }

  Widget _chip(AppLocalizations l10n, ShiftSummary s) {
    final (label, tone) = s.status == ShiftStatus.open
        ? (l10n.tuStatusOpen, BoTone.info)
        : s.needsReview
        ? (l10n.tuStatusReview, BoTone.danger)
        : s.reviewedAt != null
        ? (l10n.tuStatusReviewed, BoTone.warning)
        : (l10n.tuStatusClosed, BoTone.success);
    return AdminStatusChip(label: label, tone: tone);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final m = MaterialLocalizations.of(context);
    return FutureBuilder<List<ShiftSummary>>(
      future: _data,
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
        final all = snap.data!;
        final pending = all.where((s) => s.needsReview).length;
        final shown = [
          for (final s in all)
            if (!_onlyReview || s.needsReview) s,
        ];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (pending > 0)
              Container(
                key: const Key('tr-shifts-pending'),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: BoColors.dangerBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: BoColors.danger,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.trShiftsToReview(pending),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: BoColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  key: const Key('tr-shifts-all'),
                  label: Text(l10n.tuAll),
                  selected: !_onlyReview,
                  onSelected: (_) => setState(() => _onlyReview = false),
                ),
                ChoiceChip(
                  key: const Key('tr-shifts-review'),
                  label: Text(l10n.tuToReview),
                  selected: _onlyReview,
                  onSelected: (_) => setState(() => _onlyReview = true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.rpNoShifts,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: BoColors.muted),
                ),
              ),
            for (final s in shown)
              Card(
                key: Key('tr-shift-${s.id}'),
                margin: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openCorte(s),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.trShiftWho(s.openedByName, s.deviceName),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                l10n.trShiftWhen(
                                  m.formatShortMonthDay(s.openedAt.toLocal()),
                                  _hm(s.openedAt),
                                  s.closedAt == null
                                      ? l10n.tuNow
                                      : _hm(s.closedAt!),
                                ),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: BoColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            formatCents(s.salesCents),
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _chip(l10n, s),
                              const SizedBox(height: 2),
                              Text(
                                shiftOutcome(l10n, s.status, s.varianceCents),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: s.needsReview
                                      ? BoColors.danger
                                      : BoColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (s.needsReview)
                          FilledButton(
                            key: Key('tr-review-${s.id}'),
                            onPressed: () => _openReview(s),
                            child: Text(l10n.tuReview),
                          )
                        else
                          TextButton(
                            onPressed: () => _openCorte(s),
                            child: Text(l10n.tuOpenCorte),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
