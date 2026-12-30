import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/generated/models/shift_review_reason.dart';
import '../../../core/api/generated/models/shift_status.dart';
import '../../../core/api/generated/models/shift_summary.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../cash/data/shift_repository.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/business_info.dart';
import '../../reports/presentation/till_reports_screen.dart';
import '../../sale/domain/ticket.dart';
import '../../shifts_admin/presentation/shifts_admin_screen.dart';
import '../../stock/presentation/inventory_panel.dart' show wasteReasonLabel;
import '../data/local_reports_repository.dart';
import 'admin_widgets.dart';

enum _Range { today, yesterday, week, month, date }

String _two(int n) => n.toString().padLeft(2, '0');

/// Reportes from the tablet's own sales (Light, M27).
class LocalReportsTab extends ConsumerStatefulWidget {
  const LocalReportsTab({super.key});

  @override
  ConsumerState<LocalReportsTab> createState() => _LocalReportsTabState();
}

class _LocalReportsTabState extends ConsumerState<LocalReportsTab> {
  _Range _range = _Range.today;
  DateTime? _date;
  LocalReport? _report;
  int _load = 0;
  bool _printing = false;

  /// The open shift's drawer now (Caja ahora), today only.
  Future<CashNow?>? _cash;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  (DateTime, DateTime) _window() {
    final now = ref.read(saleClockProvider)().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    return switch (_range) {
      _Range.today => (today, tomorrow),
      _Range.yesterday => (today.subtract(const Duration(days: 1)), today),
      _Range.week => (today.subtract(const Duration(days: 6)), tomorrow),
      _Range.month => (DateTime(now.year, now.month), tomorrow),
      _Range.date => (_date!, _date!.add(const Duration(days: 1))),
    };
  }

  Future<void> _reload() async {
    final load = ++_load;
    final (from, to) = _window();
    final cash = _range == _Range.today
        ? ref.read(shiftRepositoryProvider).cashNow()
        : null;
    final r = await ref.read(localReportsRepositoryProvider).report(from, to);
    if (mounted && load == _load) {
      setState(() {
        _report = r;
        _cash = cash;
      });
    }
  }

  String _period(LocalReport r) {
    final m = MaterialLocalizations.of(context);
    final last = r.to.subtract(const Duration(days: 1));
    if (last == r.from) return m.formatMediumDate(r.from);
    return '${m.formatShortMonthDay(r.from)} – ${m.formatShortMonthDay(last)}';
  }

