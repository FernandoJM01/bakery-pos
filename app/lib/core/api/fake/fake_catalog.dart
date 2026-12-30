/// In-memory catalog and sync server for the fake API (M2). It follows the
/// contract closely enough for screens and the till's sync code to be tested
/// without a server: change numbers, branch prices with removal, conflicts on
/// SKU or barcode, the outbox push with duplicates and quarantine.
library;

import 'dart:convert';

/// A fake response: an HTTP status and its JSON body.
typedef FakeReply = ({int status, Object? body});

FakeReply _ok(Object? body, [int status = 200]) => (status: status, body: body);
FakeReply _err(
  int status,
  String code,
  String message, [
  Map<String, Object?>? details,
]) => (
  status: status,
  body: {'code': code, 'message': message, 'details': ?details},
);

class FakeCatalog {
  FakeCatalog({required this.branchIds, this.deviceId = 'fake-device'}) {
    for (final (kind, name, bp) in [
      ('IVA', 'IVA 0%', 0),
      ('IVA', 'IVA 16%', 1600),
      ('IEPS', 'IEPS 8%', 800),
    ]) {
      taxRates.add(
        _touch({
          'id': _id('7a'),
          'kind': kind,
          'name': name,
          'rateBp': bp,
          'isActive': true,
        }),
      );
    }
  }

  final List<String> branchIds;

  /// The till that pushes records, for quarantine entries.
  final String deviceId;

  /// Device branch used by the sync routes (the fake has one till).
  String get deviceBranchId => branchIds.first;

  final taxRates = <Map<String, dynamic>>[];
  final categories = <Map<String, dynamic>>[];
  final products = <Map<String, dynamic>>[];
  final variants = <Map<String, dynamic>>[];

  /// Keyed by `variantId|branchId`; a removed one keeps `deletedAt`.
  final branchPrices = <String, Map<String, dynamic>>{};
  final photoIds = <String>[];

  /// Record id → `APPLIED` or the quarantine entry.
  final inbox = <String, Object>{};
  final quarantine = <Map<String, dynamic>>[];

  /// Pan del día anterior's figures per branch (M29).
  List<Map<String, dynamic>> dayOldBranches = [
    {
      'branchId': '0192e2b0-0000-7000-8000-0000000000b1',
      'branchName': 'Centro',
      'discountedUnits': 11,
      'wasteTomorrowUnits': 9,
      'wasteTomorrowCostCents': 6400,
    },
    {
      'branchId': '0192e2b0-0000-7000-8000-0000000000b2',
      'branchName': 'Norte',
      'discountedUnits': 7,
      'wasteTomorrowUnits': 0,
      'wasteTomorrowCostCents': 0,
    },
  ];

  /// What each till last reported, by device id (M29).
  final syncTills = <String, Map<String, dynamic>>{};

  /// `sale.completed` payloads the fake server applied, with their id.
  final sales = <Map<String, dynamic>>[];

  static const _knownTypes = {
    'audit.offline_event',
    'sale.completed',
    'sale.refunded',
    'shift.opened',
    'cash.movement',
    'shift.closed',
    'stock.produced',
    'stock.wasted',
    'stock.packed',
    'stock.counted',
    'order.prepaid',
    'customer.created',
    'customer.updated',
    'order.created',
    'order.changed',
    'oven.received',
    'oven.status',
    'oven.picked_up',
  };

  /// Oven service rows, as tests seed them.
  bool ovenEnabled = false;
  final List<Map<String, dynamic>> ovenRules = [];
  final List<Map<String, dynamic>> ovenTickets = [];

  /// Report answers, as tests seed them.
  Map<String, dynamic> dashboard = {};
  Map<String, dynamic> pulse = {};
  Map<String, dynamic> production = {};
  Map<String, dynamic> productionItem = {};
  final Map<String, List<Map<String, dynamic>>> salesReport = {};

  /// Cobranza (M28) as the server answers it.
  Map<String, dynamic> collections = {
    'from': '2026-12-01',
    'to': '2026-12-20',
    'owedCents': 0,
    'owingCount': 0,
    'creditCents': 0,
    'collected': <Object>[],
    'aging': <Object>[],
    'debtors': <Object>[],
  };

  Map<String, dynamic> _salesTotals(List<Map<String, dynamic>> rows) {
    int sum(String k) => rows.fold(0, (a, r) => a + ((r[k] as int?) ?? 0));
    return {
      'key': 'total',
      'label': 'Total',
      'saleCount': sum('saleCount'),
      'quantity': null,
      'grossCents': sum('grossCents'),
      'discountCents': sum('discountCents'),
      'netCents': sum('netCents'),
      'cashCents': sum('cashCents'),
      'prepaidCents': sum('prepaidCents'),
      'refundCents': sum('refundCents'),
      'baseCents': null,
      'taxCents': null,
    };
  }

  /// `Customer` and `CustomerOrder` rows, as tests seed them.
  /// The list's order facts (M28), simplified: days and state only.
  Map<String, dynamic> _orderFacts(String customerId) {
    var days = 0;
    var active = false;
    var paused = false;
    for (final o in customerOrders) {
      if (o['customerId'] != customerId) continue;
      if (o['status'] == 'ACTIVE') {
        active = true;
        if (o['kind'] == 'STANDING') days |= o['weekdays'] as int;
      } else if (o['status'] == 'PAUSED') {
        paused = true;
      }
    }
    return {
      'standingWeekdays': days,
      'orderState': active ? 'ACTIVE' : (paused ? 'PAUSED' : 'NONE'),
      'pausedUntil': null,
      'nextPickup': null,
      'weeklyCents': 0,
    };
  }

  Map<String, dynamic> _customerDetail(Map<String, dynamic> c) => {
    ...c,
    'orders': [
      for (final o in customerOrders)
        if (o['customerId'] == c['id']) o,
    ],
    'entries': (c['entries'] as List?) ?? <Object>[],
  };

  final List<Map<String, dynamic>> customers = [];
  final List<Map<String, dynamic>> customerOrders = [];

  /// `OrderTicket` rows, as tests seed them.
  final List<Map<String, dynamic>> orderTickets = [];

  /// Back office stock rows, as tests seed them.
  final List<Map<String, dynamic>> stockLevels = [];
  final List<Map<String, dynamic>> stockEvents = [];
  final List<Map<String, dynamic>> waste = [];
  final List<Map<String, dynamic>> transfers = [];

  /// Count lines for Conteos (M29), as GET reports/counts lists them.
  final List<Map<String, dynamic>> countLines = [];

  /// What GET reports/counts says has stock and nobody counted.
  final List<Map<String, dynamic>> uncounted = [];
  Map<String, dynamic> stockCheck = {
    'checkedAt': null,
    'rowsChecked': 0,
    'mismatches': 0,
  };

  /// `BranchLot` rows, as tests seed them.
  final List<Map<String, dynamic>> lots = [];

  /// `ShiftDetail` rows, as tests seed them.
  final List<Map<String, dynamic>> shifts = [];

  int _seq = 0;
  int _ids = 0;

  String _id(String prefix) {
    _ids++;
    return '0192e2b0-$prefix${_ids.toRadixString(16).padLeft(2, '0')}-7000-8000-'
        '${_ids.toRadixString(16).padLeft(12, '0')}';
  }

  Map<String, dynamic> _touch(Map<String, dynamic> row) {
    row['changeSeq'] = ++_seq;
    row['updatedAt'] = DateTime.now().toUtc().toIso8601String();
    return row;
  }

