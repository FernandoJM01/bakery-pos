import 'dart:math' as math;

import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/reports/data/insights.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'production_tab.dart';

/// The weekday of a YYYY-MM-DD day, 1 for Monday.
int weekdayOf(String day) => DateTime.parse(day).weekday;

String weekdayName(AppLocalizations l10n, String day) =>
    l10n.rpWeekdays.split(',')[weekdayOf(day) - 1];

/// `15 dic`.
String shortDate(AppLocalizations l10n, String day) {
  final d = DateTime.parse(day);
  return l10n.rpShortDate(d.day, l10n.rpMonthsShort.split(',')[d.month - 1]);
}

/// A tinted label such as `▲ 12% vs mar pasado`.
class Chip2 extends StatelessWidget {
  const Chip2(this.text, this.tone, {super.key});

  final String text;

  /// good, bad or flat.
  final String tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      'good' => (BoColors.successBg, BoColors.success),
      'bad' => (BoColors.dangerBg, BoColors.danger),
      _ => (BoColors.neutralBg, BoColors.neutral),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// ▲ / ▼ and the percent change; [lowerIsBetter] for waste.
(String, String) _change(
  AppLocalizations l10n,
  num now,
  num before, {
  bool lowerIsBetter = false,
}) {
  if (before == 0) return (l10n.rpNoCompare, 'flat');
  final pct = ((now - before) * 100 / before).round();
  if (pct == 0) return (l10n.rpSame, 'flat');
  final up = pct > 0;
  final good = lowerIsBetter ? !up : up;
  return ('${up ? '▲' : '▼'} ${pct.abs()}%', good ? 'good' : 'bad');
}

/// Waste in points (4.8%) against another, lower is better.
(String, String) _points(AppLocalizations l10n, int? now, int? before) {
  if (now == null || before == null) return (l10n.rpNoCompare, 'flat');
  final d = (now - before) / 10;
  if (d.abs() < 0.1) return (l10n.rpSame, 'flat');
  return (
    l10n.rpPoints('${d > 0 ? '▲' : '▼'} ${d.abs().toStringAsFixed(1)}'),
    d > 0 ? 'bad' : 'good',
  );
}

String permille(int? p) => p == null ? '—' : '${(p / 10).toStringAsFixed(1)}%';

class Card2 extends StatelessWidget {
  const Card2({super.key, required this.child, this.padding = 16});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: BoColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: BoColors.border),
    ),
    child: child,
  );
}

class CardTitle extends StatelessWidget {
  const CardTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

const _muted = TextStyle(fontSize: 12.5, color: BoColors.muted);

/// ¿Cómo vamos? (M28): today against last week's same day and a normal
/// day, what to look at, and when the bakery sells.
class PulseTab extends ConsumerStatefulWidget {
  const PulseTab({super.key, this.branchId, required this.date, this.source});

  final String? branchId;
  final String date;

  /// Where the numbers come from; the server when null.
  final InsightsSource? source;

  @override
  ConsumerState<PulseTab> createState() => _PulseTabState();
}

class _PulseTabState extends ConsumerState<PulseTab> {
  late final InsightsSource _source =
      widget.source ?? ref.read(insightsSourceProvider);

  late final Future<Pulse> _data = fetchPulse(
    _source,
    date: widget.date,
    branchId: widget.branchId,
  );

