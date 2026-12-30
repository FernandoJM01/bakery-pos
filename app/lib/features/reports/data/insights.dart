import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';

/// ¿Cómo vamos? and Producción vs venta (M28), read from the server's JSON
/// (the generated client is not regenerated for these) or from the same
/// JSON worked out on a Light tablet.

int _i(Object? v) => (v as num?)?.toInt() ?? 0;
int? _n(Object? v) => (v as num?)?.toInt();
List<Map<String, dynamic>> _list(Object? v) => [
  for (final x in (v as List? ?? const [])) Map<String, dynamic>.from(x as Map),
];

class PulseDay {
  PulseDay(Map<String, dynamic> j)
    : date = j['date'] as String,
      netCents = _i(j['netCents']),
      tickets = _i(j['tickets']),
      averageCents = _i(j['averageCents']),
      wasteUnits = _i(j['wasteUnits']),
      wasteCostCents = _i(j['wasteCostCents']),
      wastePermille = _n(j['wastePermille']);

  final String date;
  final int netCents;
  final int tickets;
  final int averageCents;
  final int wasteUnits;
  final int wasteCostCents;
  final int? wastePermille;
}

class Mover {
  Mover(Map<String, dynamic> j)
    : variantId = j['variantId'] as String,
      name = j['name'] as String? ?? '',
      quantity = _i(j['quantity']),
      normal = _i(j['normal']),
      pct = _i(j['pct']);

  final String variantId;
  final String name;
  final int quantity;
  final int normal;
  final int pct;
}

/// Something to look at today; the screen words it from [type] and [data].
class PulseAlert {
  PulseAlert(this.data)
    : type = data['type'] as String,
      severity = data['severity'] as String? ?? 'neutral';

  final String type;
  final String severity;
  final Map<String, dynamic> data;

  int i(String k) => _i(data[k]);
  String s(String k) => data[k] as String? ?? '';
}

class HeatCell {
  HeatCell(Map<String, dynamic> j)
    : dow = _i(j['dow']),
      hour = _i(j['hour']),
      netCents = _i(j['netCents']);

  /// 1 is Monday.
  final int dow;
  final int hour;
  final int netCents;
}

class Pulse {
  Pulse(Map<String, dynamic> j)
    : date = j['date'] as String,
      until = j['until'] as String?,
      today = PulseDay(Map<String, dynamic>.from(j['today'] as Map)),
      lastWeek = PulseDay(Map<String, dynamic>.from(j['lastWeek'] as Map)),
      normalNetCents = _i((j['normal'] as Map)['netCents']),
      normalTickets = _i((j['normal'] as Map)['tickets']),
      normalAverageCents = _i((j['normal'] as Map)['averageCents']),
      normalWastePermille = _n((j['normal'] as Map)['wastePermille']),
      projectedCents = _n(j['projectedCents']),
      series = [for (final d in _list(j['series'])) PulseDay(d)],
      hours = [for (final h in (j['hours'] as List? ?? const [])) _n(h)],
      normalHours = [
        for (final h in (j['normalHours'] as List? ?? const [])) _i(h),
      ],
      normalLowHours = [
        for (final h in (j['normalLowHours'] as List? ?? const [])) _i(h),
      ],
      normalHighHours = [
        for (final h in (j['normalHighHours'] as List? ?? const [])) _i(h),
      ],
      historyDays = _i(j['historyDays']),
      heat = [for (final c in _list(j['heat'])) HeatCell(c)],
      up = [for (final m in _list(j['up'])) Mover(m)],
      down = [for (final m in _list(j['down'])) Mover(m)],
      alerts = [for (final a in _list(j['alerts'])) PulseAlert(a)];

  final String date;

  /// HH:MM today counts up to; null for a day already over.
  final String? until;
  final PulseDay today;
  final PulseDay lastWeek;
  final int normalNetCents;
  final int normalTickets;
  final int normalAverageCents;
  final int? normalWastePermille;
  final int? projectedCents;
  final List<PulseDay> series;
  final List<int?> hours;
  final List<int> normalHours;

  /// The weakest and strongest normal day by hour; empty with fewer than
  /// two normal days that sold anything.
  final List<int> normalLowHours;
  final List<int> normalHighHours;

  /// How many of the normal days sold anything; 0 on a new server.
  final int historyDays;
  final List<HeatCell> heat;
  final List<Mover> up;
  final List<Mover> down;
  final List<PulseAlert> alerts;
}

class ProductionRow {
  ProductionRow(Map<String, dynamic> j)
    : variantId = j['variantId'] as String,
      name = j['name'] as String? ?? '',
      category = j['category'] as String? ?? '',
      produced = _i(j['produced']),
      sold = _i(j['sold']),
      left = _i(j['left']),
      wasted = _i(j['wasted']),
      soldOutAt = j['soldOutAt'] as String?,
      lostPieces = _i(j['lostPieces']),
      lostCents = _i(j['lostCents']),
      suggested = _i(j['suggested']),
      orderPieces = _i(j['orderPieces']);

  final String variantId;
  final String name;
  final String category;
  final int produced;
  final int sold;
  final int left;
  final int wasted;
  final String? soldOutAt;
  final int lostPieces;
  final int lostCents;
  final int suggested;
  final int orderPieces;
}