  static Map<String, dynamic> _public(Map<String, dynamic> row) => Map.of(row)
    ..remove('changeSeq')
    ..remove('deletedAt');

  /// Order lines with their names; a variant this fake doesn't know (the
  /// till's own catalog in tests) keeps a placeholder name.
  List<Map<String, dynamic>> _orderLines(List lines) => [
    for (final l in lines.cast<Map>())
      <String, dynamic>{
        ...Map<String, dynamic>.from(l),
        'productName':
            _find(
              products,
              (_find(variants, l['variantId'] as String)?['productId']
                      as String?) ??
                  '',
            )?['name'] ??
            'Producto',
        'variantName': 'Pieza',
      },
  ];

  Map<String, dynamic>? _find(List<Map<String, dynamic>> list, String id) {
    for (final r in list) {
      if (r['id'] == id) return r;
    }
    return null;
  }

  Map<String, dynamic> _variantView(Map<String, dynamic> v) => {
    ..._public(v),
    'branchPrices': [
      for (final bp in branchPrices.values)
        if (bp['variantId'] == v['id'] && bp['deletedAt'] == null) _public(bp),
    ],
  };

  Map<String, dynamic> _productView(Map<String, dynamic> p) => {
    ..._public(p),
    'productionUnits': p['productionUnits'] ?? const [],
    'variants': [
      for (final v in variants)
        if (v['productId'] == p['id']) _variantView(v),
    ],
  };

  Map<String, dynamic> _ruleView(Map<String, dynamic> p) {
    final c = categories.firstWhere(
      (c) => c['id'] == p['categoryId'],
      orElse: () => {'name': ''},
    );
    return {
      'productId': p['id'],
      'categoryId': p['categoryId'],
      'categoryName': c['name'],
      'productName': p['name'],
      'isActive': p['isActive'] ?? true,
      'dayOldDiscountAfterDays': p['dayOldDiscountAfterDays'],
      'dayOldDiscountBp': p['dayOldDiscountBp'],
      'dayOldWasteAfterDays': p['dayOldWasteAfterDays'],
    };
  }

  Map<String, dynamic> _wasteOverview(Map<String, dynamic> q) {
    final from = q['from'] as String;
    final to = q['to'] as String;
    int cost(Map<String, dynamic> w) =>
        (w['quantity'] as int) * ((w['costCents'] as int?) ?? 0);
    final reasons = <String, Map<String, dynamic>>{};
    final top = <String, Map<String, dynamic>>{};
    for (final w in waste) {
      final r = reasons.putIfAbsent(
        w['reason'] as String,
        () => {'reason': w['reason'], 'units': 0, 'costCents': 0},
      );
      r['units'] += w['quantity'] as int;
      r['costCents'] += cost(w);
      final t = top.putIfAbsent(
        w['variantId'] as String,
        () => {
          'variantId': w['variantId'],
          'productId': null,
          'productName': w['productName'],
          'variantName': w['variantName'],
          'units': 0,
          'costCents': 0,
          'producedUnits': 0,
        },
      );
      t['units'] += w['quantity'] as int;
      t['costCents'] += cost(w);
    }
    final units = waste.fold<int>(0, (a, w) => a + (w['quantity'] as int));
    final uncosted = waste.where((w) => w['costCents'] == null);
    return {
      'from': from,
      'to': to,
      'totals': {
        'units': units,
        'costCents': waste.fold<int>(0, (a, w) => a + cost(w)),
        'uncostedUnits': uncosted.fold<int>(
          0,
          (a, w) => a + (w['quantity'] as int),
        ),
        'uncostedProducts': {for (final w in uncosted) w['variantId']}.length,
        'producedUnits': 0,
      },
      'previous': {'from': from, 'to': to, 'units': 0, 'costCents': 0},
      'byBranch': [
        if (units > 0)
          {'name': 'Sucursal Centro', 'units': units, 'costCents': 0},
      ],
      'byReason': reasons.values.toList(),
      'byDay': [
        {
          'date': to,
          'units': units,
          'costCents': waste.fold<int>(0, (a, w) => a + cost(w)),
          'byReason': {
            for (final r in reasons.values) r['reason']: r['costCents'],
          },
        },
      ],
      'top': top.values.toList(),
      'items': [
        for (final w in waste)
          {
            'id': w['id'],
            'occurredAt': w['occurredAt'],
            'branchName': 'Sucursal Centro',
            'staffName': 'Ana',
            'productName': w['productName'],
            'variantName': w['variantName'],
            'quantity': w['quantity'],
            'reason': w['reason'],
            'costCents': w['costCents'] == null ? null : cost(w),
          },
      ],
    };
  }

  Map<String, dynamic> _countsOverview(Map<String, dynamic> q) {
    int diff(Map<String, dynamic> l) =>
        (l['counted'] as int) - (l['expected'] as int);
    final lines = [
      for (final l in countLines) {...l, 'difference': diff(l)},
    ];
    final short = lines.where((l) => diff(l) < 0);
    final over = lines.where((l) => diff(l) > 0);
    return {
      'from': q['from'],
      'to': q['to'],
      'totals': {
        'counts': {for (final l in lines) l['countId']}.length,
        'lines': lines.length,
        'exact': lines.length - short.length - over.length,
        'short': short.length,
        'over': over.length,
        'shortUnits': short.fold<int>(0, (a, l) => a + diff(l)),
        'overUnits': over.fold<int>(0, (a, l) => a + diff(l)),
        'netUnits': lines.fold<int>(0, (a, l) => a + diff(l)),
        'netCostCents': lines.fold<int>(
          0,
          (a, l) => a + ((l['costCents'] as int?) ?? 0),
        ),
      },
      'lines': lines,
      'repeat': <Object>[],
      'uncounted': uncounted,
    };
  }

  Map<String, dynamic> _costView(Map<String, dynamic> v) {
    final p = products.firstWhere((p) => p['id'] == v['productId']);
    return {
      'variantId': v['id'],
      'productName': p['name'],
      'variantName': v['name'],
      'categoryName': _ruleView(p)['categoryName'],
      'priceCents': v['priceCents'],
      'costCents': v['costCents'],
    };
  }

  /// SKU or barcode already used by another variant, as a 409.
  FakeReply? _uniqueClash(Map<String, dynamic> body, {String? exceptId}) {
    for (final field in ['sku', 'barcode']) {
      final value = body[field];
      if (value == null) continue;
      if (variants.any((v) => v[field] == value && v['id'] != exceptId)) {
        return _err(409, 'CONFLICT', '$field already in use', {'field': field});
      }
    }
    return null;
  }

  FakeReply? _dayOldError(Map<String, dynamic> p) {
    final days = p['dayOldDiscountAfterDays'];
    final bp = p['dayOldDiscountBp'];
    final waste = p['dayOldWasteAfterDays'];
    if ((days == null) != (bp == null)) {
      return _err(
        400,
        'VALIDATION_FAILED',
        'Day-old discount days and percentage go together',
      );
    }
    if (days is int && waste is int && waste <= days) {
      return _err(
        400,
        'VALIDATION_FAILED',
        'Waste days must be greater than discount days',
      );
    }
    return null;
  }

