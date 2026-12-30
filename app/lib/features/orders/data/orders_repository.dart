import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/models/customer.dart';
import '../../../core/api/generated/models/customer_order.dart';
import '../../../core/api/generated/models/missed_rule.dart';
import '../../../core/api/generated/models/order_kind.dart';
import '../../../core/api/generated/models/order_status.dart';
import '../../../core/api/generated/models/till_order_data.dart';
import '../../../core/api/generated/orders/orders_api_client.dart';
import '../../../core/storage/local_database.dart';
import '../../sale/data/sale_repository.dart';
import '../../sale/domain/ticket.dart';
import '../../stock/domain/stock_math.dart';
import '../../till_catalog/data/till_catalog_repository.dart'
    show foldForSearch;
import '../domain/schedule.dart';

/// Another customer already has the phone (checked on this till).
class PhoneTakenException implements Exception {
  const PhoneTakenException(this.otherName);
  final String otherName;
}

/// The customer or order isn't on this till.
class OrderNotFoundException implements Exception {
  const OrderNotFoundException();
}

/// Record types this till writes for Pedidos offline (M33). Until the
/// server has them, they are applied again over every pull.
const _localOrderTypes = {
  'customer.created',
  'customer.updated',
  'order.created',
  'order.changed',
};

/// One change of Cambiar pedido (M33), as `order.changed` sends it.
sealed class OrderChangeRequest {
  const OrderChangeRequest();
  Map<String, Object?> toJson();
}

class SkipDays extends OrderChangeRequest {
  const SkipDays({this.skip = const {}, this.unskip = const {}});
  final Set<String> skip;
  final Set<String> unskip;
  @override
  Map<String, Object?> toJson() => const {};
}

class PauseOrder extends OrderChangeRequest {
  const PauseOrder({required this.from, this.until});
  final String from;
  final String? until;
  @override
  Map<String, Object?> toJson() => {
    'change': 'PAUSE',
    'pause': {'from': from, 'until': until},
  };
}

class ResumeOrder extends OrderChangeRequest {
  const ResumeOrder();
  @override
  Map<String, Object?> toJson() => {'change': 'RESUME'};
}

class EndOrder extends OrderChangeRequest {
  const EndOrder(this.reason);
  final String? reason;
  @override
  Map<String, Object?> toJson() => {
    'change': 'END',
    if (reason != null) 'reason': reason,
  };
}

/// The order's fields from a day on (Cambiar pedido › Cambiar piezas).
class UpdateOrder extends OrderChangeRequest {
  const UpdateOrder({
    required this.weekdays,
    required this.startDate,
    required this.endDate,
    required this.pickupTime,
    required this.missedRule,
    required this.note,
    required this.lines,
    required this.effectiveFrom,
  });
  final int weekdays;
  final String startDate;
  final String? endDate;
  final String pickupTime;
  final MissedRule missedRule;
  final String? note;
  final List<({String variantId, int quantity})> lines;
  final String effectiveFrom;
  @override
  Map<String, Object?> toJson() => {
    'change': 'UPDATE',
    'update': {
      'weekdays': weekdays,
      'startDate': startDate,
      'endDate': endDate,
      'pickupTime': pickupTime,
      'missedRule': missedRule.json,
      'note': note,
      'lines': [
        for (final l in lines)
          {'variantId': l.variantId, 'quantity': l.quantity},
      ],
      'effectiveFrom': effectiveFrom,
    },
  };
}

/// One order ticket as the counter sees it today, with what this till has
/// not synced yet applied.
class TillTicket {
  const TillTicket({
    required this.row,
    required this.lines,
    required this.pickedUpHere,
    required this.balanceCents,
  });

  final LocalOrderTicket row;
  final List<Map<String, dynamic>> lines;

  /// Handed over on this till, waiting to sync.
  final bool pickedUpHere;

  /// The customer's balance with this till's unsynced records applied.
  final int balanceCents;

