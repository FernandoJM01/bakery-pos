import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/features/reports/presentation/production_tab.dart';
import 'package:bakery_pos/features/reports/data/insights.dart';
import 'package:bakery_pos/features/reports/presentation/reports_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const bolillo = '0192e2b0-0400-7000-8000-0000000000b1';
const concha = '0192e2b0-0400-7000-8000-0000000000c1';

Map<String, dynamic> day(String d, int net, int tickets, int? waste) => {
  'date': d,
  'netCents': net,
  'dayNetCents': net,
  'tickets': tickets,
  'averageCents': tickets == 0 ? 0 : net ~/ tickets,
  'wasteUnits': 88,
  'wasteCostCents': 61200,
  'wastePermille': waste,
};

Map<String, dynamic> samplePulse() => {
  'date': '2026-12-15',
  'until': '20:00',
  'compareDate': '2026-12-08',
  'normalDates': ['2026-12-08', '2026-12-01', '2026-11-24', '2026-11-17'],
  'today': day('2026-12-15', 842000, 312, 48),
  'lastWeek': day('2026-12-08', 751800, 322, 62),
  'normal': {
    'netCents': 809600,
    'tickets': 312,
    'averageCents': 2590,
    'wastePermille': 57,
  },
  'projectedCents': 870000,
  'series': [
    for (var i = 0; i < 9; i++)
      day('2026-10-${13 + i}', 700000 + i * 15000, 300, 60),
  ],
  'hours': [
    for (var h = 0; h < 24; h++) h < 7 ? 0 : (h > 20 ? null : (h - 6) * 60000),
  ],
  'normalHours': [for (var h = 0; h < 24; h++) h < 7 ? 0 : (h - 6) * 57000],
  'heat': [
    for (var d = 1; d <= 7; d++)
      for (var h = 7; h <= 20; h++)
        {
          'dow': d,
          'hour': h,
          'netCents': (d == 6 && h == 9) ? 90000 : 20000 + h * 500,
        },
  ],
  'up': [
    {
      'variantId': concha,
      'name': 'Pan de muerto',
      'quantity': 78,
      'normal': 53,
      'pct': 47,
    },
  ],
  'down': [
    {
      'variantId': concha,
      'name': 'Concha',
      'quantity': 84,
      'normal': 122,
      'pct': -31,
    },
  ],
  'alerts': [
    {
      'type': 'SOLD_OUT',
      'severity': 'warning',
      'variantId': bolillo,
      'name': 'Bolillo',
      'time': '18:10',
      'pieces': 60,
      'cents': 15000,
    },
    {
      'type': 'SHORT_CASHIER',
      'severity': 'danger',
      'staffId': 'x',
      'name': 'Ana',
      'count': 3,
      'cents': 4200,
    },
    {
      'type': 'PRODUCT_DOWN',
      'severity': 'warning',
      'variantId': concha,
      'name': 'Concha',
      'quantity': 84,
      'normal': 122,
      'pct': -31,
    },
    {
      'type': 'ORDERS_TOMORROW',
      'severity': 'neutral',
      'count': 6,
      'pieces': 140,
      'first': '07:30',
    },
    {
      'type': 'PRODUCT_UP',
      'severity': 'success',
      'variantId': concha,
      'name': 'Pan de muerto',
      'quantity': 78,
      'normal': 53,
      'pct': 47,
    },
  ],
};

Map<String, dynamic> row(
  String id,
  String name,
  int made,
  int sold,
  int left,
  int waste,
  String? out,
  int next,
) => {
  'variantId': id,
  'name': name,
  'category': 'Pan dulce',
  'produced': made,
  'sold': sold,
  'left': left,
  'wasted': waste,
  'soldOutAt': out,
  'lostPieces': out == null ? 0 : 60,
  'lostCents': out == null ? 0 : 15000,
  'suggested': next,
  'orderPieces': 0,
};

Map<String, dynamic> sampleProduction() => {
  'date': '2026-12-15',
  'tomorrow': '2026-12-16',
  'normalDates': <String>[],
  'produced': 560,
  'sold': 484,
  'left': 54,
  'wasted': 22,
  'lostCents': 15000,
  'soldOutCount': 1,
  'suggested': 580,
  'orderPieces': 35,
  'orderTickets': 2,
  'items': [
    row(bolillo, 'Bolillo', 400, 400, 0, 0, '18:10', 460),
    row(concha, 'Concha', 160, 84, 54, 22, null, 120),
  ],
};

