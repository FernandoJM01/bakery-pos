import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_database.dart';
import '../../reports/data/insights.dart';
import '../../reports/domain/insights_math.dart';
import '../../sale/domain/ticket.dart';
import '../../stock/domain/stock_math.dart';

/// A fresh line sold at a minute of its day.
class _Line extends Tick {
  const _Line(super.minute, super.quantity, this.netCents, this.order);
  final int netCents;

  /// Sold through a pedido rather than over the counter.
  final bool order;
}

class _DayOf {
  int produced = 0;
  int wasted = 0;
  final lines = <_Line>[];
}

class _Days {
  final _byDay = <String, Map<String, _DayOf>>{};
  Map<String, _DayOf> get(String day) => _byDay[day] ?? const {};
  _DayOf at(String day, String variantId) =>
      (_byDay[day] ??= {})[variantId] ??= _DayOf();
}

/// ¿Cómo vamos? and Producción vs venta worked out on a Light tablet from
/// its own sales, production and waste (M28), as the same JSON the server
/// sends, so the screens and the rules are the same in both editions.
/// A Light tablet is one branch; branchId is ignored. Pedidos are off in
/// Light, so nothing is promised for tomorrow.
class LocalInsights implements InsightsSource {
  LocalInsights(this._db, this._now);
  final AppDatabase _db;
  final DateTime Function() _now;

  @override
  bool get backoffice => false;

  DateTime _start(String day) {
    final d = DateTime.parse(day);
    return DateTime(d.year, d.month, d.day);
  }

  int _minuteOf(DateTime at) {
    final t = at.toLocal();
    return t.hour * 60 + t.minute;
  }

  /// The day asked for (or today) and the minute today counts up to.
  ({String day, int cutoff}) _when(String? date) {
    final now = _now();
    final today = localDayOf(now);
    final day = date ?? today;
    if (day != today) return (day: day, cutoff: 24 * 60 - 1);
    final t = now.toLocal();
    return (day: day, cutoff: t.hour * 60 + t.minute);
  }

  /// The sales of the [from]..[to] days (inclusive), voided ones left out.
  Future<List<LocalSale>> _sales(String from, String to) =>
      (_db.select(_db.localSales)..where(
            (s) =>
                s.occurredAt.isBiggerOrEqualValue(_start(from).toUtc()) &
                s.occurredAt.isSmallerThanValue(
                  _start(addDays(to, 1)).toUtc(),
                ) &
                s.status.equals('VOIDED').not(),
          ))
          .get();

  Future<List<OutboxEntry>> _records(List<String> types, String from) =>
      (_db.select(_db.outboxEntries)..where(
            (r) =>
                r.type.isIn(types) &
                r.occurredAt.isBiggerOrEqualValue(_start(from).toUtc()),
          ))
          .get();

