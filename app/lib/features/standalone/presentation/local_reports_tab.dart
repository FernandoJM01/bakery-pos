import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../sale/domain/ticket.dart';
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
    final r = await ref.read(localReportsRepositoryProvider).report(from, to);
    if (mounted && load == _load) setState(() => _report = r);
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
          ],
        ),
        const SizedBox(height: 14),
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
                    title: l10n.rpShifts,
                    child: r.shifts.isEmpty
                        ? Text(
                            l10n.rpNoShifts,
                            style: const TextStyle(color: AppColors.textMuted),
                          )
                        : Column(
                            children: [
                              for (final s in r.shifts) _ShiftRow(shift: s),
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
  const _ShiftRow({required this.shift});
  final ReportShift shift;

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
            ],
          ),
        ],
      ),
    );
  }
}