  FakeReply? _taxKindError(Map<String, dynamic> p) {
    final iva = _find(taxRates, p['ivaRateId'] as String? ?? '');
    if (iva == null || iva['kind'] != 'IVA') {
      return _err(400, 'VALIDATION_FAILED', 'ivaRateId must be an IVA rate');
    }
    final iepsId = p['iepsRateId'] as String?;
    if (iepsId != null && _find(taxRates, iepsId)?['kind'] != 'IEPS') {
      return _err(400, 'VALIDATION_FAILED', 'iepsRateId must be an IEPS rate');
    }
    return null;
  }

  Map<String, dynamic> _newVariant(String productId, Map<String, dynamic> b) =>
      _touch({
        'id': _id('7c'),
        'productId': productId,
        'name': b['name'],
        'photoId': b['photoId'],
        'sku': b['sku'],
        'barcode': b['barcode'],
        'priceCents': b['priceCents'],
        'sortOrder': b['sortOrder'] ?? 0,
        'isActive': true,
      });

  static const _productFields = [
    'categoryId',
    'name',
    'description',
    'unit',
    'photoId',
    'optionKind',
    'ivaRateId',
    'iepsRateId',
    'dayOldDiscountAfterDays',
    'dayOldDiscountBp',
    'dayOldWasteAfterDays',
    'productionUnits',
    'sortOrder',
    'isActive',
  ];