  /// Per day and product: made, thrown away and each fresh sale line.
  Future<_Days> _days(Set<String> dates, [String? variantId]) async {
    final out = _Days();
    if (dates.isEmpty) return out;
    final sorted = dates.toList()..sort();
    final sales = (await _sales(
      sorted.first,
      sorted.last,
    )).where((s) => dates.contains(localDayOf(s.occurredAt))).toList();
    final byId = {for (final s in sales) s.id: s};
    final records = await _records([
      'sale.completed',
      'stock.produced',
      'stock.production_undone',
      'stock.wasted',
    ], sorted.first);
    // Day-old pieces are not today's production: the sale's record says
    // which lines were.
    final dayOld = <String, Set<int>>{};
    final undone = <String>{};
    for (final r in records) {
      if (r.type == 'stock.production_undone') {
        final p = jsonDecode(r.payload) as Map<String, dynamic>;
        undone.add(p['entryId'] as String);
      } else if (r.type == 'sale.completed' && byId.containsKey(r.id)) {
        final p = jsonDecode(r.payload) as Map<String, dynamic>;
        for (final l in (p['lines'] as List? ?? const [])) {
          final m = l as Map<String, dynamic>;
          if (m['dayOld'] == true) {
            (dayOld[r.id] ??= {}).add((m['lineNo'] as num).toInt());
          }
        }
      }
    }
    if (byId.isNotEmpty) {
      final lines = await (_db.select(
        _db.localSaleLines,
      )..where((l) => l.saleId.isIn(byId.keys))).get();
      for (final l in lines) {
        if (variantId != null && l.variantId != variantId) continue;
        if (dayOld[l.saleId]?.contains(l.lineNo) ?? false) continue;
        final s = byId[l.saleId]!;
        final qty = l.quantity - l.refundedQuantity;
        if (qty <= 0) continue;
        out
            .at(localDayOf(s.occurredAt), l.variantId)
            .lines
            .add(
              _Line(
                _minuteOf(s.occurredAt),
                qty,
                l.netCents - l.refundedCents,
                s.orderTicketId != null,
              ),
            );
      }
    }
    for (final r in records) {
      if (r.type != 'stock.produced' && r.type != 'stock.wasted') continue;
      final p = jsonDecode(r.payload) as Map<String, dynamic>;
      final v = p['variantId'] as String;
      if (variantId != null && v != variantId) continue;
      final qty = (p['quantity'] as num).toInt();
      if (r.type == 'stock.produced') {
        if (undone.contains(r.id)) continue;
        final day = p['producedOn'] as String? ?? localDayOf(r.occurredAt);
        if (dates.contains(day)) out.at(day, v).produced += qty;
      } else {
        final day = localDayOf(r.occurredAt);
        if (dates.contains(day)) out.at(day, v).wasted += qty;
      }
    }
    return out;
  }

  /// Product names as reports show them, and their category.
  Future<Map<String, ({String name, String category})>> _names() async {
    final cats = {
      for (final c in await _db.select(_db.catalogCategories).get())
        c.id: c.name,
    };
    final q = _db.select(_db.catalogVariants).join([
      innerJoin(
        _db.catalogProducts,
        _db.catalogProducts.id.equalsExp(_db.catalogVariants.productId),
      ),
    ]);
    return {
      for (final r in await q.get())
        r.readTable(_db.catalogVariants).id: (
          name: _name(
            r.readTable(_db.catalogProducts).name,
            r.readTable(_db.catalogVariants).name,
          ),
          category: cats[r.readTable(_db.catalogProducts).categoryId] ?? '',
        ),
    };
  }

  static String _name(String product, String variant) =>
      variant == 'Pieza' || variant == product
      ? product
      : '$product · $variant';

  int _sum(Iterable<_Line> ls) => ls.fold(0, (a, l) => a + l.quantity);
  int _net(Iterable<_Line> ls) => ls.fold(0, (a, l) => a + l.netCents);

  PastSale _past(_DayOf? x) => PastSale(
    produced: x?.produced ?? 0,
    sold: _sum((x?.lines ?? const <_Line>[]).where((l) => !l.order)),
    soldOut:
        soldOutMinute(x?.produced ?? 0, x?.lines ?? const <_Line>[]) != null,
  );

