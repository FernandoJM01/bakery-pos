import 'dart:convert';

import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/auth/data/till_auth_service.dart';
import 'package:bakery_pos/features/auth/domain/till_auth_state.dart';
import 'package:bakery_pos/features/orders/data/orders_repository.dart';
import 'package:bakery_pos/features/orders/presentation/orders_screen.dart';
import 'package:bakery_pos/features/orders/presentation/pickup_time.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:bakery_pos/features/stock/domain/stock_math.dart';
import 'package:bakery_pos/features/sync/data/sync_worker.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../sale/sale_test_data.dart';

class _Session extends TillSessionNotifier {
  _Session(this.value);
  final TillSession value;
  @override
  TillSession? build() => value;
}

void main() {
  late AppDatabase db;
  late FakeApiInterceptor fake;
  // Mid-morning, so a 07:30 pickup still waiting is late.
  final now = DateTime(2026, 12, 11, 9, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    fake = FakeApiInterceptor();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> pump(
    WidgetTester t, {
    required int balance,
    String pickup = '07:30',
    List<String> permissions = const ['sale.create', 'orders.pickup'],
    List<Map<String, dynamic>> orders = const [],
  }) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() async {
      await seedTill(db);
      for (final c in [
        ('c1', 'Fonda Doña Mary', null),
        ('c-juan', 'Juan Peréz', '5598761122'),
      ]) {
        await db
            .into(db.localCustomers)
            .insert(
              LocalCustomersCompanion.insert(
                id: c.$1,
                name: c.$2,
                phone: Value(c.$3),
                balanceCents: Value(c.$1 == 'c1' ? balance : 0),
              ),
            );
      }
      for (final o in orders) {
        await db
            .into(db.localOrders)
            .insert(
              LocalOrdersCompanion.insert(
                id: o['id'] as String,
                customerId: o['customerId'] as String,
                orderJson: jsonEncode(o),
              ),
            );
      }
      await db
          .into(db.localOrderTickets)
          .insert(
            LocalOrderTicketsCompanion.insert(
              id: 't1',
              orderId: 'o1',
              customerId: 'c1',
              customerName: 'Fonda Doña Mary',
              balanceCents: balance,
              dueDate: localDayOf(now),
              pickupTime: pickup,
              status: 'PENDING',
              totalCents: 4500,
              linesJson: jsonEncode([
                {
                  'lineNo': 1,
                  'variantId': concha.variantId,
                  'productName': 'Concha',
                  'variantName': 'Pieza',
                  'quantity': 3,
                  'unitPriceCents': 1500,
                  'ivaRateId': iva0,
                  'ivaBp': 0,
                  'iepsBp': 0,
                },
              ]),
            ),
          );
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          restClientProvider.overrideWithValue(
            RestClient(Dio()..interceptors.add(fake)),
          ),
          enrolledBranchIdProvider.overrideWith((_) async => 'branch-1'),
          ordersRepositoryProvider.overrideWith(
            (ref) => OrdersRepository(db, null, const Uuid(), () => now),
          ),
          tillSessionProvider.overrideWith(
            () => _Session(
              TillSession(
                staff: cashier,
                permissions: permissions,
                isOffline: true,
              ),
            ),
          ),
          enrolledBranchNameProvider.overrideWith((_) async => 'Centro'),
          saleClockProvider.overrideWithValue(() => now),
          syncAutoStartProvider.overrideWithValue(false),
        ],
        child: const MaterialApp(
          locale: Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: OrdersScreen()),
        ),
      ),
    );
    await settle(t);
  }

  Future<List<(String, Map<String, dynamic>)>> outbox(WidgetTester t) async {
    final rows = await t.runAsync(
      () => (db.select(
        db.outboxEntries,
      )..orderBy([(o) => OrderingTerm(expression: o.occurredAt)])).get(),
    );
    return [
      for (final r in rows!)
        (r.type, jsonDecode(r.payload) as Map<String, dynamic>),
    ];
  }

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('G6: Entregar hands the ticket over in one tap, offline', (
    t,
  ) async {
    await pump(t, balance: 10000);
    expect(find.text('3 × Concha'), findsWidgets);
    expect(
      t.widget<Text>(find.byKey(const Key('balance-t1'))).data,
      r'$100.00',
    );
    expect(find.text('Entregar'), findsOneWidget);
    await t.runAsync(() => t.tap(find.byKey(const Key('handover-t1'))));
    await settle(t);
    expect(find.byKey(const Key('receipt-prepaid')), findsOneWidget);
    expect(
      t.widget<Text>(find.byKey(const Key('receipt-balance'))).data,
      r'$55.00',
    );
    await t.tap(find.byKey(const Key('receipt-new-sale')));
    await settle(t);
    expect(find.byKey(const Key('handed-t1')), findsOneWidget);
    final rows = await t.runAsync(() => db.select(db.outboxEntries).get());
    expect(rows!.single.type, 'sale.completed');
    await finish(t);
  });

  testWidgets('M25: a ticket past its time today is late', (t) async {
    await pump(t, balance: 10000);
    expect(
      find.descendant(
        of: find.byKey(const Key('state-t1')),
        matching: find.text('Atrasado'),
      ),
      findsOneWidget,
    );
    await finish(t);
  });

  testWidgets('M25: a later ticket is waiting, not late', (t) async {
    await pump(t, balance: 10000, pickup: '17:00');
    expect(
      find.descendant(
        of: find.byKey(const Key('state-t1')),
        matching: find.text('Por entregar'),
      ),
      findsOneWidget,
    );
    await finish(t);
  });

  testWidgets('without orders.manage there is no Nuevo pedido', (t) async {
    await pump(t, balance: 10000);
    expect(find.byKey(const Key('orders-take')), findsNothing);
    expect(find.byKey(const Key('edit-customer-t1')), findsNothing);
    await finish(t);
  });

  testWidgets('cashiers with orders.manage get Nuevo pedido', (t) async {
    await pump(
      t,
      balance: 10000,
      permissions: const ['sale.create', 'orders.pickup', 'orders.manage'],
    );
    expect(find.byKey(const Key('orders-take')), findsOneWidget);
    expect(find.text('Nuevo pedido'), findsOneWidget);
    expect(find.byKey(const Key('edit-customer-t1')), findsOneWidget);
    await finish(t);
  });

  testWidgets('a balance below the ticket shows saldo bajo', (t) async {
    await pump(t, balance: 1000);
    expect(find.textContaining('Saldo bajo'), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('collect-t1'))).data, r'$35.00');
    await finish(t);
  });

  testWidgets('M25: Cobrar y entregar takes what is missing, then hands over', (
    t,
  ) async {
    await pump(t, balance: 1000);
    expect(find.text(r'Cobrar $35.00 y entregar'), findsOneWidget);
    await t.tap(find.byKey(const Key('handover-t1')));
    await settle(t);
    expect(
      t
          .widget<TextField>(find.byKey(const Key('prepay-amount')))
          .controller!
          .text,
      '35.00',
    );
    await t.runAsync(() => t.tap(find.byKey(const Key('prepay-save'))));
    await settle(t);
    expect(find.byKey(const Key('receipt-prepaid')), findsOneWidget);
    await t.tap(find.byKey(const Key('receipt-new-sale')));
    await settle(t);
    final rows = await t.runAsync(() => db.select(db.outboxEntries).get());
    expect(rows!.map((r) => r.type), ['order.prepaid', 'sale.completed']);
    await finish(t);
  });

  testWidgets('G4: Abonar takes cash for the customer', (t) async {
    await pump(t, balance: 0);
    await t.tap(find.byKey(const Key('prepay-t1')));
    await settle(t);
    await t.enterText(find.byKey(const Key('prepay-amount')), '300');
    await t.pump();
    await t.runAsync(() => t.tap(find.byKey(const Key('prepay-save'))));
    await settle(t);
    final rows = await t.runAsync(() => db.select(db.outboxEntries).get());
    final p = jsonDecode(rows!.single.payload) as Map<String, dynamic>;
    expect(rows.single.type, 'order.prepaid');
    expect(p['amountCents'], 30000);
    expect(
      t.widget<Text>(find.byKey(const Key('balance-t1'))).data,
      r'$300.00',
    );
    await finish(t);
  });

  testWidgets('M25: a new pedido finds the customer without accents, picks '
      'products from the grid and a time from the buttons', (t) async {
    // No server at all: the customer, the pedido and the anticipo are
    // saved on the tablet and wait for the next sync (M33).
    await pump(
      t,
      balance: 10000,
      permissions: const ['sale.create', 'orders.pickup', 'orders.manage'],
    );
    await t.tap(find.byKey(const Key('orders-take')));
    await settle(t);
    await t.enterText(find.byKey(const Key('customer-search')), 'juan perez');
    await settle(t);
    expect(find.text('Juan Peréz'), findsOneWidget);

    // A misspelled name is fixed right there.
    await t.tap(find.byKey(const Key('customer-edit-c-juan')));
    await settle(t);
    await t.enterText(find.byKey(const Key('customer-name')), 'Juan Pérez');
    await t.pump();
    expect(find.textContaining('Antes: “Juan Peréz”'), findsOneWidget);
    await t.tap(find.byKey(const Key('customer-save')));
    await settle(t);
    final juan = await t.runAsync(
      () => (db.select(
        db.localCustomers,
      )..where((c) => c.id.equals('c-juan'))).getSingle(),
    );
    expect(juan!.name, 'Juan Pérez');
    await t.tap(find.text('Juan Pérez'));
    await settle(t);

    // Step 1: the same grid as Ventas.
    expect(find.text('Juan Pérez'), findsWidgets);
    await t.tap(find.text('Concha').first);
    await t.tap(find.text('Concha').first);
    await settle(t);
    expect(
      t.widget<Text>(find.byKey(const Key('wizard-total'))).data,
      r'$30.00',
    );
    await t.tap(find.byKey(const Key('wizard-next')));
    await settle(t);

    // Step 2: tomorrow at 11:00, half paid now.
    final tomorrow = now.add(const Duration(days: 1));
    final iso =
        '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-'
        '${tomorrow.day.toString().padLeft(2, '0')}';
    await t.tap(find.byKey(Key('day-$iso')));
    await t.tap(find.byKey(const Key('slot-11:00')));
    await t.pump();
    expect(
      t.widget<Text>(find.byKey(const Key('wizard-when-text'))).data,
      'Mañana · 11:00',
    );
    await t.ensureVisible(find.byKey(const Key('advance-half')));
    await t.tap(find.byKey(const Key('advance-half')));
    await t.pump();
    expect(
      t.widget<Text>(find.byKey(const Key('wizard-pay-later'))).data,
      r'$15.00',
    );
    await t.runAsync(() => t.tap(find.byKey(const Key('order-save'))));
    await settle(t);

    final sent = await outbox(t);
    expect(sent.map((r) => r.$1), [
      'customer.updated',
      'order.created',
      'order.prepaid',
    ]);
    expect(sent[0].$2['name'], 'Juan Pérez');
    final order = sent[1].$2;
    expect(order['customerId'], 'c-juan');
    expect(order['kind'], 'ONE_OFF');
    expect(order['startDate'], iso);
    expect(order['pickupTime'], '11:00');
    expect((order['lines'] as List).single['quantity'], 2);
    // Its ticket for tomorrow is on the tablet already, with the same id
    // the server will use.
    final tickets = order['tickets'] as List;
    expect(tickets.single['dueDate'], iso);
    final made = await t.runAsync(
      () => (db.select(
        db.localOrderTickets,
      )..where((x) => x.orderId.equals(order['orderId'] as String))).get(),
    );
    expect(made!.single.id, tickets.single['id']);
    expect(made.single.totalCents, 3000);
    expect(sent[2].$2['amountCents'], 1500);
    expect(find.byKey(const Key('orders-screen')), findsOneWidget);
    await finish(t);
  });

  Map<String, dynamic> standingOrder() => {
    'id': 'o1',
    'customerId': 'c1',
    'customerName': 'Fonda Doña Mary',
    'branchId': 'branch-1',
    'kind': 'STANDING',
    'weekdays': 127,
    'startDate': '2026-12-01',
    'endDate': null,
    'pickupTime': '07:30',
    'missedRule': 'CHARGE',
    'status': 'ACTIVE',
    'pausedFrom': null,
    'pausedUntil': null,
    'note': null,
    'lines': [
      {
        'variantId': concha.variantId,
        'productName': 'Concha',
        'variantName': 'Pieza',
        'quantity': 3,
      },
    ],
    'skips': <Object>[],
  };
  const manage = ['sale.create', 'orders.pickup', 'orders.manage'];

  testWidgets('M26: Cambiar pedido skips tomorrow', (t) async {
    final o = standingOrder();
    await pump(t, balance: 10000, permissions: manage, orders: [o]);
    await t.tap(find.byKey(const Key('change-order-t1')));
    await settle(t);
    expect(find.byKey(const Key('order-change')), findsOneWidget);
    await t.tap(find.byKey(const Key('change-skip')));
    await t.pump();
    await t.tap(find.byKey(const Key('skip-2026-12-12')));
    await t.pump();
    await t.runAsync(() => t.tap(find.byKey(const Key('change-confirm'))));
    await settle(t);
    final skip = (await outbox(t)).single;
    expect(skip.$1, 'order.changed');
    expect(skip.$2['change'], 'SKIP');
    expect(skip.$2['date'], '2026-12-12');
    expect(find.byKey(const Key('order-change')), findsNothing);
    await finish(t);
  });

  testWidgets('M26: canceling a pedido asks for the reason', (t) async {
    final o = standingOrder();
    await pump(t, balance: 10000, permissions: manage, orders: [o]);
    await t.tap(find.byKey(const Key('change-order-t1')));
    await settle(t);
    await t.tap(find.byKey(const Key('change-cancel')));
    await t.pump();
    await t.tap(find.byKey(const Key('change-confirm')));
    await t.pump();
    expect(find.text('Elige el motivo de la cancelación.'), findsOneWidget);
    expect(await outbox(t), isEmpty);
    await t.tap(find.byKey(const Key('cancel-reason-1')));
    await t.pump();
    await t.runAsync(() => t.tap(find.byKey(const Key('change-confirm'))));
    await settle(t);
    final end = (await outbox(t)).single.$2;
    expect(end['change'], 'END');
    expect(end['reason'], 'Cerró el negocio');
    // Today's ticket goes with the order.
    expect(find.byKey(const Key('change-order-t1')), findsNothing);
    await finish(t);
  });

  testWidgets('M26: changing the pieces of a weekly pedido applies from '
      'tomorrow, so today stays as it is', (t) async {
    final o = standingOrder();
    await pump(t, balance: 10000, permissions: manage, orders: [o]);
    await t.tap(find.byKey(const Key('change-order-t1')));
    await settle(t);
    await t.tap(find.byKey(const Key('change-confirm')));
    await settle(t);
    await t.tap(find.byKey(Key('wizard-plus-${concha.variantId}')));
    await t.pump();
    await t.tap(find.byKey(const Key('wizard-next')));
    await settle(t);
    expect(find.byKey(const Key('apply-hint')), findsOneWidget);
    await t.runAsync(() => t.tap(find.byKey(const Key('order-save'))));
    await settle(t);
    final u = (await outbox(t)).single.$2['update'] as Map;
    expect(u['effectiveFrom'], '2026-12-12');
    expect(u['startDate'], '2026-12-01');
    expect((u['lines'] as List).single['quantity'], 4);
    await finish(t);
  });

  testWidgets('a tap on the pieces types them: 100 bolillos at once', (
    t,
  ) async {
    final o = standingOrder();
    await pump(t, balance: 10000, permissions: manage, orders: [o]);
    await t.tap(find.byKey(const Key('change-order-t1')));
    await settle(t);
    await t.tap(find.byKey(const Key('change-confirm')));
    await settle(t);
    await t.tap(find.byKey(Key('wizard-qty-${concha.variantId}')));
    await settle(t);
    expect(find.byKey(const Key('qty-keypad')), findsOneWidget);
    for (final d in ['1', '0', '0']) {
      await t.tap(find.byKey(Key('qty-$d')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('qty-add')));
    await settle(t);
    // The total uses the catalog's price before saving, not \$0.
    final total = t.widget<Text>(find.byKey(const Key('wizard-total'))).data;
    expect(total, isNot(r'$0.00'));
    await t.tap(find.byKey(const Key('wizard-next')));
    await settle(t);
    await t.runAsync(() => t.tap(find.byKey(const Key('order-save'))));
    await settle(t);
    final u = (await outbox(t)).single.$2['update'] as Map;
    expect((u['lines'] as List).single['quantity'], 100);
    await finish(t);
  });

  testWidgets('M25: Otra hora sets a time with the clock', (t) async {
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('es', 'MX'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, set) {
              return _ClockHost();
            },
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('slot-other')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('pickup-clock')), findsOneWidget);
    for (var i = 0; i < 9; i++) {
      await t.tap(find.byKey(const Key('clock-minute-plus')));
    }
    await t.tap(find.byKey(const Key('clock-accept')));
    await t.pumpAndSettle();
    expect(find.text('10:45'), findsOneWidget);
  });
}

class _ClockHost extends StatefulWidget {
  @override
  State<_ClockHost> createState() => _ClockHostState();
}

class _ClockHostState extends State<_ClockHost> {
  String? value = '10:00';

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 900,
    child: PickupTimePicker(
      value: value,
      onChanged: (v) => setState(() => value = v),
    ),
  );
}