  /// Handles a catalog or sync request, or returns null when it is not one.
  FakeReply? handle(
    String method,
    String path,
    Map<String, dynamic> query,
    Object? data,
  ) {
    // A round trip through JSON, as on the wire: generated models put
    // nested objects (such as VariantCreate) in their toJson maps.
    final body = data is Map
        ? jsonDecode(jsonEncode(data)) as Map<String, dynamic>
        : <String, dynamic>{};
    final seg = path.split('?').first.split('/v1/').last.split('/');
    final includeInactive = query['includeInactive']?.toString() == 'true';
    bool visible(Map<String, dynamic> r) =>
        includeInactive || r['isActive'] == true;

    switch ((method, seg)) {
      case ('GET', ['tax-rates']):
        return _ok([for (final t in taxRates) _public(t)]);
      case ('POST', ['tax-rates']):
        final t = _touch({
          'id': _id('7a'),
          'kind': body['kind'],
          'name': body['name'],
          'rateBp': body['rateBp'],
          'isActive': true,
        });
        taxRates.add(t);
        return _ok(_public(t), 201);
      case ('PATCH', ['tax-rates', final id]):
        final t = _find(taxRates, id);
        if (t == null) return _err(404, 'NOT_FOUND', 'Tax rate not found');
        final inUse = products.any(
          (p) => p['ivaRateId'] == id || p['iepsRateId'] == id,
        );
        if (body['isActive'] == false && inUse) {
          return _err(409, 'CONFLICT', 'Tax rate is in use');
        }
        for (final k in ['name', 'isActive']) {
          if (body.containsKey(k)) t[k] = body[k];
        }
        return _ok(_public(_touch(t)));

      case ('GET', ['categories']):
        final list = categories.where(visible).toList()
          ..sort(
            (a, b) => (a['sortOrder'] as int).compareTo(b['sortOrder'] as int),
          );
        return _ok([for (final c in list) _public(c)]);
      case ('POST', ['categories']):
        if (categories.any(
          (c) => c['isActive'] == true && c['name'] == body['name'],
        )) {
          return _err(409, 'CONFLICT', 'Category name in use', {
            'field': 'name',
          });
        }
        final c = _touch({
          'id': _id('7b'),
          'name': body['name'],
          'color': body['color'],
          'sortOrder': body['sortOrder'] ?? categories.length,
          'isActive': true,
        });
        categories.add(c);
        return _ok(_public(c), 201);
      case ('PATCH', ['categories', final id]):
        final c = _find(categories, id);
        if (c == null) return _err(404, 'NOT_FOUND', 'Category not found');
        for (final k in ['name', 'color', 'sortOrder', 'isActive']) {
          if (body.containsKey(k)) c[k] = body[k];
        }
        return _ok(_public(_touch(c)));

      case ('GET', ['products']):
        final q = (query['q']?.toString() ?? '').toLowerCase();
        final cat = query['categoryId']?.toString();
        bool matches(Map<String, dynamic> p) {
          if (q.isEmpty) return true;
          if ((p['name'] as String).toLowerCase().contains(q)) return true;
          return variants.any(
            (v) =>
                v['productId'] == p['id'] &&
                [
                  v['name'],
                  v['sku'],
                  v['barcode'],
                ].any((s) => s is String && s.toLowerCase().contains(q)),
          );
        }

        final list = [
          for (final p in products)
            if (visible(p) &&
                (cat == null || p['categoryId'] == cat) &&
                matches(p))
              _productView(p),
        ];
        final start = int.tryParse(query['cursor']?.toString() ?? '') ?? 0;
        final limit = int.tryParse(query['limit']?.toString() ?? '') ?? 50;
        final end = (start + limit).clamp(0, list.length);
        return _ok({
          'items': list.sublist(start.clamp(0, list.length), end),
          'nextCursor': end < list.length ? '$end' : null,
        });
      case ('POST', ['products']):
        final error = _taxKindError(body) ?? _dayOldError(body);
        if (error != null) return error;
        final vs = [
          for (final v in body['variants'] as List? ?? const [])
            Map<String, dynamic>.from(v as Map),
        ];
        for (final v in vs) {
          final clash = _uniqueClash(v);
          if (clash != null) return clash;
        }
        final p = _touch({
          'id': _id('7d'),
          for (final k in _productFields) k: body[k],
          'sortOrder': body['sortOrder'] ?? 0,
          'isActive': true,
        });
        products.add(p);
        for (final v in vs) {
          variants.add(_newVariant(p['id'] as String, v));
        }
        return _ok(_productView(p), 201);
      case ('GET', ['products', final id]):
        final p = _find(products, id);
        if (p == null) return _err(404, 'NOT_FOUND', 'Product not found');
        return _ok(_productView(p));
      case ('GET', ['day-old-rules', 'overview']):
        final prices = <String, int>{};
        for (final v in variants) {
          if (v['isActive'] == false) continue;
          final id = v['productId'] as String;
          final c = v['priceCents'] as int;
          if (prices[id] == null || c < prices[id]!) prices[id] = c;
        }
        return _ok({
          'date': '2026-12-21',
          'prices': [
            for (final e in prices.entries)
              {'productId': e.key, 'priceCents': e.value},
          ],
          'branches': dayOldBranches,
          'recoveredCents': 124000,
          'recoveredUnits': 96,
        });
      case ('GET', ['day-old-rules']):
        return _ok({
          'items': [for (final p in products) _ruleView(p)],
        });
      case ('PUT', ['day-old-rules']):
        final b = body as Map;
        final ids = (b['productIds'] as List).cast<String>();
        final rule = {
          for (final k in [
            'dayOldDiscountAfterDays',
            'dayOldDiscountBp',
            'dayOldWasteAfterDays',
          ])
            k: b[k],
        };
        final error = _dayOldError(rule);
        if (error != null) return error;
        final touched = [
          for (final p in products)
            if (ids.contains(p['id'])) p,
        ];
        if (touched.length != ids.length) {
          return _err(404, 'NOT_FOUND', 'Product not found');
        }
        for (final p in touched) {
          _touch(p..addAll(rule));
        }
        return _ok({
          'items': [for (final p in touched) _ruleView(p)],
        });
      case ('GET', ['costs']):
        return _ok({
          'items': [
            for (final v in variants)
              if (v['isActive'] != false) _costView(v),
          ],
        });
      case ('PUT', ['costs', final id]):
        final v = _find(variants, id);
        if (v == null) return _err(404, 'NOT_FOUND', 'Variant not found');
        v['costCents'] = (body as Map)['costCents'];
        return _ok(_costView(v));
      case ('PATCH', ['products', final id]):
        final p = _find(products, id);
        if (p == null) return _err(404, 'NOT_FOUND', 'Product not found');
        final next = {
          ...p,
          for (final k in _productFields)
            if (body.containsKey(k)) k: body[k],
        };
        final error = _taxKindError(next) ?? _dayOldError(next);
        if (error != null) return error;
        p.addAll(next);
        return _ok(_productView(_touch(p)));
      case ('POST', ['products', final id, 'variants']):
        final p = _find(products, id);
        if (p == null) return _err(404, 'NOT_FOUND', 'Product not found');
        final clash = _uniqueClash(body);
        if (clash != null) return clash;
        final v = _newVariant(id, body);
        variants.add(v);
        return _ok(_variantView(v), 201);
      case ('PATCH', ['variants', final id]):
        final v = _find(variants, id);
        if (v == null) return _err(404, 'NOT_FOUND', 'Variant not found');
        final clash = _uniqueClash(body, exceptId: id);
        if (clash != null) return clash;
        if (body['isActive'] == false) {
          final others = variants.where(
            (o) =>
                o['productId'] == v['productId'] &&
                o['id'] != id &&
                o['isActive'] == true,
          );
          if (others.isEmpty) {
            return _err(409, 'CONFLICT', 'A product needs an active variant');
          }
        }
        for (final k in [
          'name',
          'photoId',
          'sku',
          'barcode',
          'priceCents',
          'costCents',
          'unitsPerTray',
          'sortOrder',
          'isActive',
        ]) {
          if (body.containsKey(k)) v[k] = body[k];
        }
        return _ok(_variantView(_touch(v)));
      case ('PUT', ['variants', final id, 'branch-prices', final branchId]):
        if (_find(variants, id) == null || !branchIds.contains(branchId)) {
          return _err(404, 'NOT_FOUND', 'Variant or branch not found');
        }
        final bp = _touch({
          'variantId': id,
          'branchId': branchId,
          'priceCents': body['priceCents'],
          'deletedAt': null,
        });
        branchPrices['$id|$branchId'] = bp;
        return _ok(_public(bp));
      case ('DELETE', ['variants', final id, 'branch-prices', final branchId]):
        final bp = branchPrices['$id|$branchId'];
        if (bp == null || bp['deletedAt'] != null) {
          return _err(404, 'NOT_FOUND', 'Branch price not found');
        }
        bp['deletedAt'] = DateTime.now().toUtc().toIso8601String();
        _touch(bp);
        return _ok(null, 204);

      case ('POST', ['photos']):
        final id = _id('7e');
        photoIds.add(id);
        return _ok({'id': id, 'width': 800, 'height': 800, 'bytes': 1024}, 201);

      case ('GET', ['oven', 'board']):
        return _ok({
          'generatedAt': DateTime.now().toUtc().toIso8601String(),
          'today': DateTime.now().toIso8601String().substring(0, 10),
          'enabled': ovenEnabled,
          'rules': ovenRules,
          'tickets': ovenTickets,
        });
      case ('GET', ['oven', 'fees']):
        return _ok({
          'items': ovenRules,
          'branches': [
            for (final (i, id) in branchIds.indexed)
              {
                'branchId': id,
                'name': 'Sucursal ${i + 1}',
                'enabled': ovenEnabled,
              },
          ],
        });
      case ('POST', ['oven', 'fees']):
        final r = {
          'id': _id('0f'),
          'isActive': true,
          'sortOrder': 0,
          'variantId': _id('0e'),
          'productName': 'Servicio de horno',
          'ivaBp': 1600,
          'iepsRateId': null,
          'iepsBp': 0,
          ...Map<String, dynamic>.from(body as Map),
        };
        r['variantName'] = r['name'];
        ovenRules.add(r);
        return _ok(r, 201);
      case ('PATCH', ['oven', 'fees', final id]):
        final r = ovenRules.firstWhere((x) => x['id'] == id);
        r.addAll(Map<String, dynamic>.from(body as Map));
        return _ok(r);
      case ('PUT', ['oven', 'branches', final id]):
        ovenEnabled = (body as Map)['enabled'] as bool;
        return _ok({'branchId': id, 'enabled': ovenEnabled});
      case ('GET', ['reports', 'dashboard']):
        return _ok(dashboard);
      case ('GET', ['reports', 'pulse']):
        return _ok(pulse);
      case ('GET', ['reports', 'production']):
        return _ok(production);
      case ('GET', ['reports', 'production', 'item']):
        return _ok({...productionItem, 'variantId': query['variantId']});
      case ('GET', ['reports', 'waste']):
        return _ok(_wasteOverview(query));
      case ('GET', ['reports', 'counts']):
        return _ok(_countsOverview(query));
      case ('GET', ['costs', 'overview']):
        return _ok({
          'items': [
            for (final v in variants)
              if (v['isActive'] != false)
                {..._costView(v), 'costUpdatedAt': null, 'soldUnits30': 0},
          ],
        });
      case ('GET', ['reports', 'collections']):
        return _ok(collections);
      case ('GET', ['reports', 'sales']):
        final group = query['groupBy']?.toString() ?? 'day';
        final rows =
            salesReport[group] ??
            (group == 'day'
                ? _salesByDay(
                    query['from']?.toString(),
                    query['to']?.toString(),
                  )
                : const <Map<String, dynamic>>[]);
        return _ok({
          'from': query['from'],
          'to': query['to'],
          'groupBy': group,
          'items': rows,
          'totals': _salesTotals(rows),
        });
      case ('GET', ['customers']):
        // Like the server: accents and case don't matter (M25).
        String fold(String x) {
          const from = 'áàäâéèëêíìïîóòöôúùüûñ';
          const to = 'aaaaeeeeiiiioooouuuun';
          final low = x.toLowerCase();
          return String.fromCharCodes([
            for (final r in low.runes)
              from.contains(String.fromCharCode(r))
                  ? to.codeUnitAt(from.indexOf(String.fromCharCode(r)))
                  : r,
          ]);
        }
        final q = fold(query['q']?.toString() ?? '');
        return _ok({
          'items': [
            for (final c in customers)
              if (q.isEmpty ||
                  fold(c['name'] as String).contains(q) ||
                  ((c['phone'] as String?) ?? '').contains(q))
                {..._orderFacts(c['id'] as String), ...c},
          ],
        });
      case ('GET', ['customers', 'summary']):
        final owing = [
          for (final c in customers)
            if ((c['balanceCents'] as int) < 0) c['balanceCents'] as int,
        ];
        final standing = [
          for (final o in customerOrders)
            if (o['status'] == 'ACTIVE' && o['kind'] == 'STANDING') o,
        ];
        return _ok({
          'today': '2026-12-19',
          'customers': customers.length,
          'owingCustomers': owing.length,
          'owedCents': -owing.fold(0, (a, b) => a + b),
          'standingCustomers': {for (final o in standing) o['customerId']}
              .length,
          'weeklyCents': 0,
          'todayOrders': 0,
          'todayPickedUp': 0,
        });
      case ('POST', ['customers', final id, 'payments']):
        final c = customers.where((x) => x['id'] == id).firstOrNull;
        if (c == null) return _err(404, 'NOT_FOUND', 'Customer not found');
        final b = Map<String, dynamic>.from(body as Map);
        c['balanceCents'] =
            (c['balanceCents'] as int) + (b['amountCents'] as int);
        final entries = (c['entries'] as List?) ?? <Object>[];
        c['entries'] = [
          {
            'id': _id('e0'),
            'kind': 'PAYMENT',
            'amountCents': b['amountCents'],
            'ticketId': null,
            'method': b['method'],
            'note': b['note'],
            'occurredAt': DateTime.now().toUtc().toIso8601String(),
          },
          ...entries,
        ];
        return _ok(_customerDetail(c), 201);
      case ('PATCH', ['customers', final id]):
        final c = customers.where((x) => x['id'] == id).firstOrNull;
        if (c == null) return _err(404, 'NOT_FOUND', 'Customer not found');
        c.addAll(Map<String, dynamic>.from(body as Map));
        for (final o in customerOrders) {
          if (o['customerId'] == id) o['customerName'] = c['name'];
        }
        return _ok(c);
      case ('GET', ['orders', final id])
          when id != 'tickets' && id != 'till-data':
        final o = customerOrders.where((x) => x['id'] == id).firstOrNull;
        if (o == null) return _err(404, 'NOT_FOUND', 'Order not found');
        return _ok(o);
      case ('POST', ['orders', final id, 'skips']):
        final o = customerOrders.where((x) => x['id'] == id).firstOrNull;
        if (o == null) return _err(404, 'NOT_FOUND', 'Order not found');
        final skips = [
          ...(o['skips'] as List? ?? const []),
          (body as Map)['date'],
        ];
        o['skips'] = skips;
        return _ok(o);
      case ('DELETE', ['orders', final id, 'skips', final date]):
        final o = customerOrders.where((x) => x['id'] == id).firstOrNull;
        if (o == null) return _err(404, 'NOT_FOUND', 'Order not found');
        o['skips'] = [
          for (final d in (o['skips'] as List? ?? const []))
            if (d != date) d,
        ];
        return _ok(o);
      case ('POST', ['orders', final id, 'pause']):
        final o = customerOrders.where((x) => x['id'] == id).firstOrNull;
        if (o == null) return _err(404, 'NOT_FOUND', 'Order not found');
        final b = Map<String, dynamic>.from(body as Map);
        o.addAll({
          'status': 'PAUSED',
          'pausedFrom': b['from'],
          'pausedUntil': b['until'],
        });
        return _ok(o);
      case ('POST', ['orders', final id, 'resume']):
        final o = customerOrders.where((x) => x['id'] == id).firstOrNull;
        if (o == null) return _err(404, 'NOT_FOUND', 'Order not found');
        o.addAll({'status': 'ACTIVE', 'pausedFrom': null, 'pausedUntil': null});
        return _ok(o);
      case ('POST', ['orders', final id, 'end']):
        final o = customerOrders.where((x) => x['id'] == id).firstOrNull;
        if (o == null) return _err(404, 'NOT_FOUND', 'Order not found');
        o['status'] = 'ENDED';
        final reason = body['reason'];
        if (reason != null) {
          o['endReason'] = reason;
        }
        o['endReason'] = body['reason'];
        return _ok(o);
      case ('PUT', ['orders', final id]):
        final o = customerOrders.where((x) => x['id'] == id).firstOrNull;
        if (o == null) return _err(404, 'NOT_FOUND', 'Order not found');
        final b = Map<String, dynamic>.from(body as Map);
        o.addAll({...b, 'lines': _orderLines(b['lines'] as List)});
        return _ok(o);
      case ('POST', ['customers']):
        final c = {
          'id': _id('c0'),
          'name': (body as Map)['name'],
          'phone': body['phone'],
          'rfc': body['rfc'],
          'notes': body['notes'],
          'isActive': true,
          'balanceCents': 0,
        };
        customers.add(c);
        return _ok(c, 201);
      case ('GET', ['customers', final id]):
        final c = customers.where((x) => x['id'] == id).firstOrNull;
        if (c == null) return _err(404, 'NOT_FOUND', 'Customer not found');
        return _ok(_customerDetail(c));
      case ('POST', ['orders']):
        final b = Map<String, dynamic>.from(body as Map);
        final c = customers.firstWhere((x) => x['id'] == b['customerId']);
        final o = {
          'id': _id('0d'),
          'customerName': c['name'],
          'endDate': null,
          'status': 'ACTIVE',
          'pausedFrom': null,
          'pausedUntil': null,
          'note': null,
          'skips': <Object>[],
          ...b,
          'lines': _orderLines(b['lines'] as List),
        };
        customerOrders.add(o);
        return _ok(o, 201);
      case ('POST', ['orders', final id, final action]):
        final o = customerOrders.firstWhere((x) => x['id'] == id);
        switch (action) {
          case 'pause':
            o['status'] = 'PAUSED';
            o['pausedFrom'] = (body as Map)['from'];
          case 'resume':
            o['status'] = 'ACTIVE';
            o['pausedFrom'] = null;
          case 'end':
            o['status'] = 'ENDED';
          case 'skips':
            (o['skips'] as List).add((body as Map)['date']);
        }
        return _ok(o);
      case ('GET', ['orders', 'till-data']):
        return _ok({
          'generatedAt': DateTime.now().toUtc().toIso8601String(),
          'customers': customers,
          'orders': [
            for (final o in customerOrders)
              if (o['status'] != 'ENDED') o,
          ],
        });
      case ('GET', ['orders', 'tickets']):
        return _ok({
          'generatedAt': DateTime.now().toUtc().toIso8601String(),
          'today': DateTime.now().toIso8601String().substring(0, 10),
          'items': orderTickets,
        });
      case ('GET', ['stock', 'levels']):
        return _ok({'items': stockLevels});
      case ('GET', ['stock', 'checks', 'latest']):
        return _ok(stockCheck);
      case ('GET', ['stock', 'events']):
        return _ok({
          'items': [
            for (final e in stockEvents)
              if ((query['variantId'] == null ||
                      e['variantId'] == null ||
                      e['variantId'] == query['variantId'].toString()) &&
                  (query['kind'] == null ||
                      e['kind'] == query['kind'].toString()))
                e,
          ],
          'nextCursor': null,
        });
      case ('GET', ['stock', 'summary']):
        final reasons = <String, Map<String, int>>{};
        var wasted = 0;
        var cost = 0;
        for (final w in waste) {
          final q = w['quantity'] as int;
          final c = q * ((w['costCents'] as int?) ?? 0);
          wasted += q;
          cost += c;
          final r = reasons[w['reason'] as String] ??= {
            'units': 0,
            'costCents': 0,
          };
          r['units'] = r['units']! + q;
          r['costCents'] = r['costCents']! + c;
        }
        final now = DateTime.now().toUtc();
        return _ok({
          'from': now.subtract(const Duration(days: 7)).toIso8601String(),
          'to': now.toIso8601String(),
          'producedUnits': stockEvents
              .where((e) => e['kind'] == 'PRODUCTION')
              .fold<int>(0, (a, e) => a + (e['quantity'] as int)),
          'soldUnits': -stockEvents
              .where((e) => e['kind'] == 'SALE')
              .fold<int>(0, (a, e) => a + (e['quantity'] as int)),
          'wastedUnits': wasted,
          'wasteCostCents': cost,
          'wasteByReason': [
            for (final e in reasons.entries) {'reason': e.key, ...e.value},
          ],
          'topWaste': <Object>[],
          'stockValueCents': 0,
          'uncostedVariants': 0,
        });
      case ('GET', ['stock', 'waste']):
        return _ok({
          'items': waste,
          'nextCursor': null,
          'totalCostCents': waste.fold<int>(
            0,
            (a, w) =>
                a + (w['quantity'] as int) * ((w['costCents'] as int?) ?? 0),
          ),
        });
      case ('GET', ['stock', 'transfers']):
        return _ok({'items': transfers, 'nextCursor': null});
      case ('POST', ['stock', 'transfers', final id, 'receive']):
        final t = transfers.firstWhere((x) => x['id'] == id);
        final given = ((body as Map)['lines'] as List).cast<Map>();
        var flagged = false;
        for (final (i, l) in (t['lines'] as List).cast<Map>().indexed) {
          l['quantityReceived'] = given[i]['quantityReceived'];
          if (l['quantityReceived'] != l['quantitySent']) flagged = true;
        }
        t
          ..['status'] = 'RECEIVED'
          ..['receivedAt'] = DateTime.now().toUtc().toIso8601String()
          ..['receivedByStaffId'] = t['sentByStaffId']
          ..['flagged'] = flagged;
        return _ok(t);
      case ('GET', ['stock', 'lots']):
        return _ok({
          'generatedAt': DateTime.now().toUtc().toIso8601String(),
          'lots': lots,
          'shortages': <Object>[],
        });
      case ('GET', ['shifts']):
        final flagged = query['flagged']?.toString() == 'true';
        final status = query['status']?.toString();
        final review = query['review']?.toString();
        return _ok({
          'items': [
            for (final s in shifts)
              if ((!flagged || s['flagged'] == true) &&
                  (status == null || s['status'] == status) &&
                  (review == null ||
                      (review == 'pending'
                          ? s['needsReview'] == true
                          : s['reviewedAt'] != null)))
                s,
          ],
          'nextCursor': null,
        });
      case ('POST', ['shifts', final id, 'review']):
        final shift = shifts.where((s) => s['id'] == id).firstOrNull;
        if (shift == null) return _err(404, 'NOT_FOUND', 'Shift not found');
        if (shift['reviewedAt'] != null) {
          return _err(409, 'ALREADY_REVIEWED', 'Already reviewed');
        }
        final b = body as Map;
        final note = (b['note'] as String?)?.trim() ?? '';
        final variance = (shift['varianceCents'] as int? ?? 0).abs();
        if (variance > (shift['toleranceCents'] as int? ?? 5000) &&
            note.isEmpty) {
          return _err(400, 'VALIDATION_FAILED', 'A note is required');
        }
        shift
          ..['reviewedAt'] = DateTime.now().toUtc().toIso8601String()
          ..['reviewedByName'] = 'Gerente'
          ..['reviewReason'] = b['reason']
          ..['chargedToStaff'] = b['chargeToStaff'] ?? false
          ..['needsReview'] = false;
        if (note.isNotEmpty) {
          (shift['notes'] as List).add({
            'staffId': shift['openedByStaffId'],
            'note': note,
            'createdAt': DateTime.now().toUtc().toIso8601String(),
          });
        }
        return _ok(shift);
      case ('GET', ['shifts', final id]):
        final shift = shifts.where((s) => s['id'] == id).firstOrNull;
        if (shift == null) return _err(404, 'NOT_FOUND', 'Shift not found');
        return _ok(shift);
      case ('POST', ['shifts', final id, 'notes']):
        final shift = shifts.where((s) => s['id'] == id).firstOrNull;
        if (shift == null) return _err(404, 'NOT_FOUND', 'Shift not found');
        (shift['notes'] as List).add({
          'staffId': shift['openedByStaffId'],
          'note': (body as Map)['note'],
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        });
        return _ok(shift);

      case ('GET', ['sales']):
        return _ok(_listSales(query));
      case ('GET', ['sales', 'export']):
        // The demo has no spreadsheet writer: a CSV with the same columns.
        final rows =
            (_listSales({...query, 'limit': '100000'})['items'] as List)
                .cast<Map<String, dynamic>>();
        String pesos(Object? c) => ((c as int? ?? 0) / 100).toStringAsFixed(2);
        final text = [
          'Folio,Fecha,Total,Devuelto,Estado',
          for (final r in rows)
            '${r['folio']},${r['occurredAt']},${pesos(r['totalCents'])},'
                '${pesos(r['refundedCents'])},${r['status']}',
        ].join('\n');
        return _ok(utf8.encode('\uFEFF$text\n'));
      case ('GET', ['sales', 'lookup']):
        final folio = query['folio']?.toString();
        final sale = sales.where((x) => x['folio'] == folio).firstOrNull;
        if (sale == null) return _err(404, 'NOT_FOUND', 'Sale not found');
        return _ok(saleView(sale));
      case ('GET', ['sales', final saleId]):
        final sale = sales.where((x) => x['id'] == saleId).firstOrNull;
        if (sale == null) return _err(404, 'NOT_FOUND', 'Sale not found');
        return _ok(saleView(sale));

      case ('GET', ['sync', 'catalog']):
        return _ok(_pull(query));
      case ('POST', ['sync', 'push']):
        return _ok(_push(body));
      case ('GET', ['sync', 'quarantine']):
        final status = query['status']?.toString() ?? 'OPEN';
        return _ok({
          'items': [
            for (final q in quarantine.reversed)
              if (status == 'ALL' ||
                  (status == 'OPEN') == (q['resolvedAt'] == null))
                q,
          ],
          'nextCursor': null,
        });
      case ('POST', ['sync', 'quarantine', final id, 'resolve']):
        final q = quarantine.where((e) => e['recordId'] == id).firstOrNull;
        if (q == null) return _err(404, 'NOT_FOUND', 'Record not found');
        if (q['resolvedAt'] != null) {
          return _err(409, 'CONFLICT', 'Already resolved');
        }
        q['resolvedAt'] = DateTime.now().toUtc().toIso8601String();
        q['resolvedByStaffId'] = null;
        q['resolutionNote'] = body['note'];
        return _ok(q);
    }
    return null;
  }