  @override
  Future<Map<String, dynamic>> production({
    String? date,
    String? branchId,
  }) async {
    final day = date ?? _when(null).day;
    final tomorrow = addDays(day, 1);
    final pastToday = sameWeekdays(day, normalWeeks);
    final pastTomorrow = sameWeekdays(tomorrow, normalWeeks);
    final data = await _days({day, ...pastToday, ...pastTomorrow});
    final today = data.get(day);
    final ids = <String>{...today.keys};
    for (final d in pastTomorrow) {
      ids.addAll(data.get(d).keys);
    }
    // Only what the bakery makes: a product never registered in Producción
    // (drinks, bought-in goods) is left out of made against sold.
    bool baked(String v) => [
      day,
      ...pastToday,
      ...pastTomorrow,
    ].any((d) => (data.get(d)[v]?.produced ?? 0) > 0);
    final names = await _names();
    final items = <Map<String, dynamic>>[];
    for (final v in ids.where(baked)) {
      final t = today[v] ?? _DayOf();
      final sold = _sum(t.lines);
      final net = _net(t.lines);
      final out = soldOutMinute(t.produced, t.lines);
      final lostPieces = out == null
          ? 0
          : lostAfter(out, [
              for (final d in pastToday) data.get(d)[v]?.lines ?? const [],
            ]);
      final s = suggest([
        for (final d in pastTomorrow) _past(data.get(d)[v]),
      ], 0);
      items.add({
        'variantId': v,
        'name': names[v]?.name ?? '',
        'category': names[v]?.category ?? '',
        'produced': t.produced,
        'sold': sold,
        'left': (t.produced - sold - t.wasted).clamp(0, 1 << 31),
        'wasted': t.wasted,
        'soldOutAt': out == null ? null : hhmm(out),
        'lostPieces': lostPieces,
        'lostCents': sold == 0 ? 0 : (lostPieces * net / sold).round(),
        'suggested': s['suggested'],
        'orderPieces': 0,
      });
    }
    int n(Map<String, dynamic> x, String k) => x[k] as int;
    items.sort(
      (a, b) => n(b, 'produced') != n(a, 'produced')
          ? n(b, 'produced').compareTo(n(a, 'produced'))
          : n(b, 'sold') != n(a, 'sold')
          ? n(b, 'sold').compareTo(n(a, 'sold'))
          : (a['name'] as String).compareTo(b['name'] as String),
    );
    int sum(String k) => items.fold(0, (a, x) => a + n(x, k));
    return {
      'date': day,
      'tomorrow': tomorrow,
      'normalDates': pastTomorrow,
      'produced': sum('produced'),
      'sold': sum('sold'),
      'left': sum('left'),
      'wasted': sum('wasted'),
      'lostCents': sum('lostCents'),
      'soldOutCount': items.where((x) => x['soldOutAt'] != null).length,
      'suggested': sum('suggested'),
      'orderPieces': 0,
      'orderTickets': 0,
      'items': items,
    };
  }

  @override
  Future<Map<String, dynamic>> productionItem(
    String variantId, {
    String? date,
    String? branchId,
  }) async {
    final day = date ?? _when(null).day;
    final tomorrow = addDays(day, 1);
    final pastToday = sameWeekdays(day, normalWeeks);
    final pastTomorrow = sameWeekdays(tomorrow, normalWeeks);
    final data = await _days({day, ...pastToday, ...pastTomorrow}, variantId);
    final names = await _names();
    _DayOf of(String d) => data.get(d)[variantId] ?? _DayOf();
    final t = of(day);
    final sold = _sum(t.lines);
    final net = _net(t.lines);
    final out = soldOutMinute(t.produced, t.lines);
    final lostPieces = out == null
        ? 0
        : lostAfter(out, [for (final d in pastToday) of(d).lines]);
    final curves = [for (final d in pastToday) cumulativeByHour(of(d).lines)];
    return {
      'date': day,
      'tomorrow': tomorrow,
      'variantId': variantId,
      'name': names[variantId]?.name ?? '',
      'category': names[variantId]?.category ?? '',
      'produced': t.produced,
      'sold': sold,
      'wasted': t.wasted,
      'soldOutAt': out == null ? null : hhmm(out),
      'lostPieces': lostPieces,
      'lostCents': sold == 0 ? 0 : (lostPieces * net / sold).round(),
      'hours': cumulativeByHour(t.lines),
      'normalHours': [
        for (var h = 0; h < 24; h++) mean(curves.map((c) => c[h])).round(),
      ],
      'past': [
        for (final d in pastToday)
          () {
            final x = of(d);
            final s = _sum(x.lines);
            final o = soldOutMinute(x.produced, x.lines);
            return {
              'date': d,
              'produced': x.produced,
              'sold': s,
              'soldOutAt': o == null ? null : hhmm(o),
              'left': (x.produced - s - x.wasted).clamp(0, 1 << 31),
              'wasted': x.wasted,
            };
          }(),
      ],
      'suggestion': suggest([for (final d in pastTomorrow) _past(of(d))], 0),
    };
  }