  bool get pending => row.status == 'PENDING' && !pickedUpHere;
}

/// Order tickets on the till (M6 brief 4.4): pulled from the server, handed
/// over offline as a sale paid from the balance, and prepayments taken.
class OrdersRepository {
  OrdersRepository(
    this._db,
    this._api, [
    this._uuid = const Uuid(),
    DateTime Function()? clock,
  ]) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final OrdersApiClient? _api;
  final Uuid _uuid;
  final DateTime Function() _clock;

  Future<void> pull() async {
    final api = _api;
    if (api == null) return;
    final res = await api.listBranchTickets();
    // Customers and orders, so Pedidos works offline (M33). A server from
    // before has no such endpoint: the tickets still come.
    TillOrderData? data;
    try {
      data = await api.getTillOrderData();
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) rethrow;
    }
    await _db.transaction(() async {
      if (data != null) {
        await _db.delete(_db.localCustomers).go();
        await _db.delete(_db.localOrders).go();
        await _db.batch((b) {
          b.insertAll(_db.localCustomers, [
            for (final c in data!.customers)
              LocalCustomersCompanion.insert(
                id: c.id,
                name: c.name,
                phone: Value(c.phone),
                rfc: Value(c.rfc),
                notes: Value(c.notes),
                isActive: Value(c.isActive),
                balanceCents: Value(c.balanceCents),
              ),
          ]);
          b.insertAll(_db.localOrders, [
            for (final o in data.orders)
              LocalOrdersCompanion.insert(
                id: o.id,
                customerId: o.customerId,
                orderJson: jsonEncode(o.toJson()),
              ),
          ]);
        });
      }
      await _db.delete(_db.localOrderTickets).go();
      await _db.batch((b) {
        b.insertAll(_db.localOrderTickets, [
          for (final t in res.items)
            LocalOrderTicketsCompanion.insert(
              id: t.id,
              orderId: t.orderId,
              customerId: t.customerId,
              customerName: t.customerName,
              customerPhone: Value(t.customerPhone),
              balanceCents: t.balanceCents,
              dueDate: t.dueDate,
              pickupTime: t.pickupTime,
              status: t.status.json ?? t.status.name,
              totalCents: t.totalCents,
              linesJson: jsonEncode([for (final l in t.lines) l.toJson()]),
            ),
        ]);
        // Skipped days, kept so bringing one back reuses its id (M33).
        if (data != null) {
          final names = {for (final c in data.customers) c.id: c.name};
          final orderCustomer = {
            for (final o in data.orders) o.id: o.customerId,
          };
          b.insertAll(_db.localOrderTickets, [
            for (final t in data.skippedTickets)
              if (orderCustomer[t.orderId] != null)
                LocalOrderTicketsCompanion.insert(
                  id: t.id,
                  orderId: t.orderId,
                  customerId: orderCustomer[t.orderId]!,
                  customerName: names[orderCustomer[t.orderId]] ?? '',
                  balanceCents: 0,
                  dueDate: t.dueDate,
                  pickupTime: '',
                  status: 'SKIPPED',
                  totalCents: 0,
                  linesJson: '[]',
                ),
          ], mode: InsertMode.insertOrIgnore);
        }
      });
      // What this till took or changed and the server hasn't got yet.
      await _replayPending();
    });
  }

  // ── Customers and orders on the till (M33) ─────────────────────────────

  Customer _customerOf(LocalCustomer c, int moved) => Customer(
    id: c.id,
    name: c.name,
    phone: c.phone,
    rfc: c.rfc,
    notes: c.notes,
    isActive: c.isActive,
    balanceCents: c.balanceCents + moved,
  );

  /// Customers by name or phone, accents and case aside, like the server's
  /// search; with what this till took and handed over since.
  Future<List<Customer>> searchCustomers(String q, {int limit = 30}) async {
    final text = foldForSearch(q.trim());
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    final rows = await (_db.select(
      _db.localCustomers,
    )..orderBy([(c) => OrderingTerm(expression: c.name)])).get();
    final u = await _unsynced();
    return [
      for (final c in rows)
        if (c.isActive &&
            (foldForSearch(c.name).contains(text) ||
                (digits.length >= 3 &&
                    (c.phone ?? '').replaceAll(' ', '').contains(digits))))
          _customerOf(c, u.moved[c.id] ?? 0),
    ].take(limit).toList();
  }

  Future<Customer?> customer(String id) async {
    final c = await (_db.select(
      _db.localCustomers,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    if (c == null) return null;
    final u = await _unsynced();
    return _customerOf(c, u.moved[c.id] ?? 0);
  }

  Future<CustomerOrder?> order(String id) async {
    final row = await (_db.select(
      _db.localOrders,
    )..where((o) => o.id.equals(id))).getSingleOrNull();
    return row == null
        ? null
        : CustomerOrder.fromJson(
            jsonDecode(row.orderJson) as Map<String, Object?>,
          );
  }

  Future<String?> _phoneOwner(String? phone, String exceptId) async {
    if (phone == null) return null;
    final p = phone.replaceAll(' ', '');
    for (final c in await _db.select(_db.localCustomers).get()) {
      if (c.id != exceptId && (c.phone ?? '').replaceAll(' ', '') == p) {
        return c.name;
      }
    }
    return null;
  }

  /// A new customer, or [id]'s name and phone fixed: saved on the till and
  /// sent with the next sync, with or without the server (M33).
  Future<Customer> saveCustomer({
    String? id,
    required String name,
    String? phone,
    String? rfc,
    String? notes,
    required String staffId,
  }) async {
    final customerId = id ?? _uuid.v7();
    final cleanPhone = phone?.replaceAll(RegExp(r'\s'), '');
    final other = await _phoneOwner(cleanPhone, customerId);
    if (other != null) throw PhoneTakenException(other);
    final payload = <String, Object?>{
      'customerId': customerId,
      'name': name.trim(),
      'phone': cleanPhone,
      'rfc': rfc,
      'notes': notes,
      'staffId': staffId,
    };
    final type = id == null ? 'customer.created' : 'customer.updated';
    await _db.transaction(() async {
      if (id != null && await customer(id) == null) {
        throw const OrderNotFoundException();
      }
      await _write(type, payload, staffId);
      await _applyCustomer(type, payload);
      if (id != null) await _renameTickets(customerId);
    });
    return (await customer(customerId))!;
  }

  Future<void> _write(
    String type,
    Map<String, Object?> payload,
    String staffId,
  ) => _db
      .into(_db.outboxEntries)
      .insert(
        OutboxEntriesCompanion.insert(
          id: _uuid.v7(),
          type: type,
          occurredAt: _clock().toUtc(),
          actorStaffId: Value(staffId),
          payload: jsonEncode(payload),
        ),
      );

  Future<void> _applyCustomer(String type, Map<String, dynamic> p) async {
    final id = p['customerId'] as String;
    if (type == 'customer.created') {
      await _db
          .into(_db.localCustomers)
          .insert(
            LocalCustomersCompanion.insert(
              id: id,
              name: p['name'] as String,
              phone: Value(p['phone'] as String?),
              rfc: Value(p['rfc'] as String?),
              notes: Value(p['notes'] as String?),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      return;
    }
    await (_db.update(_db.localCustomers)..where((c) => c.id.equals(id))).write(
      LocalCustomersCompanion(
        name: p.containsKey('name')
            ? Value(p['name'] as String)
            : const Value.absent(),
        phone: p.containsKey('phone')
            ? Value(p['phone'] as String?)
            : const Value.absent(),
        rfc: p.containsKey('rfc')
            ? Value(p['rfc'] as String?)
            : const Value.absent(),
        notes: p.containsKey('notes')
            ? Value(p['notes'] as String?)
            : const Value.absent(),
      ),
    );
  }

  /// A fixed name or phone shows on the customer's tickets at once.
  Future<void> _renameTickets(String customerId) async {
    final c = await (_db.select(
      _db.localCustomers,
    )..where((c) => c.id.equals(customerId))).getSingleOrNull();
    if (c == null) return;
    await (_db.update(
      _db.localOrderTickets,
    )..where((t) => t.customerId.equals(customerId))).write(
      LocalOrderTicketsCompanion(
        customerName: Value(c.name),
        customerPhone: Value(c.phone),
      ),
    );
  }

  /// A new pedido, saved on the till with its tickets for today and the next
  /// two days, and sent with the next sync (M33). The order's id.
  Future<String> createOrder({
    required String customerId,
    required OrderKind kind,
    required int weekdays,
    required String startDate,
    required String pickupTime,
    required MissedRule missedRule,
    required String? note,
    required List<({String variantId, int quantity})> lines,
    required String staffId,
  }) async {
    final orderId = _uuid.v7();
    await _db.transaction(() async {
      if (await customer(customerId) == null) {
        throw const OrderNotFoundException();
      }
      final payload = <String, Object?>{
        'orderId': orderId,
        'customerId': customerId,
        'kind': kind.json,
        'weekdays': kind == OrderKind.standing ? weekdays : 0,
        'startDate': startDate,
        'endDate': null,
        'pickupTime': pickupTime,
        'missedRule': missedRule.json,
        'note': note,
        'lines': [
          for (final l in lines)
            {'variantId': l.variantId, 'quantity': l.quantity},
        ],
        'staffId': staffId,
      };
      final tickets = await _applyOrderCreated(payload);
      payload['tickets'] = _ticketList(tickets);
      await _write('order.created', payload, staffId);
    });
    return orderId;
  }

  /// Cambiar pedido on the till (M33): skip or bring back days, pause,
  /// resume, end, or change the pieces from a day on.
  Future<void> changeOrder({
    required String orderId,
    required OrderChangeRequest change,
    required String staffId,
  }) async {
    await _db.transaction(() async {
      if (await order(orderId) == null) throw const OrderNotFoundException();
      final changes = switch (change) {
        SkipDays(:final skip, :final unskip) => [
          for (final d in skip) {'change': 'SKIP', 'date': d},
          for (final d in unskip) {'change': 'UNSKIP', 'date': d},
        ],
        _ => [change.toJson()],
      };
      for (final c in changes) {
        final payload = <String, Object?>{
          'orderId': orderId,
          'staffId': staffId,
          ...c,
        };
        final tickets = await _applyOrderChanged(payload);
        if (tickets.isNotEmpty) payload['tickets'] = _ticketList(tickets);
        await _write('order.changed', payload, staffId);
      }
    });
  }

  List<Map<String, String>> _ticketList(Map<String, String> byDay) => [
    for (final e in byDay.entries) {'dueDate': e.key, 'id': e.value},
  ];

  Map<String, String> _ticketsOf(Map<String, dynamic> p) => {
    for (final t in (p['tickets'] as List? ?? const []).cast<Map>())
      t['dueDate'] as String: t['id'] as String,
  };

  /// Applies the pending records again over what the server sent.
  Future<void> _replayPending() async {
    for (final r in await _db.pendingOutbox(limit: 100000)) {
      if (!_localOrderTypes.contains(r.type)) continue;
      final p = jsonDecode(r.payload) as Map<String, dynamic>;
      switch (r.type) {
        case 'customer.created' || 'customer.updated':
          await _applyCustomer(r.type, p);
          await _renameTickets(p['customerId'] as String);
        case 'order.created':
          await _applyOrderCreated(p);
        case 'order.changed':
          await _applyOrderChanged(p);
      }
    }
  }

  Future<Map<String, String>> _applyOrderCreated(Map<String, dynamic> p) async {
    final id = p['orderId'] as String;
    final c = await (_db.select(
      _db.localCustomers,
    )..where((x) => x.id.equals(p['customerId'] as String))).getSingleOrNull();
    final priced = await _priced();
    final kind = p['kind'] as String;
    final json = <String, Object?>{
      'id': id,
      'customerId': p['customerId'],
      'customerName': c?.name ?? '',
      'branchId': '',
      'kind': kind,
      'weekdays': p['weekdays'],
      'startDate': p['startDate'],
      'endDate': kind == 'ONE_OFF' ? p['startDate'] : p['endDate'],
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
            'productName': priced[l['variantId']]?.item.productName ?? '',
            'variantName': priced[l['variantId']]?.item.variantName ?? '',
            'quantity': l['quantity'],
          },
      ],
      'skips': <String>[],
    };
    final o = CustomerOrder.fromJson(json);
    await _saveOrder(o);
    return _rebuildTickets(o, _ticketsOf(p), priced: priced);
  }

  Future<Map<String, String>> _applyOrderChanged(Map<String, dynamic> p) async {
    final o = await order(p['orderId'] as String);
    if (o == null) return const {};
    // A deep copy: toJson leaves the lines as objects.
    final json = jsonDecode(jsonEncode(o.toJson())) as Map<String, dynamic>;
    String? from;
    switch (p['change']) {
      case 'SKIP':
        json['skips'] = {...o.skips, p['date'] as String}.toList()..sort();
      case 'UNSKIP':
        json['skips'] = [
          for (final d in o.skips)
            if (d != p['date']) d,
        ];
      case 'PAUSE':
        final pause = p['pause'] as Map;
        json['status'] = 'PAUSED';
        json['pausedFrom'] = pause['from'];
        json['pausedUntil'] = pause['until'];
      case 'RESUME':
        json['status'] = 'ACTIVE';
        json['pausedFrom'] = null;
        json['pausedUntil'] = null;
      case 'END':
        json['status'] = 'ENDED';
      case 'UPDATE':
        final u = p['update'] as Map;
        final priced = await _priced();
        json['weekdays'] = u['weekdays'];
        json['startDate'] = u['startDate'];
        json['endDate'] = o.kind == OrderKind.oneOff
            ? u['startDate']
            : u['endDate'];
        json['pickupTime'] = u['pickupTime'];
        json['missedRule'] = u['missedRule'];
        json['note'] = u['note'];
        json['lines'] = [
          for (final l in (u['lines'] as List).cast<Map>())
            {
              'variantId': l['variantId'],
              'productName': priced[l['variantId']]?.item.productName ?? '',
              'variantName': priced[l['variantId']]?.item.variantName ?? '',
              'quantity': l['quantity'],
            },
        ];
        from = u['effectiveFrom'] as String?;
    }
    final changed = CustomerOrder.fromJson(json);
    final tickets = await _rebuildTickets(changed, _ticketsOf(p), from: from);
    if (changed.status == OrderStatus.ended) {
      await (_db.delete(
        _db.localOrders,
      )..where((x) => x.id.equals(changed.id))).go();
    } else {
      await _saveOrder(changed);
    }
    return tickets;
  }

  Future<void> _saveOrder(CustomerOrder o) => _db
      .into(_db.localOrders)
      .insertOnConflictUpdate(
        LocalOrdersCompanion.insert(
          id: o.id,
          customerId: o.customerId,
          orderJson: jsonEncode(o.toJson()),
        ),
      );

  /// The till's catalog as order lines price it: the branch price and the
  /// product's tax rates, as the server's tickets have them.
  Future<Map<String, ({SaleItem item})>> _priced() async {
    final products = {
      for (final p in await (_db.select(
        _db.catalogProducts,
      )..where((p) => p.isActive.equals(true))).get())
        p.id: p,
    };
    final prices = {
      for (final bp in await _db.select(_db.catalogBranchPrices).get())
        bp.variantId: bp.priceCents,
    };
    final rates = {
      for (final r in await _db.select(_db.catalogTaxRates).get())
        r.id: r.rateBp,
    };
    final out = <String, ({SaleItem item})>{};
    for (final v in await (_db.select(
      _db.catalogVariants,
    )..where((v) => v.isActive.equals(true))).get()) {
      final p = products[v.productId];
      if (p == null) continue;
      out[v.id] = (
        item: SaleItem(
          variantId: v.id,
          productName: p.name,
          variantName: v.name,
          unitPriceCents: prices[v.id] ?? v.priceCents,
          ivaRateId: p.ivaRateId,
          ivaBp: rates[p.ivaRateId] ?? 0,
          iepsRateId: p.iepsRateId,
          iepsBp: p.iepsRateId == null ? 0 : rates[p.iepsRateId] ?? 0,
        ),
      );
    }
    return out;
  }

  /// The order's tickets for today and the next two days, as the server's
  /// rebuild makes them: picked-up and missed ones never change, a day
  /// that isn't due loses its ticket. [ids] are the ticket ids this till
  /// made before, by day; the result has every ticket's id, for the record.
  Future<Map<String, String>> _rebuildTickets(
    CustomerOrder o,
    Map<String, String> ids, {
    String? from,
    Map<String, ({SaleItem item})>? priced,
  }) async {
    final catalog = priced ?? await _priced();
    final now = _clock();
    final today = localDayOf(now);
    final yesterday = localDayOf(now.subtract(const Duration(days: 1)));
    final days = [
      ...ids.keys.where(
        (d) => d.compareTo(today) < 0 && d.compareTo(yesterday) >= 0,
      ),
      for (var i = 0; i <= 2; i++)
        localDayOf(DateTime(now.year, now.month, now.day + i, 12)),
    ];
    final sorted = [...o.lines]
      ..sort((a, b) => a.variantId.compareTo(b.variantId));
    final lines = <TicketLine>[
      for (final l in sorted)
        if (catalog[l.variantId] != null)
          TicketLine(item: catalog[l.variantId]!.item, quantity: l.quantity),
    ];
    final ticket = Ticket(lines: lines);
    final linesJson = jsonEncode([
      for (final (i, l) in lines.indexed)
        {
          'lineNo': i + 1,
          'variantId': l.item.variantId,
          'productName': l.item.productName,
          'variantName': l.item.variantName,
          'quantity': l.quantity,
          'unitPriceCents': l.item.unitPriceCents,
          'ivaRateId': l.item.ivaRateId,
          'ivaBp': l.item.ivaBp,
          'iepsRateId': l.item.iepsRateId,
          'iepsBp': l.item.iepsBp,
        },
    ]);
    final c = await (_db.select(
      _db.localCustomers,
    )..where((x) => x.id.equals(o.customerId))).getSingleOrNull();
    final picked = (await _unsynced()).picked;
    final out = <String, String>{};
    for (final day in days) {
      if (from != null && day.compareTo(from) < 0) continue;
      final existing =
          await (_db.select(_db.localOrderTickets)
                ..where((t) => t.orderId.equals(o.id) & t.dueDate.equals(day)))
              .getSingleOrNull();
      // Picked up, missed, or handed over here: history. A skipped day
      // keeps its ticket and comes back with the same id, as on the server.
      if (existing != null &&
          ((existing.status != 'PENDING' && existing.status != 'SKIPPED') ||
              picked.contains(existing.id))) {
        continue;
      }
      if (!orderDueOn(o, DateTime.parse(day))) {
        if (existing != null && existing.status == 'PENDING') {
          await (_db.update(
            _db.localOrderTickets,
          )..where((t) => t.id.equals(existing.id))).write(
            const LocalOrderTicketsCompanion(status: Value('SKIPPED')),
          );
        }
        continue;
      }
      final id = existing?.id ?? ids[day] ?? _uuid.v7();
      out[day] = id;
      await _db
          .into(_db.localOrderTickets)
          .insertOnConflictUpdate(
            LocalOrderTicketsCompanion.insert(
              id: id,
              orderId: o.id,
              customerId: o.customerId,
              customerName: c?.name ?? o.customerName,
              customerPhone: Value(c?.phone),
              balanceCents: c?.balanceCents ?? existing?.balanceCents ?? 0,
              dueDate: day,
              pickupTime: o.pickupTime,
              status: 'PENDING',
              totalCents: ticket.totals.totalCents,
              linesJson: linesJson,
            ),
          );
    }
    return out;
  }

  /// What this till has done since the last pull, from its outbox.
  Future<({Set<String> picked, Map<String, int> moved})> _unsynced() async {
    final picked = <String>{};
    final moved = <String, int>{};
    final tickets = {
      for (final t in await _db.select(_db.localOrderTickets).get()) t.id: t,
    };
    for (final r in await _db.pendingOutbox(limit: 100000)) {
      final p = jsonDecode(r.payload) as Map<String, dynamic>;
      if (r.type == 'order.prepaid') {
        final c = p['customerId'] as String;
        moved[c] = (moved[c] ?? 0) + (p['amountCents'] as int);
      } else if (r.type == 'sale.completed' && p['orderTicketId'] != null) {
        final t = tickets[p['orderTicketId']];
        picked.add(p['orderTicketId'] as String);
        if (t != null) {
          moved[t.customerId] =
              (moved[t.customerId] ?? 0) - (p['totalCents'] as int);
        }
      }
    }
    return (picked: picked, moved: moved);
  }

  /// Tickets due on or before today, not picked up on the server, by time.
  Future<List<TillTicket>> today(DateTime now) async {
    final day = localDayOf(now);
    final rows =
        await (_db.select(_db.localOrderTickets)
              ..where(
                (t) =>
                    t.dueDate.isSmallerOrEqualValue(day) &
                    t.status.isIn(const ['PENDING', 'PICKED_UP']),
              )
              ..orderBy([
                (t) => OrderingTerm(expression: t.pickupTime),
                (t) => OrderingTerm(expression: t.customerName),
              ]))
            .get();
    final u = await _unsynced();
    return [
      for (final r in rows)
        TillTicket(
          row: r,
          lines: (jsonDecode(r.linesJson) as List).cast<Map<String, dynamic>>(),
          pickedUpHere: u.picked.contains(r.id),
          balanceCents: r.balanceCents + (u.moved[r.customerId] ?? 0),
        ),
    ];
  }

  /// Every pulled ticket from yesterday on, by day and time, with this
  /// till's unsynced hand-overs and payments applied (M25 Pedidos list).
  Future<List<TillTicket>> upcoming(DateTime now) async {
    final yesterday = localDayOf(now.subtract(const Duration(days: 1)));
    final rows =
        await (_db.select(_db.localOrderTickets)
              ..where(
                (t) =>
                    t.dueDate.isBiggerOrEqualValue(yesterday) &
                    t.status.isIn(const ['PENDING', 'PICKED_UP']),
              )
              ..orderBy([
                (t) => OrderingTerm(expression: t.dueDate),
                (t) => OrderingTerm(expression: t.pickupTime),
                (t) => OrderingTerm(expression: t.customerName),
              ]))
            .get();
    final u = await _unsynced();
    return [
      for (final r in rows)
        TillTicket(
          row: r,
          lines: (jsonDecode(r.linesJson) as List).cast<Map<String, dynamic>>(),
          pickedUpHere: u.picked.contains(r.id),
          balanceCents: r.balanceCents + (u.moved[r.customerId] ?? 0),
        ),
    ];
  }

  /// Totals per product for today's orders, for the baker (M7.4).
  Future<Map<String, ({String name, int quantity})>> todayTotals(
    DateTime now,
  ) async {
    final out = <String, ({String name, int quantity})>{};
    final day = localDayOf(now);
    final rows =
        await (_db.select(_db.localOrderTickets)..where(
              (t) =>
                  t.dueDate.equals(day) &
                  t.status.isIn(const ['PENDING', 'PICKED_UP']),
            ))
            .get();
    for (final r in rows) {
      for (final l
          in (jsonDecode(r.linesJson) as List).cast<Map<String, dynamic>>()) {
        final id = l['variantId'] as String;
        final name = '${l['productName']} · ${l['variantName']}';
        out[id] = (
          name: name,
          quantity: (out[id]?.quantity ?? 0) + (l['quantity'] as int),
        );
      }
    }
    return out;
  }

  /// The ticket's lines as the sale ticket hands them over: same prices,
  /// same order (the server checks them against the ticket, G7).
  Ticket ticketOf(TillTicket t) => Ticket(
    lines: [
      for (final l in t.lines)
        TicketLine(
          item: SaleItem(
            variantId: l['variantId'] as String,
            productName: l['productName'] as String,
            variantName: l['variantName'] as String,
            unitPriceCents: l['unitPriceCents'] as int,
            ivaRateId: l['ivaRateId'] as String,
            ivaBp: l['ivaBp'] as int,
            iepsRateId: l['iepsRateId'] as String?,
            iepsBp: l['iepsBp'] as int? ?? 0,
          ),
          quantity: l['quantity'] as int,
        ),
    ],
  );

  /// Entregar: a sale paid from the balance, in one tap (M6 brief 4.4).
  Future<SaleReceipt> pickUp({
    required TillTicket ticket,
    required StaffEntry cashier,
    required DateTime now,
  }) => SaleRepository(_db).completeSale(
    ticket: ticketOf(ticket),
    cashier: cashier,
    tenderedCents: 0,
    now: now,
    orderTicketId: ticket.row.id,
  );

  /// Cash toward a customer's orders, in the open shift (M6 brief 4.3).
  Future<void> prepay({
    required String customerId,
    required String customerName,
    required int amountCents,
    required String staffId,
    required DateTime now,
  }) {
    final id = _uuid.v7();
    final at = now.toUtc();
    return _db.transaction(() async {
      final shiftId = await _db.openShiftId();
      if (shiftId == null) throw const NoOpenShiftException();
      await _db
          .into(_db.localPrepayments)
          .insert(
            LocalPrepaymentsCompanion.insert(
              id: id,
              customerId: customerId,
              customerName: customerName,
              shiftId: shiftId,
              amountCents: amountCents,
              occurredAt: at,
            ),
          );
      await _db
          .into(_db.outboxEntries)
          .insert(
            OutboxEntriesCompanion.insert(
              id: id,
              type: 'order.prepaid',
              occurredAt: at,
              actorStaffId: Value(staffId),
              payload: jsonEncode({
                'customerId': customerId,
                'shiftId': shiftId,
                'amountCents': amountCents,
                'staffId': staffId,
              }),
            ),
          );
    });
  }
}

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(
    ref.watch(tillDatabaseProvider),
    ref.watch(restClientProvider).orders,
  ),
);

/// Today's order tickets; whoever hands one over or takes a payment
/// invalidates this.
final todayTicketsProvider = FutureProvider<List<TillTicket>>(
  (ref) => ref.watch(ordersRepositoryProvider).today(DateTime.now()),
);

/// The Pedidos list: yesterday's leftovers, today and the days ahead.
final upcomingTicketsProvider = FutureProvider<List<TillTicket>>(
  (ref) => ref
      .watch(ordersRepositoryProvider)
      .upcoming(ref.watch(saleClockProvider)()),
);

/// Today's totals per product from the order tickets, for the baker.
final orderTotalsProvider =
    FutureProvider<Map<String, ({String name, int quantity})>>(
      (ref) => ref.watch(ordersRepositoryProvider).todayTotals(DateTime.now()),
    );