Map<String, dynamic> sampleItem() => {
  'date': '2026-12-15',
  'tomorrow': '2026-12-16',
  'name': 'Bolillo',
  'category': 'Pan salado',
  'produced': 400,
  'sold': 400,
  'wasted': 0,
  'soldOutAt': '18:10',
  'lostPieces': 60,
  'lostCents': 15000,
  'hours': [
    for (var h = 0; h < 24; h++) h < 7 ? 0 : (h >= 18 ? 400 : (h - 6) * 30),
  ],
  'normalHours': [
    for (var h = 0; h < 24; h++) h < 7 ? 0 : ((h - 6) * 32).clamp(0, 460),
  ],
  'past': [
    for (final d in ['2026-12-08', '2026-12-01', '2026-11-24', '2026-11-17'])
      {
        'date': d,
        'produced': 380,
        'sold': 380,
        'soldOutAt': '18:30',
        'left': 0,
        'wasted': 0,
      },
  ],
  'suggestion': {
    'averageSold': 386,
    'soldOutDays': 3,
    'soldOutExtra': 39,
    'orderPieces': 35,
    'suggested': 460,
  },
};

void main() {
  late FakeApiInterceptor fake;

  setUp(() {
    fake = FakeApiInterceptor();
    fake.catalog.pulse = samplePulse();
    fake.catalog.production = sampleProduction();
    fake.catalog.productionItem = sampleItem();
  });

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1440, 1100);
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

  testWidgets('M28: ¿Cómo vamos? compares today with a normal day and words '
      'the alerts', (t) async {
    await pump(t);
    expect(
      t.widget<Text>(find.byKey(const Key('pulse-net-value'))).data,
      r'$8,420.00',
    );
    expect(find.text('▲ 12% vs Mar pasado'), findsOneWidget);
    expect(find.text('▲ 4% vs promedio'), findsWidgets);
    expect(
      find.text(r'Va a cerrar en ~$8,700.00 si sigue igual'),
      findsOneWidget,
    );
    expect(find.text('4.8%'), findsOneWidget);
    expect(find.text('Bolillo se agotó a las 18:10'), findsOneWidget);
    expect(
      find.text('Los cortes de Ana salieron cortos 3 veces esta semana'),
      findsOneWidget,
    );
    expect(find.text('Mañana hay 6 pedidos: 140 piezas'), findsOneWidget);
    expect(find.text('Hora pico: sábado de 9 a 10 h.'), findsOneWidget);
    expect(find.byKey(const Key('pulse-running')), findsOneWidget);
  });

  testWidgets('M28: an alert opens the product with how tomorrow was worked '
      'out', (t) async {
    await pump(t);
    await t.tap(find.text('Ver producto').first);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('production-item')), findsOneWidget);
    expect(
      t.widget<Text>(find.byKey(const Key('production-item-suggested'))).data,
      '460',
    );
    expect(find.text('Se agotó 3 de 4 veces'), findsOneWidget);
    expect(find.text('+ 39'), findsOneWidget);
    expect(find.text('+ 35'), findsOneWidget);
    await t.tap(find.byKey(const Key('production-item-close')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('production-item')), findsNothing);
  });

  testWidgets('M28: Producción vs venta shows what ran out and filters it', (
    t,
  ) async {
    await pump(t);
    await t.tap(find.byKey(const Key('tab-production')));
    await t.pumpAndSettle();
    expect(find.text('Se agotó 18:10'), findsOneWidget);
    expect(
      t.widget<Text>(find.byKey(const Key('production-next-$concha'))).data,
      '120',
    );
    expect(
      t.widget<Text>(find.byKey(const Key('production-suggested'))).data,
      '580 pzas',
    );
    await t.tap(find.byKey(const Key('production-filter-soldOut')));
    await t.pumpAndSettle();
    final table = find.byKey(const Key('production-table'));
    expect(
      find.descendant(of: table, matching: find.text('Concha')),
      findsNothing,
    );
    expect(find.text('Bolillo'), findsWidgets);
  });

  test(
    'M28: the baker list has what to make, with accents for Excel',
    () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('es'));
      final csv = String.fromCharCodes(
        bakerList(l10n, ProductionReport(sampleProduction())),
      );
      expect(csv, contains('Bolillo'));
      expect(csv, contains('"460"'));
    },
  );
}
