import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';

import 'dart:convert';

import 'package:bakery_pos/features/orders_admin/data/customers_overview.dart';
import 'package:bakery_pos/features/orders_admin/presentation/orders_admin_screen.dart';
import 'package:bakery_pos/l10n/app_localizations_es.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeApiInterceptor fake;

  setUp(() {
    fake = FakeApiInterceptor();
    fake.catalog.categories.add({'id': 'cat', 'name': 'Pan', 'sortOrder': 0});
    fake.catalog.products.add({
      'id': 'p1',
      'categoryId': 'cat',
      'name': 'Bolillo',
      'isActive': true,
    });
    fake.catalog.variants.add({
      'id': 'v1',
      'productId': 'p1',
      'name': 'Pieza',
      'priceCents': 250,
      'isActive': true,
      'costCents': null,
    });
  });

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1280, 1000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final dio = Dio()..interceptors.add(fake);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          restClientProvider.overrideWithValue(RestClient(dio)),
        ],
        child: const MaterialApp(
          locale: Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OrdersAdminScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('the new customer form checks the RFC and keeps notes', (
    t,
  ) async {
    await pump(t);
    await t.tap(find.byKey(const Key('customer-new')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('customer-name')), 'Cafetería Sol');
    await t.enterText(find.byKey(const Key('customer-rfc')), 'nope');
    await t.tap(find.byKey(const Key('customer-save')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('customer-error')), findsOneWidget);
    expect(fake.catalog.customers, isEmpty);

    await t.enterText(find.byKey(const Key('customer-rfc')), 'cso010101ab1');
    await t.enterText(
      find.byKey(const Key('customer-notes')),
      'Recoge los sábados',
    );
    await t.tap(find.byKey(const Key('customer-save')));
    await t.pumpAndSettle();
    final c = fake.catalog.customers.single;
    expect(c['rfc'], 'CSO010101AB1');
    expect(c['notes'], 'Recoge los sábados');
    expect(find.byKey(const Key('customer-dialog')), findsNothing);
  });

  testWidgets('a manager adds a customer and 30 bolillos Monday to Friday', (
    t,
  ) async {
    await pump(t);
    await t.tap(find.byKey(const Key('customer-new')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('customer-name')), 'Fonda Mary');
    await t.enterText(find.byKey(const Key('customer-phone')), '5512345678');
    await t.tap(find.byKey(const Key('customer-save')));
    await t.pumpAndSettle();
    expect(find.text('Fonda Mary'), findsOneWidget);

    await t.tap(find.text('Fonda Mary'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('order-new')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('slot-07:30')), findsOneWidget);
    await t.scrollUntilVisible(
      find.byKey(const Key('order-qty-v1')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.enterText(find.byKey(const Key('order-qty-v1')), '30');
    await t.tap(find.byKey(const Key('order-save')));
    await t.pumpAndSettle();

    final order = fake.catalog.customerOrders.single;
    expect(order['weekdays'], 31);
    expect(order['pickupTime'], '07:30');
    expect(order['missedRule'], 'CHARGE');
    expect((order['lines'] as List).single['quantity'], 30);
    expect(find.text('L M M J V a las 07:30 · Activo'), findsOneWidget);
    expect(find.text('30 × Bolillo'), findsOneWidget);

    await t.tap(find.byKey(Key('order-end-${order['id']}')));
    await t.pumpAndSettle();
    expect(order['status'], 'ENDED');
    expect(find.text('L M M J V a las 07:30 · Terminado'), findsOneWidget);
  });

  testWidgets('M25: a misspelled customer name is fixed from the admin', (
    t,
  ) async {
    fake.catalog.customers.add({
      'id': 'c1',
      'name': 'Fonda Marry',
      'phone': '5512345678',
      'rfc': null,
      'notes': null,
      'isActive': true,
      'balanceCents': 0,
    });
    await pump(t);
    await t.tap(find.text('Fonda Marry'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('customer-edit')));
    await t.pumpAndSettle();
    expect(find.text('Editar cliente'), findsOneWidget);
    await t.enterText(find.byKey(const Key('customer-name')), 'Fonda Mary');
    await t.pump();
    expect(find.textContaining('Fonda Marry'), findsWidgets);
    await t.tap(find.byKey(const Key('customer-save')));
    await t.pumpAndSettle();
    expect(fake.catalog.customers.single['name'], 'Fonda Mary');
    expect(find.text('Fonda Mary'), findsWidgets);
  });

  Map<String, dynamic> customer(String id, String name, int balance) => {
    'id': id,
    'name': name,
    'phone': '55512300${id.substring(1)}',
    'rfc': null,
    'notes': null,
    'isActive': true,
    'balanceCents': balance,
  };

  testWidgets('M28: the figures, the "Con adeudo" filter and the balance '
      'read as "Debe"', (t) async {
    fake.catalog.customers.addAll([
      customer('c1', 'Hotel Plaza Real', -742000),
      customer('c2', 'Jorge Ramírez', 0),
      customer('c3', 'Cafetería La Esquina', -179600),
    ]);
    fake.catalog.customerOrders.add({
      'id': 'o1',
      'customerId': 'c1',
      'customerName': 'Hotel Plaza Real',
      'kind': 'STANDING',
      'weekdays': 31,
      'status': 'ACTIVE',
      'lines': <Object>[],
      'skips': <Object>[],
    });
    await pump(t);

    expect(find.text(r'$9,216.00'), findsOneWidget);
    expect(find.text('2 clientes con adeudo'), findsOneWidget);
    expect(find.text('1 con pedido fijo'), findsOneWidget);
    expect(find.text(r'Debe $7,420.00'), findsOneWidget);
    expect(find.text('Al corriente'), findsOneWidget);
    expect(find.text('Activo'), findsOneWidget);

    await t.tap(find.byKey(const Key('customers-filter-owing')));
    await t.pumpAndSettle();
    expect(find.text('Jorge Ramírez'), findsNothing);
    expect(find.text('Hotel Plaza Real'), findsOneWidget);
    expect(find.text('Cafetería La Esquina'), findsOneWidget);

    // The cards show the same customers.
    await t.tap(find.text('Tarjetas'));
    await t.pumpAndSettle();
    expect(find.text(r'$7,420.00'), findsOneWidget);
    await t.tap(find.text('Tabla'));
    await t.pumpAndSettle();
  });

  testWidgets('M28: Registrar pago from the panel lowers what the customer '
      'owes and shows how it was paid', (t) async {
    fake.catalog.customers.add(customer('c1', 'Hotel Plaza Real', -742000));
    await pump(t);
    await t.tap(find.text('Hotel Plaza Real'));
    await t.pumpAndSettle();
    expect(find.text('DEBE'), findsOneWidget);

    await t.tap(find.byKey(const Key('customer-pay')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('pay-save')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('pay-error')), findsOneWidget);

    await t.tap(find.byKey(const Key('pay-all')));
    await t.pump();
    expect(
      t.widget<TextField>(find.byKey(const Key('pay-amount'))).controller!.text,
      '7420.00',
    );
    await t.enterText(find.byKey(const Key('pay-amount')), '5000');
    await t.enterText(find.byKey(const Key('pay-note')), 'SPEI 123');
    await t.tap(find.byKey(const Key('pay-save')));
    await t.pumpAndSettle();

    expect(fake.catalog.customers.single['balanceCents'], -242000);
    expect(find.byKey(const Key('pay-dialog')), findsNothing);
    expect(find.text('Pago · Transferencia'), findsOneWidget);
    expect(find.textContaining('SPEI 123'), findsOneWidget);
    expect(find.text(r'Debe $2,420.00'), findsOneWidget);
  });

  test('M28: the export is a CSV with a BOM, one row per customer', () {
    final l10n = AppLocalizationsEs();
    final bytes = customersCsv(l10n, [
      CustomerRow.fromJson({
        ...customer('c1', 'Hotel Plaza, Real', -742000),
        'standingWeekdays': 31,
        'orderState': 'ACTIVE',
        'nextPickup': {'date': '2026-12-19', 'time': '07:00'},
      }),
    ], '2026-12-19');
    expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
    final text = utf8.decode(bytes.sublist(3));
    expect(
      text,
      'Cliente,Teléfono,Pedido fijo,Próxima entrega,Estado,Saldo\r\n'
      '"Hotel Plaza, Real",555123001,L M M J V,Hoy 07:00,Activo,-7420.00\r\n',
    );
  });
}