  /// Imprimir resumen: the period on the ticket printer.
  Future<void> _print(LocalReport r) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _printing = true);
    var ok = false;
    try {
      ok = await ref
          .read(printerServiceProvider)
          .print(
            daySummaryDocument(
              l10n,
              localSummaryFigures(l10n, r),
              period: _period(r),
              business: ref.read(businessInfoProvider),
              printedBy: ref.read(tillSessionProvider)?.staff.displayName ?? '',
              now: ref.read(saleClockProvider)(),
            ),
          );
    } on Object {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _printing = false);
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? l10n.trPrinted : l10n.hiPrintFailed)),
    );
  }

  /// Revisar diferencia: the same review as the back office, kept on the
  /// tablet.
  Future<void> _review(ReportShift s) async {
    final reviewer = ref.read(tillSessionProvider)?.staff.displayName ?? '';
    final tolerance = await ref
        .read(shiftRepositoryProvider)
        .varianceFlagCents();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => Theme(
        data: AppTheme.backoffice(),
        child: ShiftReviewDialog(
          shift: ShiftSummary(
            id: s.id,
            branchId: '',
            deviceId: '',
            status: ShiftStatus.closed,
            openedAt: s.openedAt,
            openedByStaffId: '',
            openedByName: s.openedBy,
            floatCents: 0,
            flagged: s.flagged,
            branchName: s.zNumber == null
                ? l10n.rpShiftNoZ
                : l10n.rpShiftZ(s.zNumber!),
            deviceName: '',
            saleCount: 0,
            salesCents: 0,
            toleranceCents: tolerance,
            needsReview: s.needsReview,
            chargedToStaff: false,
            zLabel: s.zNumber == null ? null : l10n.rpShiftZ(s.zNumber!),
            closedAt: s.closedAt,
            closedByName: s.closedBy,
            expectedCents: s.expectedCents,
            countedCents: s.countedCents,
            varianceCents: s.varianceCents,
          ),
          onSubmit: (ShiftReviewReason reason, note, charge) => ref
              .read(shiftRepositoryProvider)
              .review(
                s.id,
                reason: reason.json ?? reason.name,
                note: note,
                chargeToStaff: charge,
                reviewerName: reviewer,
                now: ref.read(saleClockProvider)(),
              ),
        ),
      ),
    );
    if (done == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = _report;
    final maxProduct = r == null || r.byProduct.isEmpty
        ? 1
        : r.products.first.cents;
    final maxCashier = r == null || r.byCashier.isEmpty
        ? 1
        : r.cashiers.first.cents;
    final maxHour = r == null ? 1 : r.byHour.reduce((a, b) => a > b ? a : b);
    final firstHour = r == null ? 0 : r.byHour.indexWhere((c) => c != 0);
    final lastHour = r == null ? 0 : r.byHour.lastIndexWhere((c) => c != 0);

    return ListView(
      key: const Key('admin-reports'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<_Range>(
              key: const Key('report-range'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: _Range.today, label: Text(l10n.hiToday)),
                ButtonSegment(
                  value: _Range.yesterday,
                  label: Text(l10n.hiYesterday),
                ),
                ButtonSegment(value: _Range.week, label: Text(l10n.hiWeek)),
                ButtonSegment(value: _Range.month, label: Text(l10n.rpMonth)),
                ButtonSegment(
                  value: _Range.date,
                  label: Text(
                    _date == null
                        ? l10n.pdOtherDate
                        : [_date!.day, _two(_date!.month)].join('/'),
                  ),
                ),
              ],
              selected: {_range},
              onSelectionChanged: (s) async {
                var picked = s.first;
                if (picked == _Range.date) {
                  final now = ref.read(saleClockProvider)();
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date ?? now,
                    firstDate: DateTime(now.year - 2),
                    lastDate: now,
                  );
                  if (d == null) return;
                  _date = d;
                }
                setState(() => _range = picked);
                _reload();
              },
            ),
            IconButton(
              key: const Key('report-refresh'),
              tooltip: l10n.hiRefresh,
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
            ),
            OutlinedButton.icon(
              key: const Key('report-print'),
              onPressed: r == null || _printing ? null : () => _print(r),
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
        const SizedBox(height: 14),
        if (_cash != null) ...[
          _CashNowPanel(data: _cash!),
          const SizedBox(height: 12),
        ],
        if (r == null)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          LayoutBuilder(
            builder: (context, c) {
              final stats = [
                AdminStat(
                  label: l10n.rpSold,
                  value: formatCents(r.netCents),
                  valueKey: const Key('report-net'),
                  sub: r.discountCents > 0
                      ? l10n.rpDiscounts(formatCents(r.discountCents))
                      : null,
                ),
                AdminStat(
                  label: l10n.hiTickets,
                  value: r.tickets.toString(),
                  valueKey: const Key('report-tickets'),
                ),
                AdminStat(
                  label: l10n.hiAverage,
                  value: formatCents(r.averageCents),
                ),
                AdminStat(
                  label: l10n.hiReturned,
                  value: formatCents(r.refundedCents),
                  color: r.refundedCents > 0 ? AppColors.alertRed : null,
                ),
                AdminStat(
                  label: l10n.rpVoided,
                  value: r.voided.toString(),
                  sub: r.voided > 0 ? formatCents(r.voidedCents) : null,
                  color: r.voided > 0 ? AppColors.warningOrange : null,
                ),
              ];
              final perRow = c.maxWidth > 900 ? 5 : 3;
              final w = (c.maxWidth - 10 * (perRow - 1)) / perRow;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [for (final s in stats) SizedBox(width: w, child: s)],
              );
            },
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final products = AdminPanel(
                title: l10n.rpByProduct,
                child: r.byProduct.isEmpty
                    ? Text(
                        l10n.rpNoSales,
                        key: const Key('report-empty'),
                        style: const TextStyle(color: AppColors.textMuted),
                      )
                    : Column(
                        children: [
                          for (final p in r.products)
                            AdminBarRow(
                              key: Key('report-product-${p.label}'),
                              label: p.label,
                              sub: l10n.rpPieces(p.quantity),
                              value: formatCents(p.cents),
                              share: maxProduct == 0 ? 0 : p.cents / maxProduct,
                            ),
                        ],
                      ),
              );
              final side = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminPanel(
                    title: l10n.rpByCashier,
                    child: r.byCashier.isEmpty
                        ? Text(
                            l10n.rpNoSales,
                            style: const TextStyle(color: AppColors.textMuted),
                          )
                        : Column(
                            children: [
                              for (final p in r.cashiers)
                                AdminBarRow(
                                  label: p.label,
                                  sub: l10n.hiItems(p.tickets),
                                  value: formatCents(p.cents),
                                  share: maxCashier == 0
                                      ? 0
                                      : p.cents / maxCashier,
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),
                  if (firstHour >= 0)
                    AdminPanel(
                      title: l10n.rpByHour,
                      child: Column(
                        children: [
                          for (var h = firstHour; h <= lastHour; h++)
                            AdminBarRow(
                              label: l10n.rpHour(_two(h)),
                              value: formatCents(r.byHour[h]),
                              share: maxHour == 0 ? 0 : r.byHour[h] / maxHour,
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  AdminPanel(
                    key: const Key('report-waste'),
                    title: l10n.rpWaste,
                    child: r.wasteByReason.isEmpty
                        ? Text(
                            l10n.rpWasteNone,
                            style: const TextStyle(color: AppColors.textMuted),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final w in r.wasteReasons)
                                AdminBarRow(
                                  key: Key('report-waste-${w.label}'),
                                  label: wasteReasonLabel(l10n, w.label),
                                  sub: l10n.rpWastePieces(w.quantity),
                                  value: formatCents(w.cents),
                                  share: 0,
                                ),
                              if (r.wasteByRecipient.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  l10n.rpWasteEmployees,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                for (final w in r.wasteRecipients)
                                  AdminBarRow(
                                    key: Key('report-waste-person-${w.label}'),
                                    label: w.label,
                                    sub: l10n.rpWasteTimes(
                                      w.tickets,
                                      w.quantity,
                                    ),
                                    value: formatCents(w.cents),
                                    share: 0,
                                  ),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),
                  AdminPanel(
                    title: l10n.rpShifts,
                    child: r.shifts.isEmpty
                        ? Text(
                            l10n.rpNoShifts,
                            style: const TextStyle(color: AppColors.textMuted),
                          )
                        : Column(
                            children: [
                              for (final s in r.shifts)
                                _ShiftRow(shift: s, onReview: () => _review(s)),
                            ],
                          ),
                  ),
                ],
              );
              if (c.maxWidth < 900) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [products, const SizedBox(height: 12), side],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: products),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: side),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _ShiftRow extends StatelessWidget {
  const _ShiftRow({required this.shift, required this.onReview});
  final ReportShift shift;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final s = shift;
    final closed = s.closedAt?.toLocal();
    final variance = s.varianceCents ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.zNumber == null
                      ? l10n.rpShiftNoZ
                      : l10n.rpShiftZ(s.zNumber!),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  closed == null
                      ? s.openedBy
                      : [
                          '${closed.day}/${_two(closed.month)} '
                              '${_two(closed.hour)}:${_two(closed.minute)}',
                          s.closedBy ?? s.openedBy,
                        ].join(' · '),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatCents(s.countedCents ?? 0),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                variance == 0
                    ? l10n.rpExact
                    : l10n.rpVariance(
                        (variance > 0 ? '+' : '-') +
                            formatCents(variance.abs()),
                      ),
                style: TextStyle(
                  fontSize: 12.5,
                  color: variance == 0
                      ? AppColors.successGreen
                      : AppColors.alertRed,
                ),
              ),
              if (s.needsReview)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: FilledButton(
                    key: Key('report-review-${s.id}'),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: onReview,
                    child: Text(l10n.tuReview),
                  ),
                ),
              if (s.reviewedAt != null)
                Text(
                  l10n.lrReviewedBy(s.reviewedByName ?? ''),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The figures to print from a Light tablet's own records.
SummaryFigures localSummaryFigures(AppLocalizations l10n, LocalReport r) =>
    SummaryFigures(
      netCents: r.netCents,
      tickets: r.tickets,
      pieces: r.products.fold<int>(0, (a, p) => a + p.quantity),
      refundCents: r.refundedCents,
      discountCents: r.discountCents,
      shifts: [
        for (final s in r.shifts.reversed)
          (
            '${s.zNumber == null ? l10n.rpShiftNoZ : l10n.rpShiftZ(s.zNumber!)}'
                ' ${s.closedBy ?? s.openedBy}',
            shiftOutcome(l10n, ShiftStatus.closed, s.varianceCents),
          ),
      ],
      top: [for (final p in r.products) (p.quantity, p.label, p.cents)],
    );

/// **Caja ahora** on a Light tablet: the open shift, what it sold, the
/// float and what should be in the drawer. The cashier still counts blind.
class _CashNowPanel extends StatelessWidget {
  const _CashNowPanel({required this.data});
  final Future<CashNow?> data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<CashNow?>(
      future: data,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final c = snap.data;
        Widget figure(String label, String value, {Color? color}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color ?? AppColors.textPrimary,
              ),
            ),
          ],
        );
        final o = c?.shift.openedAt.toLocal();
        return AdminPanel(
          key: const Key('report-cash-now'),
          title: l10n.trCashNow,
          child: c == null
              ? Text(
                  l10n.lrNoOpenShift,
                  style: const TextStyle(color: AppColors.textMuted),
                )
              : Wrap(
                  spacing: 28,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    SizedBox(
                      width: 220,
                      child: Text(
                        l10n.lrShiftSince(
                          c.shift.openedByName,
                          '${_two(o!.hour)}:${_two(o.minute)}',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    figure(l10n.trShiftSales, formatCents(c.salesCents)),
                    figure(l10n.trFloat, formatCents(c.shift.floatCents)),
                    figure(
                      l10n.trExpected,
                      formatCents(c.expectedCents),
                      color: AppColors.primaryAmberHover,
                    ),
                  ],
                ),
        );
      },
    );
  }
}