  void _product(String variantId) => showProductionItem(
    context,
    ref,
    variantId,
    date: widget.date,
    branchId: widget.branchId,
    source: widget.source,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<Pulse>(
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
        final p = snap.data;
        if (p == null) return const Center(child: CircularProgressIndicator());
        final wd = weekdayName(l10n, p.date);
        final wdShort = l10n.rpWeekdaysShort.split(',')[weekdayOf(p.date) - 1];
        final lastWeek = l10n.rpVsLast(wdShort);
        final normal = l10n.rpVsNormal;
        String vs(String label, (String, String) c) =>
            c.$1.startsWith('▲') || c.$1.startsWith('▼')
            ? '${c.$1} $label'
            : c.$1;
        final t = p.today;
        final firstWeek = p.historyDays == 0;
        final ongoing = p.until != null;
        // Against last week's same day: says what that day had when today
        // has nothing yet, or that it had no sales.
        (String, String) vsLast(num now, num before, String shown) =>
            before == 0
            ? (l10n.rpLastWeekEmpty(wdShort), 'flat')
            : now == 0 && ongoing
            ? (l10n.rpLastWeekWas(wdShort, shown), 'flat')
            : _change(l10n, now, before);
        (String, String) vsNormal(num now, num before, String shown) =>
            before == 0
            ? (l10n.rpNoCompare, 'flat')
            : now == 0 && ongoing
            ? (l10n.rpNormalWas(shown), 'flat')
            : _change(l10n, now, before);
        final phone = isAdminPhone(context);
        Widget kpi(
          String key,
          String label,
          String value,
          (String, String) a,
          (String, String) b,
          List<num> series,
          String note,
        ) => _Fill(
          fill: !phone,
          child: Card2(
            key: Key(key),
            padding: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: BoColors.muted,
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          key: Key('$key-value'),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ),
                    Tooltip(
                      message: l10n.rpMiniBars,
                      child: SizedBox(
                        width: phone ? 48 : 96,
                        height: 32,
                        child: CustomPaint(painter: _MiniBars(series)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: firstWeek
                      ? [Chip2(l10n.rpFirstWeek, 'flat')]
                      : [
                          Chip2(vs(lastWeek, a), a.$2),
                          Chip2(vs(normal, b), b.$2),
                        ],
                ),
                const SizedBox(height: 6),
                Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _muted,
                ),
              ],
            ),
          ),
        );
        return ListView(
          key: const Key('pulse'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text(
              p.until == null
                  ? l10n.rpPulseDay(wd, shortDate(l10n, p.date))
                  : l10n.rpPulseUntil(wd, shortDate(l10n, p.date), p.until!),
              style: _muted.copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            _KpiRow(
              phone: phone,
              children: [
                kpi(
                  'pulse-net',
                  l10n.reportsNetSales,
                  formatCents(t.netCents),
                  vsLast(
                    t.netCents,
                    p.lastWeek.netCents,
                    formatCents(p.lastWeek.netCents),
                  ),
                  vsNormal(
                    t.netCents,
                    p.normalNetCents,
                    formatCents(p.normalNetCents),
                  ),
                  [for (final d in p.series) d.netCents],
                  p.until != null && p.projectedCents != null
                      ? l10n.rpProjected(formatCents(p.projectedCents!))
                      : '',
                ),
                const SizedBox(width: 12),
                kpi(
                  'pulse-tickets',
                  l10n.reportsTickets,
                  t.tickets.toString(),
                  vsLast(
                    t.tickets,
                    p.lastWeek.tickets,
                    '${p.lastWeek.tickets}',
                  ),
                  vsNormal(t.tickets, p.normalTickets, '${p.normalTickets}'),
                  [for (final d in p.series) d.tickets],
                  _peak(l10n, p),
                ),
                const SizedBox(width: 12),
                kpi(
                  'pulse-average',
                  l10n.reportsAverageTicket,
                  formatCents(t.averageCents),
                  vsLast(
                    t.averageCents,
                    p.lastWeek.averageCents,
                    formatCents(p.lastWeek.averageCents),
                  ),
                  vsNormal(
                    t.averageCents,
                    p.normalAverageCents,
                    formatCents(p.normalAverageCents),
                  ),
                  [for (final d in p.series) d.averageCents],
                  '',
                ),
                const SizedBox(width: 12),
                kpi(
                  'pulse-waste',
                  l10n.reportsWaste,
                  permille(t.wastePermille),
                  _points(l10n, t.wastePermille, p.lastWeek.wastePermille),
                  _points(l10n, t.wastePermille, p.normalWastePermille),
                  [for (final d in p.series) d.wastePermille ?? 0],
                  l10n.rpWasteNote(t.wasteUnits, formatCents(t.wasteCostCents)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, c) {
                final alerts = _Alerts(
                  alerts: p.alerts,
                  onProduct: _product,
                  backoffice: _source.backoffice,
                );
                final right = Column(
                  children: [
                    _running(l10n, p, wd),
                    const SizedBox(height: 14),
                    if (c.maxWidth < adminPhoneBreakpoint) ...[
                      _Heat(cells: p.heat),
                      const SizedBox(height: 14),
                      _Movers(up: p.up, down: p.down, onProduct: _product),
                    ] else
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 5, child: _Heat(cells: p.heat)),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 4,
                              child: _Movers(
                                up: p.up,
                                down: p.down,
                                onProduct: _product,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
                if (c.maxWidth < 1000) {
                  return Column(
                    children: [alerts, const SizedBox(height: 14), right],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: alerts),
                    const SizedBox(width: 14),
                    Expanded(flex: 6, child: right),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }

  /// Venta acumulada: today against a normal day, with the usual range,
  /// the estimated close, and a plain message when there is nothing yet.
  Widget _running(AppLocalizations l10n, Pulse p, String wd) {
    final t = p.today;
    final ongoing = p.until != null;
    final hasBand = p.normalLowHours.length == 24;
    final noSales = t.netCents == 0;
    final cutoff = ongoing
        ? int.parse(p.until!.substring(0, 2)) * 60 +
              int.parse(p.until!.substring(3, 5))
        : null;
    final title = Text(
      l10n.rpRunningTitle,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );

    // Nothing sold today and nothing to compare with: say why.
    if (noSales && p.historyDays == 0) {
      return Card2(
        key: const Key('pulse-running-empty'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title,
            const SizedBox(height: 28),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    const Icon(
                      Icons.show_chart_rounded,
                      size: 36,
                      color: BoColors.disabled,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.rpEmptyTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.rpEmptyBody(wd),
                      textAlign: TextAlign.center,
                      style: _muted.copyWith(fontSize: 14, height: 1.4),
                    ),
                    if (ongoing && _source.backoffice) ...[
                      const SizedBox(height: 10),
                      Text(
                        l10n.rpSyncHint,
                        textAlign: TextAlign.center,
                        style: _muted.copyWith(fontSize: 13, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      );
    }

    // The one-line answer: ahead of, behind or like a normal day.
    String? headline;
    var tone = BoColors.ink;
    if (!noSales && p.historyDays > 0 && p.normalNetCents > 0) {
      final pct = ((t.netCents - p.normalNetCents) * 100 / p.normalNetCents)
          .round();
      if (pct.abs() < 1) {
        headline = ongoing ? l10n.rpLikeNormal(wd) : l10n.rpClosedLike(wd);
      } else if (pct > 0) {
        headline = ongoing
            ? l10n.rpAheadOfNormal(pct, wd)
            : l10n.rpClosedAhead(pct, wd);
        tone = BoColors.success;
      } else {
        headline = ongoing
            ? l10n.rpBehindOfNormal(-pct, wd)
            : l10n.rpClosedBehind(-pct, wd);
        tone = BoColors.danger;
      }
    }
    final String? note;
    if (noSales) {
      note = ongoing
          ? l10n.rpNoSalesYet(wd, formatCents(p.normalNetCents))
          : l10n.rpNoSalesDay;
    } else if (p.historyDays == 0) {
      final next = DateTime.parse(p.date).add(const Duration(days: 7));
      final d = next.toIso8601String().substring(0, 10);
      note = l10n.rpFirstWeekNote(wd, shortDate(l10n, d));
    } else {
      note = null;
    }
    final projected = ongoing && !noSales && p.historyDays > 0
        ? p.projectedCents
        : null;
    final normalEnd = p.normalHours.length == 24 ? p.normalHours[20] : 0;

    return Card2(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 16,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  title,
                  if (headline != null)
                    Text(
                      headline,
                      key: const Key('pulse-headline'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: tone,
                      ),
                    ),
                  if (note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        note,
                        key: const Key('pulse-running-note'),
                        style: _muted.copyWith(fontSize: 13.5),
                      ),
                    ),
                ],
              ),
              _Legend(
                items: [
                  (l10n.rpToday, BoColors.accent, false),
                  if (p.historyDays > 0)
                    (l10n.rpNormalDay(wd), BoColors.disabled, true),
                  if (hasBand) (l10n.rpNormalRange, BoColors.border, false),
                  if (projected != null)
                    (l10n.rpEstimatedClose, BoColors.accent, true),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 230,
            child: RunningChart(
              build: (hour) => HourLines(
                today: p.hours,
                normal: p.historyDays > 0 ? p.normalHours : List.filled(24, 0),
                money: true,
                low: p.normalLowHours,
                high: p.normalHighHours,
                nowMinute: cutoff,
                nowLabel: cutoff == null ? null : l10n.rpNowAt(p.until!),
                projected: projected,
                endLabels: [
                  if (projected != null)
                    (
                      l10n.rpEstimatedCloseLabel,
                      formatCents(projected),
                      projected,
                      BoColors.accentInk,
                    ),
                  if (p.historyDays > 0 && normalEnd > 0)
                    (
                      l10n.rpNormalDay(wd),
                      formatCents(normalEnd),
                      normalEnd,
                      BoColors.muted,
                    ),
                ],
                tip: hour == null ? null : _tip(l10n, p, hour, cutoff),
              ),
            ),
          ),
          if (noSales && ongoing && _source.backoffice)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(l10n.rpSyncHint, style: _muted),
            ),
        ],
      ),
    );
  }

  HourTip _tip(AppLocalizations l10n, Pulse p, int hour, int? cutoff) {
    final today = cutoff != null && hour * 60 > cutoff
        ? null
        : HourLines.at(p.hours, hour);
    final normal = p.historyDays > 0 ? HourLines.at(p.normalHours, hour) : null;
    final change = today != null && normal != null && normal > 0
        ? _change(l10n, today, normal).$1
        : null;
    return HourTip(
      hour: hour,
      lines: [
        l10n.rpTipAt(hour),
        if (today != null) l10n.rpTipToday(formatCents(today)),
        if (normal != null)
          l10n.rpTipNormal(formatCents(normal)) +
              (change != null && change.startsWith(RegExp('[▲▼]'))
                  ? ' · $change'
                  : ''),
      ],
    );
  }

  String _peak(AppLocalizations l10n, Pulse p) {
    var best = -1;
    var bestV = 0;
    for (var h = 0; h < p.hours.length; h++) {
      final now = p.hours[h];
      if (now == null) break;
      final before = h == 0 ? 0 : (p.hours[h - 1] ?? 0);
      if (now - before > bestV) {
        bestV = now - before;
        best = h;
      }
    }
    return best < 0 ? '' : l10n.rpPeakHour(best, best + 1);
  }
}

/// Takes the row's share of the width, or only its own width when [fill]
/// is off (in the phone grid).
class _Fill extends StatelessWidget {
  const _Fill({required this.fill, required this.child});

  final bool fill;
  final Widget child;

  @override
  Widget build(BuildContext context) => fill ? Expanded(child: child) : child;
}

/// The four figures: in one row on a computer or tablet, two by two on a
/// phone.
class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.phone, required this.children});

  final bool phone;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (!phone) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      );
    }
    return AdminTileGrid(
      children: [
        for (final c in children)
          if (c is! SizedBox) c,
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.items});

  final List<(String, Color, bool)> items;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    children: [
      for (final (label, color, dashed) in items)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              // The usual range is a shaded area, not a line.
              height: color == BoColors.border ? 10 : (dashed ? 2 : 3),
              decoration: BoxDecoration(
                color: dashed ? color.withValues(alpha: 0.8) : color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 5),
            Text(label, style: _muted),
          ],
        ),
    ],
  );
}

class _Alerts extends StatelessWidget {
  const _Alerts({
    required this.alerts,
    required this.onProduct,
    required this.backoffice,
  });

