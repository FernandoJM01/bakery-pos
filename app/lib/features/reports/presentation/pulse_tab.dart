import 'dart:math' as math;

import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/reports/data/insights.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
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
            c.$2 == 'flat' && c.$1 == l10n.rpSame ? c.$1 : '${c.$1} $label';
        final t = p.today;
        Widget kpi(
          String key,
          String label,
          String value,
          (String, String) a,
          (String, String) b,
          List<num> series,
          String note,
        ) => Expanded(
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
                    SizedBox(
                      width: 110,
                      height: 32,
                      child: CustomPaint(painter: _Spark(series)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                kpi(
                  'pulse-net',
                  l10n.reportsNetSales,
                  formatCents(t.netCents),
                  _change(l10n, t.netCents, p.lastWeek.netCents),
                  _change(l10n, t.netCents, p.normalNetCents),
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
                  _change(l10n, t.tickets, p.lastWeek.tickets),
                  _change(l10n, t.tickets, p.normalTickets),
                  [for (final d in p.series) d.tickets],
                  _peak(l10n, p),
                ),
                const SizedBox(width: 12),
                kpi(
                  'pulse-average',
                  l10n.reportsAverageTicket,
                  formatCents(t.averageCents),
                  _change(l10n, t.averageCents, p.lastWeek.averageCents),
                  _change(l10n, t.averageCents, p.normalAverageCents),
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
                    Card2(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CardTitle(
                            l10n.rpRunningTitle,
                            trailing: _Legend(
                              items: [
                                (l10n.rpToday, BoColors.accent, false),
                                (l10n.rpNormalDay(wd), BoColors.disabled, true),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 190,
                            child: CustomPaint(
                              key: const Key('pulse-running'),
                              painter: HourLines(
                                today: p.hours,
                                normal: p.normalHours,
                                money: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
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
              height: dashed ? 2 : 3,
              color: dashed ? color.withValues(alpha: 0.8) : color,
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

/// A small trend line with no axes.
class _Spark extends CustomPainter {
  _Spark(this.values);

  final List<num> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final hi = values.reduce(math.max).toDouble();
    final lo = values.reduce(math.min).toDouble();
    final span = hi - lo == 0 ? 1 : hi - lo;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * size.width / (values.length - 1);
      final y = size.height - 2 - (values[i] - lo) / span * (size.height - 4);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = BoColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _Spark old) => old.values != values;
}

/// Running totals by hour: today solid, a normal day dashed, with a
/// labelled grid. [money] labels in thousands of pesos; else in pieces.
class HourLines extends CustomPainter {
  HourLines({
    required this.today,
    required this.normal,
    this.money = false,
    this.made,
    this.soldOutHour,
    this.from = 7,
    this.to = 21,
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

  static const _label = TextStyle(fontSize: 10.5, color: BoColors.muted);

  void _text(
    Canvas c,
    String s,
    Offset at, {
    TextAlign align = TextAlign.left,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: _label),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = switch (align) {
      TextAlign.right => at.dx - tp.width,
      TextAlign.center => at.dx - tp.width / 2,
      _ => at.dx,
    };
    tp.paint(c, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 40.0;
    const bottom = 20.0;
    final w = size.width - left - 8;
    final h = size.height - bottom - 8;
    var top = 0;
    for (var i = from; i <= to && i < 24; i++) {
      top = math.max(top, math.max(today[i] ?? 0, normal[i]));
    }
    if (made != null) top = math.max(top, made!);
    if (top == 0) top = 1;
    // Round the scale up to a tidy step.
    final step = _step(top / 3);
    final max = (top / step).ceil() * step;
    double x(num hour) => left + (hour - from) / (to - from) * w;
    double y(num v) => 8 + h - v / max * h;
    final grid = Paint()..color = BoColors.divider;
    for (var v = 0; v <= max; v += step) {
      canvas.drawLine(Offset(left, y(v)), Offset(left + w, y(v)), grid);
      _text(
        canvas,
        money
            ? '\$${(v / 100000).toStringAsFixed(v % 100000 == 0 ? 0 : 1)}k'
            : v.toString(),
        Offset(left - 6, y(v)),
        align: TextAlign.right,
      );
    }
    for (var hr = from; hr <= to; hr++) {
      if (hr.isOdd) {
        _text(
          canvas,
          hr.toString(),
          Offset(x(hr), size.height - bottom / 2),
          align: TextAlign.center,
        );
      }
    }
    if (made != null) {
      final p = Paint()
        ..color = BoColors.ink
        ..strokeWidth = 1;
      for (var dx = left; dx < left + w; dx += 6) {
        canvas.drawLine(Offset(dx, y(made!)), Offset(dx + 3, y(made!)), p);
      }
    }
    final dashed = Path();
    for (var hr = from; hr <= to && hr < 24; hr++) {
      final o = Offset(x(hr), y(normal[hr]));
      hr == from ? dashed.moveTo(o.dx, o.dy) : dashed.lineTo(o.dx, o.dy);
    }
    final dashPaint = Paint()
      ..color = BoColors.disabled
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final m in dashed.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), dashPaint);
      }
    }
    final solid = Path();
    Offset? last;
    for (var hr = from; hr <= to && hr < 24; hr++) {
      final v = today[hr];
      if (v == null) break;
      final o = Offset(x(hr), y(v));
      last == null ? solid.moveTo(o.dx, o.dy) : solid.lineTo(o.dx, o.dy);
      last = o;
    }
    canvas.drawPath(
      solid,
      Paint()
        ..color = BoColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    if (last != null) {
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
  }

  static int _step(double raw) {
    if (raw <= 0) return 1;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toInt();
    for (final m in [1, 2, 5, 10]) {
      if (m * mag >= raw) return m * mag;
    }
    return 10 * mag;
  }

  @override
  bool shouldRepaint(covariant HourLines old) =>
      old.today != today || old.normal != normal || old.made != made;
}