  Map<String, dynamic> _pull(Map<String, dynamic> query) {
    final since = int.tryParse(query['since']?.toString() ?? '') ?? 0;
    final limit = int.tryParse(query['limit']?.toString() ?? '') ?? 500;
    final rows = <(int, String, Map<String, dynamic>)>[
      for (final t in taxRates) (t['changeSeq'] as int, 'taxRates', _public(t)),
      for (final c in categories)
        (c['changeSeq'] as int, 'categories', _public(c)),
      for (final p in products)
        (
          p['changeSeq'] as int,
          'products',
          _public(p)
            ..remove('description')
            ..remove('updatedAt'),
        ),
      for (final v in variants)
        (v['changeSeq'] as int, 'variants', _public(v)..remove('updatedAt')),
      for (final bp in branchPrices.values)
        if (bp['branchId'] == deviceBranchId)
          (
            bp['changeSeq'] as int,
            'branchPrices',
            {
              'variantId': bp['variantId'],
              'priceCents': bp['deletedAt'] == null ? bp['priceCents'] : null,
              'removed': bp['deletedAt'] != null,
            },
          ),
    ].where((r) => r.$1 > since).toList()..sort((a, b) => a.$1.compareTo(b.$1));
    final taken = rows.take(limit).toList();
    return {
      'nextSince': taken.isEmpty ? since : taken.last.$1,
      'hasMore': rows.length > limit,
      'serverTime': DateTime.now().toUtc().toIso8601String(),
      for (final list in [
        'taxRates',
        'categories',
        'products',
        'variants',
        'branchPrices',
      ])
        list: [
          for (final r in taken)
            if (r.$2 == list) r.$3,
        ],
    };
  }

