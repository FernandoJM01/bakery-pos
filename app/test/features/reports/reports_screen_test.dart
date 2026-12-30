import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/features/reports/presentation/reports_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> row(String key, String label, int net, {int refund = 0}) =>
    {
      'key': key,
      'label': label,
      'saleCount': 3,
      'quantity': null,
      'grossCents': net,
      'discountCents': 0,
      'netCents': net,
      'cashCents': net,
      'prepaidCents': 0,
      'refundCents': refund,
      'baseCents': null,
      'taxCents': null,
    };

void main() {
  late FakeApiInterceptor fake;

  setUp(() {
    fake = FakeApiInterceptor();
    fake.catalog.dashboard = {
      'date': '2026-11-09',
      'compareDate': '2026-11-02',
      'netCents': 385000,
      'saleCount': 30,
      'averageTicketCents': 12833,
      'refundCents': 35000,
      'compareNetCents': 350000,
      'compareSaleCount': 30,
      'wasteCostCents': 2400,
      'wasteUnits': 8,
      'flaggedShifts': 1,
      'prepaidCollectedCents': 50000,
      'customersOwing': 0,
      'hours': [
        {'hour': 7, 'netCents': 120000, 'saleCount': 10},
        {'hour': 13, 'netCents': 265000, 'saleCount': 20},
      ],
      'topProducts': [
        {
          'variantId': '0192e2b0-0400-7000-8000-000000000001',
          'label': 'Pastel · Pieza',
          'quantity': 4,
          'netCents': 140000,
        },
      ],
      'days': [
        {'date': '2026-11-08', 'netCents': 300000, 'saleCount': 25},
        {'date': '2026-11-09', 'netCents': 385000, 'saleCount': 30},
      ],
      'branches': <Object>[],
    };
    fake.catalog.salesReport['day'] = [
      row('2026-11-09', '2026-11-09', 420000, refund: 35000),
    ];
    fake.catalog.salesReport['cashier'] = [
      row('a', 'Ana', 300000),
      row('b', 'Beto', 120000),
    ];
  });

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1400, 1100);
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
          home: ReportsScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('M28: Resumen is the chosen period against the one before', (
    t,
  ) async {
    await pump(t);
    await t.tap(find.byKey(const Key('tab-dashboard')));
    await t.pumpAndSettle();
    // Sold minus refunds: 4,200.00 − 350.00.
    expect(t.widget<Text>(find.byKey(const Key('kpi-net'))).data, r'$3,850.00');
    expect(t.widget<Text>(find.byKey(const Key('kpi-tickets'))).data, '3');
    // The fake answers the same for both periods: no change.
    expect(find.text('■ igual vs periodo anterior'), findsWidgets);
    expect(find.byKey(const Key('chart-days')), findsOneWidget);
    expect(find.byKey(const Key('chart-hours')), findsOneWidget);
  });

  testWidgets('M28: Inventario left Reportes (it has its own section)', (
    t,
  ) async {
    await pump(t);
    expect(find.byKey(const Key('tab-stock')), findsNothing);
    expect(find.byKey(const Key('tab-collections')), findsOneWidget);
  });

  testWidgets('sales group by cashier, rank them and show a total row', (
    t,
  ) async {
    await pump(t);
    await t.tap(find.byKey(const Key('tab-sales')));
    await t.pumpAndSettle();
    final table = find.byKey(const Key('sales-table'));
    expect(
      find.descendant(of: table, matching: find.text(r'$3,850.00')),
      findsWidgets,
    );
    await t.tap(find.byKey(const Key('sales-group-cashier')));
    await t.pumpAndSettle();
    expect(find.text('Ana'), findsWidgets);
    expect(find.text('Beto'), findsWidgets);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text(r'$4,200.00'), findsWidgets);
    // Each row's share of the total.
    expect(find.text('71.4%'), findsOneWidget);
    expect(find.byKey(const Key('sales-chart')), findsOneWidget);
  });

  testWidgets('M28: Cobranza shows who owes, since when, and what came in', (
    t,
  ) async {
    fake.catalog.collections = {
      'from': '2026-12-01',
      'to': '2026-12-20',
      'owedCents': 85000,
      'owingCount': 2,
      'creditCents': 12000,
      'collected': [
        {'method': 'TRANSFER', 'cents': 30000, 'count': 2},
        {'method': 'CASH', 'cents': 10000, 'count': 1},
      ],
      'aging': [
        {'bucket': '0-7', 'cents': 25000, 'count': 1},
        {'bucket': '8-30', 'cents': 0, 'count': 0},
        {'bucket': '31-60', 'cents': 60000, 'count': 1},
        {'bucket': '61+', 'cents': 0, 'count': 0},
      ],
      'debtors': [
        {
          'customerId': 'c1',
          'name': 'Restaurante Lupita',
          'phone': '4421112233',
          'balanceCents': -60000,
          'debtDays': 40,
          'lastPaymentAt': null,
        },
        {
          'customerId': 'c2',
          'name': 'Café Central',
          'phone': null,
          'balanceCents': -25000,
          'debtDays': 3,
          'lastPaymentAt': '2026-12-15T18:00:00.000Z',
        },
      ],
    };
    await pump(t);
    await t.tap(find.byKey(const Key('tab-collections')));
    await t.pumpAndSettle();
    expect(t.widget<Text>(find.byKey(const Key('kpi-owed'))).data, r'$850.00');
    expect(t.widget<Text>(find.byKey(const Key('kpi-owing'))).data, '2');
    expect(
      t.widget<Text>(find.byKey(const Key('kpi-collected'))).data,
      r'$400.00',
    );
    expect(find.text(r'Transferencia $300.00'), findsOneWidget);
    expect(find.text('40 días'), findsOneWidget);
    expect(find.text('Nunca'), findsOneWidget);
    expect(find.byKey(const Key('pay-c1')), findsOneWidget);
  });
}