  @override
  Future<Map<String, dynamic>> pulse({String? date, String? branchId}) async {
    final (:day, :cutoff) = _when(date);
    final past = sameWeekdays(day, 8);
    final normal = past.sublist(0, normalWeeks);
    final dates = {day, ...past};

    // Tickets and money per day, up to the same minute, and per hour.
    final sales = await _sales(addDays(day, -56), day);
    final cutNet = <String, int>{};
    final cutTickets = <String, int>{};
    final dayNet = <String, int>{};
    final hourly = <String, List<int>>{};
    final heat = <(int, int), int>{};
    final heatFrom = addDays(day, -28);
    for (final s in sales) {
      final d = localDayOf(s.occurredAt);
      final net = s.totalCents - s.refundedCents;
      final m = _minuteOf(s.occurredAt);
      if (dates.contains(d)) {
        dayNet[d] = (dayNet[d] ?? 0) + net;
        if (m <= cutoff) {
          cutNet[d] = (cutNet[d] ?? 0) + net;
          cutTickets[d] = (cutTickets[d] ?? 0) + 1;
        }
        (hourly[d] ??= List.filled(24, 0))[m ~/ 60] += net;
      }
      if (d.compareTo(heatFrom) >= 0 && d.compareTo(day) < 0) {
        final key = (s.occurredAt.toLocal().weekday, m ~/ 60);
        heat[key] = (heat[key] ?? 0) + net;
      }
    }

    final data = await _days(dates);
    int made(String d) => data.get(d).values.fold(0, (a, x) => a + x.produced);
    int wasted(String d) => data.get(d).values.fold(0, (a, x) => a + x.wasted);

    Map<String, dynamic> kpis(String d) {
      final tickets = cutTickets[d] ?? 0;
      final net = cutNet[d] ?? 0;
      final units = wasted(d);
      final produced = made(d);
      return {
        'date': d,
        'netCents': net,
        'dayNetCents': dayNet[d] ?? 0,
        'tickets': tickets,
        'averageCents': tickets == 0 ? 0 : (net / tickets).round(),
        'wasteUnits': units,
        'wasteCostCents': 0,
        'wastePermille': produced == 0
            ? null
            : (units / produced * 1000).round(),
      };
    }

    final now = kpis(day);
    final series = [...past.reversed.map(kpis), now];
    final norm = normal.map(kpis).toList();
    int avg(String k) => mean(norm.map((x) => (x[k] as int?) ?? 0)).round();
    final normalWaste = norm.where((k) => k['wastePermille'] != null).toList();
    final share = mean(
      norm
          .where((k) => k['dayNetCents'] != 0)
          .map((k) => (k['netCents'] as int) / (k['dayNetCents'] as int)),
    );
    final nowNet = now['netCents'] as int;
    final projected = share > 0 && nowNet != 0
        ? (nowNet / share).round()
        : null;

    List<int> cum(String d) {
      final out = [...(hourly[d] ?? List.filled(24, 0))];
      for (var i = 1; i < 24; i++) {
        out[i] += out[i - 1];
      }
      return out;
    }

    final curves = normal.map(cum).toList();
    // The usual range: the weakest and strongest normal day that sold
    // anything, hour by hour; empty until there are two to compare.
    final withSales = normal.where((d) => (dayNet[d] ?? 0) > 0).toList();
    final salesCurves = withSales.map(cum).toList();
    List<int> band(int Function(int, int) pick) => salesCurves.length < 2
        ? const []
        : [
            for (var h = 0; h < 24; h++)
              salesCurves.map((c) => c[h]).reduce(pick),
          ];

    // Products against a normal day, up to the same time.
    Map<String, int> upTo(String d) => {
      for (final MapEntry(key: v, value: x) in data.get(d).entries)
        v: _sum(x.lines.where((l) => l.minute <= cutoff)),
    };
    final todayQ = upTo(day);
    final normalQ = <String, double>{};
    for (final d in normal) {
      for (final MapEntry(key: v, value: q) in upTo(d).entries) {
        normalQ[v] = (normalQ[v] ?? 0) + q / normalWeeks;
      }
    }
    final names = await _names();
    final moved = movers(todayQ, normalQ, {
      for (final MapEntry(key: k, value: v) in names.entries) k: v.name,
    });

    final production = await this.production(date: day);
    final shifts =
        await (_db.select(_db.localShifts)..where(
              (x) =>
                  x.varianceCents.isSmallerThanValue(0) &
                  x.closedAt.isBiggerOrEqualValue(
                    _start(addDays(day, -6)).toUtc(),
                  ) &
                  x.closedAt.isSmallerThanValue(
                    _start(addDays(day, 1)).toUtc(),
                  ),
            ))
            .get();
    final short = <String, ({String name, int count, int cents})>{};
    for (final x in shifts) {
      final id = x.closedByStaffId ?? x.openedByStaffId;
      final was = short[id];
      short[id] = (
        name: x.closedByName ?? x.openedByName,
        count: (was?.count ?? 0) + 1,
        cents: (was?.cents ?? 0) + x.varianceCents!,
      );
    }
    final shortList = short.entries.where((e) => e.value.count >= 2).toList()
      ..sort((a, b) => b.value.count.compareTo(a.value.count));

    final alerts = <Map<String, dynamic>>[];
    final outs =
        (production['items'] as List<Map<String, dynamic>>)
            .where(
              (x) => x['soldOutAt'] != null && (x['lostPieces'] as int) > 0,
            )
            .toList()
          ..sort(
            (a, b) => (b['lostCents'] as int).compareTo(a['lostCents'] as int),
          );
    for (final p in outs.take(2)) {
      alerts.add({
        'type': 'SOLD_OUT',
        'severity': 'warning',
        'variantId': p['variantId'],
        'name': p['name'],
        'time': p['soldOutAt'],
        'pieces': p['lostPieces'],
        'cents': p['lostCents'],
      });
    }
    for (final s in shortList.take(2)) {
      alerts.add({
        'type': 'SHORT_CASHIER',
        'severity': 'danger',
        'staffId': s.key,
        'name': s.value.name,
        'count': s.value.count,
        'cents': -s.value.cents,
      });
    }
    for (final m in moved.down.take(1)) {
      alerts.add({'type': 'PRODUCT_DOWN', 'severity': 'warning', ...m});
    }
    final nowWaste = now['wastePermille'] as int?;
    final normalPermille = avg('wastePermille');
    if (nowWaste != null &&
        normalWaste.isNotEmpty &&
        nowWaste - normalPermille >= 20) {
      alerts.add({
        'type': 'WASTE_UP',
        'severity': 'warning',
        'permille': nowWaste,
        'normalPermille': normalPermille,
      });
    }
    for (final m in moved.up.take(1)) {
      alerts.add({'type': 'PRODUCT_UP', 'severity': 'success', ...m});
    }

    return {
      'date': day,
      'until': cutoff >= 24 * 60 - 1 ? null : hhmm(cutoff),
      'compareDate': norm.first['date'],
      'normalDates': normal,
      'today': now,
      'lastWeek': norm.first,
      'normal': {
        'netCents': avg('netCents'),
        'tickets': avg('tickets'),
        'averageCents': avg('averageCents'),
        'wastePermille': normalWaste.isEmpty
            ? null
            : mean(normalWaste.map((k) => k['wastePermille'] as int)).round(),
      },
      'projectedCents': projected,
      'series': series,
      'hours': [
        for (final (h, v) in cum(day).indexed) h * 60 <= cutoff ? v : null,
      ],
      'normalHours': [
        for (var h = 0; h < 24; h++) mean(curves.map((c) => c[h])).round(),
      ],
      'normalLowHours': band(math.min),
      'normalHighHours': band(math.max),
      'historyDays': withSales.length,
      'heat': [
        for (final MapEntry(key: (dow, hour), value: net) in heat.entries)
          {'dow': dow, 'hour': hour, 'netCents': (net / 4).round()},
      ],
      'up': moved.up.take(3).toList(),
      'down': moved.down.take(3).toList(),
      'alerts': alerts,
    };
  }
}

/// The Light tablet's own reports.
final localInsightsProvider = Provider<InsightsSource>(
  (ref) => LocalInsights(
    ref.watch(tillDatabaseProvider),
    ref.watch(saleClockProvider),
  ),
);