  /// Sales newest first, filtered like the server: `from` inclusive, `to`
  /// exclusive, exact folio and branch; `cursor` is the offset as text.
  Map<String, dynamic> _listSales(Map<String, dynamic> query) {
    final from = DateTime.tryParse(query['from']?.toString() ?? '');
    final to = DateTime.tryParse(query['to']?.toString() ?? '');
    final branch = query['branchId']?.toString();
    final folio = query['folio']?.toString();
    final text = query['q']?.toString().toLowerCase();
    final group = query['statusGroup']?.toString();
    final limit = int.tryParse(query['limit']?.toString() ?? '') ?? 50;
    final offset = int.tryParse(query['cursor']?.toString() ?? '') ?? 0;
    bool found(Map<String, dynamic> s) =>
        text == null ||
        (s['folio'] as String).toLowerCase().contains(text) ||
        (s['lines'] as List).any(
          (l) => (l['productName'] as String).toLowerCase().contains(text),
        );
    String groupOf(Map<String, dynamic> s) => switch (s['status']) {
      'PARTIALLY_REFUNDED' || 'REFUNDED' => 'refunded',
      'VOIDED' => 'voided',
      _ => 'completed',
    };
    final filtered =
        [
          for (final s in sales.map(saleView))
            if ((branch == null || s['branchId'] == branch) &&
                (folio == null || s['folio'] == folio) &&
                found(s) &&
                (from == null ||
                    !DateTime.parse(s['occurredAt'] as String)
                        .isBefore(from)) &&
                (to == null ||
                    DateTime.parse(s['occurredAt'] as String).isBefore(to)))
              s,
        ]..sort(
          (a, b) =>
              (b['occurredAt'] as String).compareTo(a['occurredAt'] as String),
        );
    final matches = [
      for (final s in filtered)
        if (group == null || groupOf(s) == group) s,
    ];
    final page = matches.skip(offset).take(limit).toList();
    final next = offset + page.length;
    int count(String g) => filtered.where((s) => groupOf(s) == g).length;
    return {
      'counts': offset > 0
          ? null
          : {
              'all': filtered.length,
              'completed': count('completed'),
              'refunded': count('refunded'),
              'voided': count('voided'),
            },
      'items': [
        for (final s in page)
          {...s}
            ..remove('folioNumber')
            ..remove('shiftId')
            ..remove('receivedAt')
            ..remove('lines')
            ..remove('discounts')
            ..remove('taxes')
            ..remove('payments')
            ..remove('voidedLines')
            ..remove('refunds'),
      ],
      'nextCursor': next < matches.length ? next.toString() : null,
    };
  }