class ProductionReport {
  ProductionReport(Map<String, dynamic> j)
    : date = j['date'] as String,
      tomorrow = j['tomorrow'] as String,
      produced = _i(j['produced']),
      sold = _i(j['sold']),
      left = _i(j['left']),
      wasted = _i(j['wasted']),
      lostCents = _i(j['lostCents']),
      soldOutCount = _i(j['soldOutCount']),
      suggested = _i(j['suggested']),
      orderPieces = _i(j['orderPieces']),
      orderTickets = _i(j['orderTickets']),
      items = [for (final r in _list(j['items'])) ProductionRow(r)];

  final String date;
  final String tomorrow;
  final int produced;
  final int sold;
  final int left;
  final int wasted;
  final int lostCents;
  final int soldOutCount;
  final int suggested;
  final int orderPieces;
  final int orderTickets;
  final List<ProductionRow> items;
}

class PastDay {
  PastDay(Map<String, dynamic> j)
    : date = j['date'] as String,
      produced = _i(j['produced']),
      sold = _i(j['sold']),
      soldOutAt = j['soldOutAt'] as String?,
      left = _i(j['left']),
      wasted = _i(j['wasted']);

  final String date;
  final int produced;
  final int sold;
  final String? soldOutAt;
  final int left;
  final int wasted;
}

class ProductionItem {
  ProductionItem(Map<String, dynamic> j)
    : date = j['date'] as String,
      tomorrow = j['tomorrow'] as String,
      name = j['name'] as String? ?? '',
      category = j['category'] as String? ?? '',
      produced = _i(j['produced']),
      sold = _i(j['sold']),
      wasted = _i(j['wasted']),
      soldOutAt = j['soldOutAt'] as String?,
      lostPieces = _i(j['lostPieces']),
      lostCents = _i(j['lostCents']),
      hours = [for (final h in (j['hours'] as List? ?? const [])) _i(h)],
      normalHours = [
        for (final h in (j['normalHours'] as List? ?? const [])) _i(h),
      ],
      normalLowHours = [
        for (final h in (j['normalLowHours'] as List? ?? const [])) _i(h),
      ],
      normalHighHours = [
        for (final h in (j['normalHighHours'] as List? ?? const [])) _i(h),
      ],
      historyDays = _i(j['historyDays']),
      past = [for (final p in _list(j['past'])) PastDay(p)],
      averageSold = _i((j['suggestion'] as Map)['averageSold']),
      soldOutDays = _i((j['suggestion'] as Map)['soldOutDays']),
      soldOutExtra = _i((j['suggestion'] as Map)['soldOutExtra']),
      orderPieces = _i((j['suggestion'] as Map)['orderPieces']),
      suggested = _i((j['suggestion'] as Map)['suggested']);

  final String date;
  final String tomorrow;
  final String name;
  final String category;
  final int produced;
  final int sold;
  final int wasted;
  final String? soldOutAt;
  final int lostPieces;
  final int lostCents;
  final List<int> hours;
  final List<int> normalHours;

  /// The weakest and strongest normal day by hour; empty with fewer than
  /// two normal days that sold anything.
  final List<int> normalLowHours;
  final List<int> normalHighHours;

  /// How many of the normal days sold anything; 0 on a new server.
  final int historyDays;
  final List<PastDay> past;
  final int averageSold;
  final int soldOutDays;
  final int soldOutExtra;
  final int orderPieces;
  final int suggested;
}

/// Where the two reports come from (M28): the server for Enterprise, the
/// tablet's own records for Light. The screens are the same.
abstract class InsightsSource {
  /// Whether an alert can open a back office screen (Cortes, Pedidos).
  bool get backoffice;

  Future<Map<String, dynamic>> pulse({String? date, String? branchId});
  Future<Map<String, dynamic>> production({String? date, String? branchId});
  Future<Map<String, dynamic>> productionItem(
    String variantId, {
    String? date,
    String? branchId,
  });
}

class ServerInsights implements InsightsSource {
  ServerInsights(this._dio);
  final Dio _dio;

  @override
  bool get backoffice => true;

  Map<String, String> _q(String? date, String? branchId, [String? v]) => {
    'date': ?date,
    'branchId': ?branchId,
    'variantId': ?v,
  };

  Future<Map<String, dynamic>> _get(String path, Map<String, String> q) async {
    final r = await _dio.get<Map<String, dynamic>>(path, queryParameters: q);
    return r.data!;
  }

  @override
  Future<Map<String, dynamic>> pulse({String? date, String? branchId}) =>
      _get('/v1/reports/pulse', _q(date, branchId));

  @override
  Future<Map<String, dynamic>> production({String? date, String? branchId}) =>
      _get('/v1/reports/production', _q(date, branchId));

  @override
  Future<Map<String, dynamic>> productionItem(
    String variantId, {
    String? date,
    String? branchId,
  }) => _get('/v1/reports/production/item', _q(date, branchId, variantId));
}

/// The server unless a screen overrides it (Light's Administrar does).
final insightsSourceProvider = Provider<InsightsSource>(
  (ref) => ServerInsights(ref.watch(dioProvider)),
);

Future<Pulse> fetchPulse(
  InsightsSource source, {
  String? date,
  String? branchId,
}) async => Pulse(await source.pulse(date: date, branchId: branchId));

Future<ProductionReport> fetchProduction(
  InsightsSource source, {
  String? date,
  String? branchId,
}) async =>
    ProductionReport(await source.production(date: date, branchId: branchId));

Future<ProductionItem> fetchProductionItem(
  InsightsSource source,
  String variantId, {
  String? date,
  String? branchId,
}) async => ProductionItem(
  await source.productionItem(variantId, date: date, branchId: branchId),
);
