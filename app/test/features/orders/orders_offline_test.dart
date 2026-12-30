import 'dart:convert';

import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/models/missed_rule.dart';
import 'package:bakery_pos/core/api/generated/models/order_kind.dart';
import 'package:bakery_pos/core/api/generated/models/order_status.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/orders/data/orders_repository.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../sale/sale_test_data.dart';

/// Pedidos without the server (M33): customers and orders are saved on the
/// tablet, their tickets made there, and the records wait for the sync.
void main() {
  late AppDatabase db;
  late OrdersRepository orders;
  // Monday 9 Nov 2026, before opening.
  final now = DateTime(2026, 11, 9, 7, 25);

  Future<List<(String, Map<String, dynamic>)>> outbox() async => [
    for (final r in await (db.select(
      db.outboxEntries,
    )..orderBy([(o) => OrderingTerm(expression: o.occurredAt)])).get())
      (r.type, jsonDecode(r.payload) as Map<String, dynamic>),
  ];

  Future<String> rosa() async => (await orders.saveCustomer(
    name: 'Rosa Peréz',
    phone: '55 1234 5678',
    staffId: manager.id,
  )).id;

  Future<String> weekly(String customerId) => orders.createOrder(
    customerId: customerId,
    kind: OrderKind.standing,
    weekdays: 31,
    startDate: '2026-11-09',
    pickupTime: '08:00',
    missedRule: MissedRule.charge,
    note: null,
    lines: [
      (variantId: pastel.variantId, quantity: 1),
      (variantId: concha.variantId, quantity: 10),
    ],
    staffId: manager.id,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedTill(db);
    orders = OrdersRepository(db, null, const Uuid(), () => now);
  });
  tearDown(() => db.close());

  test('a new customer and a weekly pedido make today\'s and the next two '
      'days\' tickets, and the pickup works at once', () async {
    final c = await rosa();
    expect((await orders.searchCustomers('rosa perez')).single.id, c);
    expect((await orders.searchCustomers('5678')).single.id, c);

    final orderId = await weekly(c);
    final tickets = await orders.upcoming(now);
    expect(tickets.map((t) => t.row.dueDate), [
      '2026-11-09',
      '2026-11-10',
      '2026-11-11',
    ]);
    // Lines in the server's order (by variant id), priced from the catalog.
    final first = tickets.first;
    expect(first.lines.map((l) => l['variantId']), [
      concha.variantId,
      pastel.variantId,
    ]);
    expect(first.row.totalCents, 10 * 1500 + 2200);

    final sent = await outbox();
    expect(sent.map((r) => r.$1), ['customer.created', 'order.created']);
    expect(sent[0].$2['phone'], '5512345678');
    final created = sent[1].$2;
    expect(created['orderId'], orderId);
    expect(created['weekdays'], 31);
    expect(
      {
        for (final t in (created['tickets'] as List).cast<Map>())
          t['dueDate']: t['id'],
      },
      {for (final t in tickets) t.row.dueDate: t.row.id},
    );
    expect((await orders.order(orderId))!.customerName, 'Rosa Peréz');

    await orders.prepay(
      customerId: c,
      customerName: 'Rosa Peréz',
      amountCents: 50000,
      staffId: manager.id,
      now: now,
    );
    await orders.pickUp(ticket: first, cashier: manager, now: now);
    final [today, ..._] = await orders.today(now);
    expect(today.pending, isFalse);
    expect(
      (await orders.customer(c))!.balanceCents,
      50000 - first.row.totalCents,
    );
    final sale = (await outbox()).last;
    expect(sale.$1, 'sale.completed');
    expect(sale.$2['orderTicketId'], first.row.id);
  });

  test('a phone another customer has is refused on the tablet', () async {
    await rosa();
    expect(
      () => orders.saveCustomer(
        name: 'Otra',
        phone: '5512345678',
        staffId: manager.id,
      ),
      throwsA(isA<PhoneTakenException>()),
    );
  });

  test('a fixed name shows on the tickets and goes with the sync', () async {
    final c = await rosa();
    await weekly(c);
    await orders.saveCustomer(
      id: c,
      name: 'Rosa Pérez',
      phone: '5512345678',
      staffId: manager.id,
    );
    expect(
      (await orders.upcoming(now)).map((t) => t.row.customerName).toSet(),
      {'Rosa Pérez'},
    );
    expect((await outbox()).last.$1, 'customer.updated');
  });

  test('Cambiar pedido offline: skip, pause, resume, end', () async {
    final c = await rosa();
    final id = await weekly(c);
    Future<List<String>> days() async => [
      for (final t in await orders.upcoming(now)) t.row.dueDate,
    ];
    final tuesday = (await orders.upcoming(now))[1].row.id;

    await orders.changeOrder(
      orderId: id,
      change: const SkipDays(skip: {'2026-11-10'}),
      staffId: manager.id,
    );
    expect(await days(), ['2026-11-09', '2026-11-11']);
    expect((await orders.order(id))!.skips, ['2026-11-10']);

    await orders.changeOrder(
      orderId: id,
      change: const SkipDays(unskip: {'2026-11-10'}),
      staffId: manager.id,
    );
    expect(await days(), ['2026-11-09', '2026-11-10', '2026-11-11']);

    await orders.changeOrder(
      orderId: id,
      change: const PauseOrder(from: '2026-11-10'),
      staffId: manager.id,
    );
    expect(await days(), ['2026-11-09']);
    expect((await orders.order(id))!.status, OrderStatus.paused);
    await orders.changeOrder(
      orderId: id,
      change: const ResumeOrder(),
      staffId: manager.id,
    );
    // Tuesday is back with the same ticket id, as the server does it.
    expect((await orders.upcoming(now))[1].row.id, tuesday);

    // Today's is handed over; ending keeps it and drops the rest.
    await orders.pickUp(
      ticket: (await orders.today(now)).single,
      cashier: manager,
      now: now,
    );
    await orders.changeOrder(
      orderId: id,
      change: const EndOrder('Se mudó'),
      staffId: manager.id,
    );
    expect(await days(), ['2026-11-09']);
    expect(await orders.order(id), isNull);

    final changes = [
      for (final r in await outbox())
        if (r.$1 == 'order.changed') r.$2,
    ];
    expect(changes.map((c) => c['change']), [
      'SKIP',
      'UNSKIP',
      'PAUSE',
      'RESUME',
      'END',
    ]);
    expect(changes.last['reason'], 'Se mudó');
    // Each change names the tickets it left, so the server uses the same ids.
    expect((changes[1]['tickets'] as List).length, 3);
  });

  test('a pull keeps what the server hasn\'t got yet, with the same ticket '
      'ids, and drops it once delivered', () async {
    final fake = FakeApiInterceptor();
    final api = RestClient(Dio()..interceptors.add(fake)).orders;
    final online = OrdersRepository(db, api, const Uuid(), () => now);
    final c = await online.saveCustomer(
      name: 'Zacarías Sinred',
      staffId: manager.id,
    );
    await online.createOrder(
      customerId: c.id,
      kind: OrderKind.oneOff,
      weekdays: 0,
      startDate: '2026-11-10',
      pickupTime: '12:00',
      missedRule: MissedRule.charge,
      note: 'Pastel de cumpleaños',
      lines: [(variantId: pastel.variantId, quantity: 1)],
      staffId: manager.id,
    );
    final before = (await online.upcoming(now)).single.row.id;

    await online.pull();
    expect((await online.searchCustomers('zacarias')).single.id, c.id);
    expect((await online.upcoming(now)).single.row.id, before);

    // Delivered: the server that hasn't kept them (the fake) wins.
    await db.delete(db.outboxEntries).go();
    await online.pull();
    expect(await online.searchCustomers('zacarias'), isEmpty);
    expect(await online.upcoming(now), isEmpty);
  });
}