  /// A stored `sale.completed` payload as the contract's `Sale`.
  Map<String, dynamic> saleView(Map<String, dynamic> p) {
    final lines = [
      for (final l in (p['lines'] as List).cast<Map>())
        {
          ...Map<String, dynamic>.from(l)..remove('discount'),
          'dayOld': l['dayOld'] ?? false,
          'fullPriceCents': l['fullPriceCents'] ?? l['unitPriceCents'],
          'refundedQuantity': l['refundedQuantity'] ?? 0,
          'refundedCents': l['refundedCents'] ?? 0,
        },
    ];
    return {
      'id': p['id'],
      'folio': p['folio'],
      'folioNumber': p['folioNumber'],
      'branchId': p['branchId'] ?? deviceBranchId,
      'deviceId': p['deviceId'] ?? 'fake-other-till',
      'cashierStaffId': p['cashierStaffId'],
      'cashierName': p['cashierName'] ?? 'Ana (Cajera)',
      'occurredAt': p['occurredAt'],
      'receivedAt': p['occurredAt'],
      'status': p['status'] ?? 'COMPLETED',
      'lineCount': lines.length,
      'grossCents': p['grossCents'],
      'discountCents': p['discountCents'],
      'totalCents': p['totalCents'],
      'refundedCents': p['refundedCents'] ?? 0,
      'shiftId': null,
      'lines': lines,
      'discounts': p['discounts'] ?? <Object>[],
      'taxes': p['taxes'] ?? <Object>[],
      'payments': p['payments'],
      'voidedLines': p['voidedLines'] ?? <Object>[],
      'refunds': p['refunds'] ?? <Object>[],
      'itemsPreview': [
        for (final l in lines.take(3))
          {
            'productName': l['productName'],
            'variantName': l['variantName'],
            'quantity': l['quantity'],
          },
      ],
      'paymentMethods': {
        for (final pay in (p['payments'] as List? ?? const []).cast<Map>())
          pay['method'],
      }.toList(),
    };
  }

  /// Sales by day from the stored sales, for a report tests did not seed:
  /// what the Ventas figures show in the demo.
  List<Map<String, dynamic>> _salesByDay(String? from, String? to) {
    final rows = <String, Map<String, dynamic>>{};
    for (final s in sales.map(saleView)) {
      final day = (s['occurredAt'] as String).substring(0, 10);
      if (from != null && day.compareTo(from) < 0) continue;
      if (to != null && day.compareTo(to) > 0) continue;
      final r = rows.putIfAbsent(
        day,
        () => {
          'key': day,
          'label': day,
          'saleCount': 0,
          'quantity': null,
          'grossCents': 0,
          'discountCents': 0,
          'netCents': 0,
          'cashCents': 0,
          'prepaidCents': 0,
          'refundCents': 0,
          'baseCents': null,
          'taxCents': null,
        },
      );
      r['saleCount'] = (r['saleCount'] as int) + 1;
      for (final (k, v) in [
        ('grossCents', s['grossCents']),
        ('discountCents', s['discountCents']),
        ('netCents', s['totalCents']),
        ('cashCents', s['totalCents']),
        ('refundCents', s['refundedCents']),
      ]) {
        r[k] = (r[k] as int) + ((v as int?) ?? 0);
      }
    }
    return rows.values.toList()
      ..sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
  }

