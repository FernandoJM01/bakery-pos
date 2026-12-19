/// The arithmetic behind ¿Cómo vamos? and Producción vs venta, the same as
/// the server's (server/src/reports/insights.ts), so a Light tablet works
/// its reports out exactly as Enterprise does (M28).
library;

/// How many earlier same weekdays a "normal day" is the average of.
const normalWeeks = 4;

/// A sold-out in this many of the normal days adds [soldOutBump].
const soldOutDays = 2;
const soldOutBump = 0.1;

/// Movers: only products a normal day sells at least this many of.
const moverMin = 10;
const moverPct = 20;

DateTime _noon(String day) => DateTime.parse('${day}T12:00:00Z');
String _day(DateTime d) => d.toIso8601String().substring(0, 10);

/// The same weekday [weeks] times before [day] (YYYY-MM-DD), newest first.
List<String> sameWeekdays(String day, int weeks) => [
  for (var i = 1; i <= weeks; i++)
    _day(_noon(day).subtract(Duration(days: 7 * i))),
];

String addDays(String day, int days) =>
    _day(_noon(day).add(Duration(days: days)));

double mean(Iterable<num> xs) =>
    xs.isEmpty ? 0 : xs.fold<num>(0, (a, b) => a + b) / xs.length;

/// Percent change of [now] against [normal]; null with no normal.
int? pctChange(num now, num normal) =>
    normal == 0 ? null : ((now - normal) / normal * 100).round();

/// A sale of fresh pieces at a minute of the local day.
class Tick {
  const Tick(this.minute, this.quantity);
  final int minute;
  final int quantity;
}

/// When the pieces made ran out: the minute the fresh sales reached what
/// was made, or null if they never did.
int? soldOutMinute(int produced, Iterable<Tick> sales) {
  if (produced <= 0) return null;
  var sold = 0;
  for (final s in [...sales]..sort((a, b) => a.minute.compareTo(b.minute))) {
    sold += s.quantity;
    if (sold >= produced) return s.minute;
  }
  return null;
}

/// Pieces sold at each hour 0–23, added up.
List<int> cumulativeByHour(Iterable<Tick> sales) {
  final out = List<int>.filled(24, 0);
  for (final s in sales) {
    out[s.minute ~/ 60] += s.quantity;
  }
  for (var h = 1; h < 24; h++) {
    out[h] += out[h - 1];
  }
  return out;
}

/// One earlier same weekday of a product.
class PastSale {
  const PastSale({
    required this.produced,
    required this.sold,
    required this.soldOut,
  });
  final int produced;

  /// Fresh pieces sold over the counter (not pedidos).
  final int sold;
  final bool soldOut;
}

/// How many to make: what the normal days sold over the counter, a little
/// more when it kept running out, and the pedidos already promised.
Map<String, int> suggest(List<PastSale> days, int orderPieces) {
  final seen = days.where((d) => d.produced > 0 || d.sold > 0).toList();
  final averageSold = mean(seen.map((d) => d.sold)).round();
  final outDays = seen.where((d) => d.soldOut).length;
  final extra = outDays >= soldOutDays
      ? (averageSold * soldOutBump).round()
      : 0;
  return {
    'averageSold': averageSold,
    'soldOutDays': outDays,
    'soldOutExtra': extra,
    'orderPieces': orderPieces,
    'suggested': averageSold + extra + orderPieces,
  };
}

/// Sales missed after running out: what the normal days sold after that
/// minute, on average.
int lostAfter(int minute, List<List<Tick>> normalDays) {
  if (normalDays.isEmpty) return 0;
  return mean(
    normalDays.map(
      (d) => d
          .where((s) => s.minute > minute)
          .fold<int>(0, (a, s) => a + s.quantity),
    ),
  ).round();
}

/// Products selling clearly more or less than on a normal day, as the
/// server sends them.
({List<Map<String, Object>> up, List<Map<String, Object>> down}) movers(
  Map<String, int> today,
  Map<String, double> normal,
  Map<String, String> names,
) {
  final all = <Map<String, Object>>[];
  for (final MapEntry(key: id, value: avg) in normal.entries) {
    if (avg < moverMin) continue;
    final q = today[id] ?? 0;
    final pct = pctChange(q, avg)!;
    if (pct.abs() < moverPct) continue;
    all.add({
      'variantId': id,
      'name': names[id] ?? '',
      'quantity': q,
      'normal': avg.round(),
      'pct': pct,
    });
  }
  int pct(Map<String, Object> m) => m['pct']! as int;
  return (
    up: all.where((m) => pct(m) > 0).toList()
      ..sort((a, b) => pct(b).compareTo(pct(a))),
    down: all.where((m) => pct(m) < 0).toList()
      ..sort((a, b) => pct(a).compareTo(pct(b))),
  );
}

String hhmm(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:'
    '${(minute % 60).toString().padLeft(2, '0')}';