  final List<PulseAlert> alerts;

  /// Cortes and Pedidos are back office screens; Light has neither here.
  final bool backoffice;
  final void Function(String variantId) onProduct;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      key: const Key('pulse-alerts'),
      decoration: BoxDecoration(
        color: BoColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BoColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: CardTitle(
              l10n.rpAlertsTitle,
              trailing: Text(l10n.rpAlertsCount(alerts.length), style: _muted),
            ),
          ),
          if (alerts.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
              child: Text(l10n.rpAlertsNone, style: _muted),
            ),
          for (final (i, a) in alerts.indexed) _alert(context, l10n, a, i),
        ],
      ),
    );
  }

  Widget _alert(
    BuildContext context,
    AppLocalizations l10n,
    PulseAlert a,
    int i,
  ) {
    final (bg, fg, icon) = switch (a.severity) {
      'danger' => (BoColors.dangerBg, BoColors.danger, Icons.priority_high),
      'warning' => (BoColors.warningBg, BoColors.warning, Icons.priority_high),
      'success' => (BoColors.successBg, BoColors.success, Icons.check),
      _ => (BoColors.neutralBg, BoColors.neutral, Icons.info_outline),
    };
    final (
      String title,
      String detail,
      String action,
      VoidCallback? go,
    ) = switch (a.type) {
      'SOLD_OUT' => (
        l10n.rpAlertSoldOut(a.s('name'), a.s('time')),
        l10n.rpAlertSoldOutDetail(a.i('pieces'), formatCents(a.i('cents'))),
        l10n.rpSeeProduct,
        () => onProduct(a.s('variantId')),
      ),
      'SHORT_CASHIER' => (
        l10n.rpAlertShort(a.s('name'), a.i('count')),
        l10n.rpAlertShortDetail(formatCents(a.i('cents'))),
        l10n.rpSeeShifts,
        backoffice ? () => context.go(AppRoutes.backofficeShifts) : null,
      ),
      'PRODUCT_DOWN' => (
        l10n.rpAlertDown(a.s('name'), -a.i('pct')),
        l10n.rpAlertQty(a.i('quantity'), a.i('normal')),
        l10n.rpSeeProduct,
        () => onProduct(a.s('variantId')),
      ),
      'PRODUCT_UP' => (
        l10n.rpAlertUp(a.s('name'), a.i('pct')),
        l10n.rpAlertQty(a.i('quantity'), a.i('normal')),
        l10n.rpSeeProduct,
        () => onProduct(a.s('variantId')),
      ),
      'WASTE_UP' => (
        l10n.rpAlertWaste(permille(a.i('permille'))),
        l10n.rpAlertWasteDetail(permille(a.i('normalPermille'))),
        '',
        null,
      ),
      'ORDERS_TOMORROW' => (
        l10n.rpAlertOrders(a.i('count'), a.i('pieces')),
        a.data['first'] == null ? '' : l10n.rpAlertOrdersFirst(a.s('first')),
        l10n.rpSeeOrders,
        backoffice ? () => context.go(AppRoutes.backofficeOrders) : null,
      ),
      _ => ('', '', '', null),
    };
    return Container(
      key: Key('pulse-alert-$i'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: BoColors.divider)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: 17, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detail.isNotEmpty) Text(detail, style: _muted),
              ],
            ),
          ),
          if (go != null)
            TextButton(
              onPressed: go,
              style: TextButton.styleFrom(foregroundColor: BoColors.accent),
              child: Text(action),
            ),
        ],
      ),
    );
  }
}