  /// Records with an unknown type, or a payload holding a PIN, are
  /// quarantined like the server would; everything else applies once.
  /// Customers and pedidos a till took offline (M33), kept like the server
  /// would, so the demo shows them after the next pull.
  void _applyOrderRecord(String type, Map<String, dynamic> p) {
    switch (type) {
      case 'customer.created':
        customers.add({
          'id': p['customerId'],
          'name': p['name'],
          'phone': p['phone'],
          'rfc': p['rfc'],
          'notes': p['notes'],
          'isActive': true,
          'balanceCents': 0,
        });
      case 'customer.updated':
        final c = customers.where((x) => x['id'] == p['customerId']);
        for (final x in c) {
          for (final k in ['name', 'phone', 'rfc', 'notes']) {
            if (p.containsKey(k)) x[k] = p[k];
          }
        }
      case 'order.created':
        final c = customers
            .where((x) => x['id'] == p['customerId'])
            .firstOrNull;
        final o = <String, dynamic>{
          'id': p['orderId'],
          'customerId': p['customerId'],
          'customerName': c?['name'] ?? '',
          'branchId': deviceBranchId,
          'kind': p['kind'],
          'weekdays': p['weekdays'],
          'startDate': p['startDate'],
          'endDate': p['kind'] == 'ONE_OFF' ? p['startDate'] : p['endDate'],
          'pickupTime': p['pickupTime'],
          'missedRule': p['missedRule'],
          'status': 'ACTIVE',
          'pausedFrom': null,
          'pausedUntil': null,
          'note': p['note'],
          'lines': [
            for (final l in (p['lines'] as List).cast<Map>())
              {
                'variantId': l['variantId'],
                'productName': _variantNames(l['variantId'] as String).$1,
                'variantName': _variantNames(l['variantId'] as String).$2,
                'quantity': l['quantity'],
              },
          ],
          'skips': <String>[],
        };
        customerOrders.add(o);
        _ticketsFor(o, p, null);
      case 'order.changed':
        final o = customerOrders
            .where((x) => x['id'] == p['orderId'])
            .firstOrNull;
        if (o == null) return;
        String? from;
        switch (p['change']) {
          case 'SKIP':
            (o['skips'] as List).add(p['date']);
          case 'UNSKIP':
            (o['skips'] as List).remove(p['date']);
          case 'PAUSE':
            o['status'] = 'PAUSED';
            o['pausedFrom'] = (p['pause'] as Map)['from'];
            o['pausedUntil'] = (p['pause'] as Map)['until'];
          case 'RESUME':
            o['status'] = 'ACTIVE';
            o['pausedFrom'] = null;
            o['pausedUntil'] = null;
          case 'END':
            o['status'] = 'ENDED';
            o['endReason'] = p['reason'];
          case 'UPDATE':
            final u = Map<String, dynamic>.from(p['update'] as Map);
            from = u['effectiveFrom'] as String?;
            o['effectiveFrom'] = from;
            for (final k in [
              'weekdays',
              'startDate',
              'pickupTime',
              'missedRule',
              'note',
            ]) {
              o[k] = u[k];
            }
            o['lines'] = [
              for (final l in (u['lines'] as List).cast<Map>())
                {
                  'variantId': l['variantId'],
                  'productName': _variantNames(l['variantId'] as String).$1,
                  'variantName': _variantNames(l['variantId'] as String).$2,
                  'quantity': l['quantity'],
                },
            ];
        }
        _ticketsFor(o, p, from);
    }
  }

  (String, String) _variantNames(String variantId) {
    final v = variants.where((x) => x['id'] == variantId).firstOrNull;
    final pr = v == null
        ? null
        : products.where((x) => x['id'] == v['productId']).firstOrNull;
    return ((pr?['name'] as String?) ?? '', (v?['name'] as String?) ?? '');
  }

  /// The order's pending tickets as the till made them.
  void _ticketsFor(
    Map<String, dynamic> o,
    Map<String, dynamic> p,
    String? from,
  ) {
    orderTickets.removeWhere(
      (t) =>
          t['orderId'] == o['id'] &&
          t['status'] == 'PENDING' &&
          (from == null || (t['dueDate'] as String).compareTo(from) >= 0),
    );
    final lines = <Map<String, dynamic>>[];
    final sorted = [...(o['lines'] as List).cast<Map>()]
      ..sort((a, b) => (a['variantId'] as String).compareTo(b['variantId']));
    for (final l in sorted) {
      final v = variants.where((x) => x['id'] == l['variantId']).firstOrNull;
      if (v == null) continue;
      final pr = products.where((x) => x['id'] == v['productId']).firstOrNull;
      final rate = taxRates
          .where((t) => t['id'] == pr?['ivaRateId'])
          .firstOrNull;
      lines.add({
        'lineNo': lines.length + 1,
        'variantId': v['id'],
        'productName': pr?['name'] ?? '',
        'variantName': v['name'],
        'quantity': l['quantity'],
        'unitPriceCents': v['priceCents'],
        'ivaRateId': pr?['ivaRateId'] ?? '',
        'ivaBp': rate?['rateBp'] ?? 0,
        'iepsRateId': null,
        'iepsBp': 0,
      });
    }
    final total = lines.fold<int>(
      0,
      (a, l) => a + (l['unitPriceCents'] as int) * (l['quantity'] as int),
    );
    final c = customers.where((x) => x['id'] == o['customerId']).firstOrNull;
    for (final t in (p['tickets'] as List? ?? const []).cast<Map>()) {
      orderTickets.removeWhere((x) => x['id'] == t['id']);
      orderTickets.add({
        'id': t['id'],
        'orderId': o['id'],
        'branchId': deviceBranchId,
        'customerId': o['customerId'],
        'customerName': c?['name'] ?? o['customerName'],
        'customerPhone': c?['phone'],
        'balanceCents': c?['balanceCents'] ?? 0,
        'dueDate': t['dueDate'],
        'pickupTime': o['pickupTime'],
        'status': 'PENDING',
        'totalCents': total,
        'saleId': null,
        'lines': lines,
      });
    }
  }

  Map<String, dynamic> _push(Map<String, dynamic> body) {
    final results = <Map<String, dynamic>>[];
    for (final raw in body['records'] as List? ?? const []) {
      final r = Map<String, dynamic>.from(raw as Map);
      final id = r['id'] as String;
      final seen = inbox[id];
      if (seen == 'APPLIED') {
        results.add({'id': id, 'status': 'DUPLICATE'});
        continue;
      }
      if (seen is Map) {
        results.add({
          'id': id,
          'status': 'QUARANTINED',
          'errorCode': seen['errorCode'],
        });
        continue;
      }
      final payload = Map<String, dynamic>.from(r['payload'] as Map? ?? {});
      final code = !_knownTypes.contains(r['type'])
          ? 'SYNC_UNKNOWN_TYPE'
          : payload.containsKey('pin')
          ? 'SYNC_INVALID_PAYLOAD'
          : null;
      if (code == null) {
        inbox[id] = 'APPLIED';
        if (r['type'] == 'sale.completed') {
          sales.add({'id': id, 'occurredAt': r['occurredAt'], ...payload});
          final ticketId = payload['orderTicketId'];
          for (final t in orderTickets) {
            if (t['id'] == ticketId) t['status'] = 'PICKED_UP';
          }
        }
        _applyOrderRecord(r['type'] as String, payload);
        results.add({'id': id, 'status': 'APPLIED'});
        continue;
      }
      final entry = <String, dynamic>{
        'recordId': id,
        'deviceId': deviceId,
        'branchId': deviceBranchId,
        'type': r['type'],
        'occurredAt': r['occurredAt'],
        'receivedAt': DateTime.now().toUtc().toIso8601String(),
        'errorCode': code,
        'errorMessage': 'Rejected by the fake server',
        'payload': payload..remove('pin'),
        'resolvedAt': null,
        'resolvedByStaffId': null,
        'resolutionNote': null,
      };
      inbox[id] = entry;
      quarantine.add(entry);
      results.add({'id': id, 'status': 'QUARANTINED', 'errorCode': code});
    }
    return {
      'results': results,
      'serverTime': DateTime.now().toUtc().toIso8601String(),
    };
  }
}