class _Heat extends StatelessWidget {
  const _Heat({required this.cells});

  final List<HeatCell> cells;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final days = l10n.rpWeekdaysShort.split(',');
    final byKey = {for (final c in cells) (c.dow, c.hour): c.netCents};
    final hours = [for (var h = 7; h <= 20; h++) h];
    final top = cells.fold(0, (a, c) => math.max(a, c.netCents));
    HeatCell? best;
    for (final c in cells) {
      if (best == null || c.netCents > best.netCents) best = c;
    }
    return Card2(
      key: const Key('pulse-heat'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle(
            l10n.rpHeatTitle,
            trailing: Text(l10n.rpLast4Weeks, style: _muted),
          ),
          for (var d = 1; d <= 7; d++)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: [
                  SizedBox(width: 34, child: Text(days[d - 1], style: _muted)),
                  for (final h in hours)
                    Expanded(
                      child: Container(
                        height: 20,
                        margin: const EdgeInsets.only(right: 3),
                        decoration: BoxDecoration(
                          color: BoColors.accent.withValues(
                            alpha: top == 0
                                ? 0.06
                                : 0.06 + 0.86 * (byKey[(d, h)] ?? 0) / top,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Row(
            children: [
              const SizedBox(width: 34),
              for (final h in hours)
                Expanded(
                  child: Text(
                    h.isOdd ? h.toString() : '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: BoColors.muted,
                    ),
                  ),
                ),
            ],
          ),
          if (top == 0) ...[
            const SizedBox(height: 8),
            Text(l10n.rpHeatEmpty, style: _muted),
          ],
          if (best != null && best.netCents > 0) ...[
            const SizedBox(height: 8),
            Text(
              l10n.rpHeatPeak(
                l10n.rpWeekdays.split(',')[best.dow - 1],
                best.hour,
                best.hour + 1,
              ),
              style: _muted,
            ),
          ],
        ],
      ),
    );
  }
}

class _Movers extends StatelessWidget {
  const _Movers({
    required this.up,
    required this.down,
    required this.onProduct,
  });

  final List<Mover> up;
  final List<Mover> down;
  final void Function(String variantId) onProduct;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final all = [...up, ...down];
    return Card2(
      key: const Key('pulse-movers'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle(l10n.rpMoversTitle),
          if (all.isEmpty) Text(l10n.rpMoversNone, style: _muted),
          for (final m in all)
            InkWell(
              onTap: () => onProduct(m.variantId),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: BoColors.divider)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        m.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        l10n.rpMoverQty(m.quantity, m.normal),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Chip2(
                      '${m.pct > 0 ? '▲' : '▼'} ${m.pct.abs()}%',
                      m.pct > 0 ? 'good' : 'bad',
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The same weekday of the last weeks and today as small bars, today in
/// the accent colour.
class _MiniBars extends CustomPainter {
  _MiniBars(this.values);

  final List<num> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final hi = values.fold<num>(0, math.max).toDouble();
    const gap = 4.0;
    final bw = (size.width - gap * (values.length - 1)) / values.length;
    for (var i = 0; i < values.length; i++) {
      final v = values[i].toDouble();
      final bh = hi == 0 ? 3.0 : math.max(3.0, v / hi * size.height);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(i * (bw + gap), size.height - bh, bw, bh),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        Paint()
          ..color = i == values.length - 1 ? BoColors.accent : BoColors.border,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniBars old) => old.values != values;
}

/// The running total with the usual range, the estimated close and a box
/// with the numbers of the hour that is touched or hovered.
class RunningChart extends StatefulWidget {
  const RunningChart({super.key, required this.build});

  /// The painter for the touched hour (null for none).
  final HourLines Function(int? hour) build;

  @override
  State<RunningChart> createState() => _RunningChartState();
}

class _RunningChartState extends State<RunningChart> {
  int? _hour;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      void at(Offset o) {
        final h = widget.build(null).hourAt(o.dx, c.maxWidth);
        if (h != _hour) setState(() => _hour = h);
      }

      return MouseRegion(
        onHover: (e) => at(e.localPosition),
        onExit: (_) => setState(() => _hour = null),
        child: GestureDetector(
          onTapDown: (e) => at(e.localPosition),
          onHorizontalDragUpdate: (e) => at(e.localPosition),
          child: CustomPaint(
            key: const Key('pulse-running'),
            size: Size(c.maxWidth, c.maxHeight),
            painter: widget.build(_hour),
          ),
        ),
      );
    },
  );
}

/// What the running chart says about one hour when it is touched.
class HourTip {
  const HourTip({required this.hour, required this.lines});

  /// The hour mark (11 for 11:00) the tip points at.
  final int hour;
  final List<String> lines;
}

/// Running totals by hour: today solid, a normal day dashed, with a
/// labelled grid. [money] labels in thousands of pesos; else in pieces.
///
/// Each value is the total at the END of its hour, so hour 7's total is
/// drawn at 8:00 and the line starts at zero at [from]; today's last,
/// unfinished hour is drawn at [nowMinute] when given.
class HourLines extends CustomPainter {
  HourLines({
    required this.today,
    required this.normal,
    this.money = false,
    this.made,
    this.soldOutHour,
    this.from = 7,
    this.to = 21,
    this.low = const [],
    this.high = const [],
    this.nowMinute,
    this.nowLabel,
    this.projected,
    this.endLabels = const [],
    this.tip,
  });

  final List<int?> today;
  final List<int> normal;
  final bool money;

  /// Pieces made, drawn as a dotted line.
  final int? made;

  /// The hour (fractional) when it ran out, marked on the line.
  final double? soldOutHour;
  final int from;
  final int to;

  /// The usual range by hour, shaded behind the lines; empty for none.
  final List<int> low;
  final List<int> high;

  /// The minute of the day today counts up to, while it is not over.
  final int? nowMinute;

  /// Written beside the "now" mark, such as `ahora 15:06`.
  final String? nowLabel;

  /// Where today ends if it keeps the normal pace: drawn dotted from now.
  final int? projected;

  /// Two-line labels at the right edge: (first line, second line, value,
  /// colour), placed at the value's height. Needs [rightPad] room.
  final List<(String, String, int, Color)> endLabels;

  /// The touched hour, with its crosshair and box.
  final HourTip? tip;

  static const _label = TextStyle(fontSize: 10.5, color: BoColors.muted);

  /// Room on the right for [endLabels].
  double get rightPad => endLabels.isEmpty ? 8 : 118;

  static const left = 44.0;

  void _text(
    Canvas c,
    String s,
    Offset at, {
    TextAlign align = TextAlign.left,
    TextStyle style = _label,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = switch (align) {
      TextAlign.right => at.dx - tp.width,
      TextAlign.center => at.dx - tp.width / 2,
      _ => at.dx,
    };
    tp.paint(c, Offset(dx, at.dy - tp.height / 2));
  }

  /// The hour mark closest to [dx] on a chart [width] wide, or null
  /// outside the plot.
  int? hourAt(double dx, double width) {
    final w = width - left - rightPad;
    if (w <= 0 || dx < left - 12 || dx > left + w + 12) return null;
    final hr = (from + (dx - left) / w * (to - from)).round();
    return hr.clamp(from + 1, to);
  }

  /// The total at the hour mark [hr] (the end of hour hr - 1).
  static int? at(List<int?> values, int hr) =>
      hr - 1 < 0 || hr - 1 >= values.length ? null : values[hr - 1];

  @override
  void paint(Canvas canvas, Size size) {
    const bottom = 20.0;
    const topPad = 12.0;
    final w = size.width - left - rightPad;
    final h = size.height - bottom - topPad;
    if (w <= 0 || h <= 0) return;
    var top = 0;
    for (var i = from; i < to && i < 24; i++) {
      top = math.max(top, math.max(today[i] ?? 0, normal[i]));
      if (i < high.length) top = math.max(top, high[i]);
    }
    if (made != null) top = math.max(top, made!);
    if (projected != null) top = math.max(top, projected!);
    if (top == 0) top = money ? 100000 : 10;
    // Round the scale up to a tidy step.
    final step = _step(top / 3);
    final max = (top / step).ceil() * step;
    double x(num hour) => left + (hour - from) / (to - from) * w;
    double y(num v) => topPad + h - v / max * h;
    final grid = Paint()..color = BoColors.divider;
    for (var v = 0; v <= max; v += step) {
      canvas.drawLine(Offset(left, y(v)), Offset(left + w, y(v)), grid);
      _text(
        canvas,
        money
            ? (v == 0
                  ? r'$0'
                  : '\$${(v / 100000).toStringAsFixed(v % 100000 == 0 ? 0 : 1)}k')
            : v.toString(),
        Offset(left - 6, y(v)),
        align: TextAlign.right,
      );
    }
    for (var hr = from; hr <= to; hr++) {
      if (hr.isOdd) {
        _text(
          canvas,
          money ? '$hr:00' : hr.toString(),
          Offset(x(hr), size.height - bottom / 2),
          align: TextAlign.center,
        );
      }
    }
    // The point for hour mark [hr], the total at the end of hour hr - 1.
    Offset pt(int hr, num v) => Offset(x(hr), y(v));

    if (low.length == 24 && high.length == 24) {
      final band = Path()..moveTo(x(from), y(0));
      for (var hr = from + 1; hr <= to; hr++) {
        band.lineTo(x(hr), y(high[hr - 1]));
      }
      for (var hr = to; hr > from; hr--) {
        band.lineTo(x(hr), y(low[hr - 1]));
      }
      band.close();
      canvas.drawPath(
        band,
        Paint()..color = BoColors.border.withValues(alpha: 0.75),
      );
    }
    if (made != null) {
      final p = Paint()
        ..color = BoColors.ink
        ..strokeWidth = 1;
      for (var dx = left; dx < left + w; dx += 6) {
        canvas.drawLine(Offset(dx, y(made!)), Offset(dx + 3, y(made!)), p);
      }
    }
    final dashed = Path()..moveTo(x(from), y(0));
    for (var hr = from + 1; hr <= to; hr++) {
      final o = pt(hr, normal[hr - 1]);
      dashed.lineTo(o.dx, o.dy);
    }
    _dash(canvas, dashed, BoColors.disabled, 2, 5, 9);

    // Today: whole hours, then the unfinished one at the minute it is now.
    final solid = Path()..moveTo(x(from), y(0));
    Offset? last;
    double? lastHour;
    var lastValue = 0;
    for (var hr = from + 1; hr <= to; hr++) {
      final v = today[hr - 1];
      if (v == null) break;
      final ongoing = nowMinute != null && (hr - 1) * 60 + 59 > nowMinute!;
      final at = ongoing ? math.max(nowMinute! / 60, from.toDouble()) : hr;
      final o = Offset(x(at), y(v));
      solid.lineTo(o.dx, o.dy);
      last = o;
      lastHour = at.toDouble();
      lastValue = v;
      if (ongoing) break;
    }

    if (nowMinute != null && nowMinute! / 60 > from && nowMinute! / 60 < to) {
      final nx = x(nowMinute! / 60);
      canvas.drawLine(
        Offset(nx, topPad),
        Offset(nx, topPad + h),
        Paint()..color = BoColors.border,
      );
      if (nowLabel != null) {
        _text(canvas, nowLabel!, Offset(nx + 5, topPad + 4));
      }
    }

    // Where today ends at the normal pace: the normal day's shape, scaled.
    if (projected != null && last != null && lastHour! < to) {
      final startHr = lastHour.floor();
      final base = normal[(startHr - 1).clamp(0, 23)];
      final span = normal[to - 1] - base;
      final p = Path()..moveTo(last.dx, last.dy);
      for (var hr = startHr + 1; hr <= to; hr++) {
        final t = span > 0
            ? (normal[hr - 1] - base) / span
            : (hr - lastHour) / (to - lastHour);
        p.lineTo(x(hr), y(lastValue + (projected! - lastValue) * t));
      }
      _dash(canvas, p, BoColors.accent.withValues(alpha: 0.6), 2, 2, 7);
    }

    canvas.drawPath(
      solid,
      Paint()
        ..color = BoColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    if (last != null && lastValue > 0) {
      canvas.drawCircle(last, 5, Paint()..color = BoColors.accent);
      canvas.drawCircle(
        last,
        5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    if (soldOutHour != null && made != null) {
      canvas.drawCircle(
        Offset(x(soldOutHour!), y(made!)),
        6,
        Paint()..color = BoColors.danger,
      );
    }

    // Right-edge labels, pushed apart so they never overlap.
    final ends = [...endLabels]..sort((a, b) => b.$3.compareTo(a.$3));
    var nextY = -1e9;
    for (final (a, b, v, color) in ends) {
      final ly = math.max(y(v) - 8, nextY);
      final style = TextStyle(fontSize: 12, color: color);
      _text(
        canvas,
        a,
        Offset(left + w + 10, ly),
        style: style.copyWith(fontWeight: FontWeight.w700),
      );
      _text(canvas, b, Offset(left + w + 10, ly + 15), style: style);
      nextY = ly + 36;
    }

    if (tip != null && tip!.hour > from && tip!.hour <= to) {
      _drawTip(canvas, size, x(tip!.hour), topPad, h, y);
    }
  }

  void _drawTip(
    Canvas canvas,
    Size size,
    double tx,
    double topPad,
    double h,
    double Function(num) y,
  ) {
    canvas.drawLine(
      Offset(tx, topPad),
      Offset(tx, topPad + h),
      Paint()..color = BoColors.ink.withValues(alpha: 0.25),
    );
    for (final (values, color) in [
      (today, BoColors.accent),
      (normal.cast<int?>(), BoColors.disabled),
    ]) {
      final v = at(values, tip!.hour);
      if (v == null) continue;
      canvas.drawCircle(Offset(tx, y(v)), 4.5, Paint()..color = color);
      canvas.drawCircle(
        Offset(tx, y(v)),
        4.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    final painters = [
      for (final (i, s) in tip!.lines.indexed)
        TextPainter(
          text: TextSpan(
            text: s,
            style: TextStyle(
              fontSize: 12,
              color: i == 0 ? BoColors.ink : BoColors.body,
              fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    final bw = painters.fold(0.0, (a, p) => math.max(a, p.width)) + 20;
    final bh = painters.fold(0.0, (a, p) => a + p.height + 2) + 14;
    var bx = tx + 10;
    if (bx + bw > size.width) bx = tx - 10 - bw;
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(bx, topPad + 2, bw, bh),
      const Radius.circular(8),
    );
    canvas.drawRRect(box, Paint()..color = Colors.white);
    canvas.drawRRect(
      box,
      Paint()
        ..color = BoColors.border
        ..style = PaintingStyle.stroke,
    );
    var ty = topPad + 9;
    for (final p in painters) {
      p.paint(canvas, Offset(bx + 10, ty));
      ty += p.height + 2;
    }
  }

  static void _dash(
    Canvas canvas,
    Path path,
    Color color,
    double width,
    double on,
    double every,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += every) {
        canvas.drawPath(m.extractPath(d, d + on), paint);
      }
    }
  }

  /// A tidy grid step at least [raw]: 1, 2 or 5 times a power of ten,
  /// and never below 1 (a day with no sales still gets a grid).
  static int _step(double raw) {
    if (raw <= 1) return 1;
    var mag = 1;
    while (mag * 10 <= raw) {
      mag *= 10;
    }
    for (final m in [1, 2, 5, 10]) {
      if (m * mag >= raw) return m * mag;
    }
    return 10 * mag;
  }

  @override
  bool shouldRepaint(covariant HourLines old) =>
      old.today != today ||
      old.normal != normal ||
      old.made != made ||
      old.tip?.hour != tip?.hour ||
      old.projected != projected;
}
