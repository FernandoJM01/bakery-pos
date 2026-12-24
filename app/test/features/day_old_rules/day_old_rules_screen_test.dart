import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/features/backoffice/auth/data/backoffice_auth_service.dart';
import 'package:bakery_pos/features/day_old_rules/presentation/day_old_rules_screen.dart';
import 'package:bakery_pos/features/stock_admin/presentation/stock_admin_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

const _bread = '0192e2b0-0100-7000-8000-0000000000c1';
const _cakes = '0192e2b0-0100-7000-8000-0000000000c2';

void main() {
  late FakeApiInterceptor fake;
  late Dio dio;

  void product(String id, String category, String name) {
    fake.catalog.products.add({
      'id': id,
      'categoryId': category,
      'name': name,
      'isActive': true,
      'dayOldDiscountAfterDays': null,
      'dayOldDiscountBp': null,
      'dayOldWasteAfterDays': null,
    });
    fake.catalog.variants.add({
      'id': '$id-v',
      'productId': id,
      'name': 'Pieza',
      'priceCents': 1200,
      'isActive': true,
      'costCents': null,
    });
  }

  setUp(() {
    fake = FakeApiInterceptor();
    // Inventario's first-time tour (M31) is already seen here.
    fake.fakeTutorials['web.stock'] = '2026-12-22T12:00:00Z';
    fake.catalog.categories.addAll([
      {'id': _bread, 'name': 'Pan dulce'},
      {'id': _cakes, 'name': 'Pasteles'},
    ]);
    product('0192e2b0-0200-7000-8000-0000000000a1', _bread, 'Concha');
    product('0192e2b0-0200-7000-8000-0000000000a2', _bread, 'Cuerno');
    product('0192e2b0-0200-7000-8000-0000000000a3', _cakes, 'Tres leches');
    dio = Dio()..interceptors.add(fake);
  });

  Future<void> pump(
    WidgetTester t,
    Widget home, {
    List<Override> more = const [],
  }) async {
    t.view.physicalSize = const Size(1280, 1000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          restClientProvider.overrideWithValue(RestClient(dio)),
          ...more,
        ],
        child: MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets(
    'a rule goes on a whole category at once and shows on each product',
    (t) async {
      await pump(t, const DayOldRulesScreen());
      expect(find.text('Sin regla'), findsNWidgets(3));
      await t.tap(find.byKey(const Key('dayold-category-Pan dulce')));
      await t.pumpAndSettle();
      expect(find.text('Regla para 2 productos'), findsOneWidget);
      await t.enterText(find.byKey(const Key('dayold-after')), '1');
      await t.enterText(find.byKey(const Key('dayold-percent')), '30');
      await t.enterText(find.byKey(const Key('dayold-waste')), '3');
      await t.pump();
      expect(find.text('Al día 1: 30% menos · día 3: merma'), findsOneWidget);
      await t.tap(find.byKey(const Key('dayold-save')));
      await t.pumpAndSettle();

      final rules = {
        for (final p in fake.catalog.products) p['name']: p['dayOldDiscountBp'],
      };
      expect(rules, {'Concha': 3000, 'Cuerno': 3000, 'Tres leches': null});
      expect(find.text('Al día 1: 30% menos · día 3: merma'), findsNWidgets(2));
      expect(find.text('Sin regla'), findsOneWidget);
    },
  );

  testWidgets('M29: figures up top, filters, and a template with prices', (
    t,
  ) async {
    await pump(t, const DayOldRulesScreen());
    expect(
      t.widget<Text>(find.byKey(const Key('dayold-kpi-discounted'))).data,
      '18 pzas',
    );
    expect(
      t.widget<Text>(find.byKey(const Key('dayold-kpi-recovered'))).data,
      r'$1,240.00',
    );
    await t.tap(find.text('Cuerno'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('dayold-template-sweet')));
    await t.pumpAndSettle();
    // $12.00 → $8.40 from day 1, waste on day 3.
    expect(
      find.descendant(
        of: find.byKey(const Key('dayold-preview-prices')),
        matching: find.text(r'$8.40'),
      ),
      findsNWidgets(2),
    );
    await t.tap(find.byKey(const Key('dayold-save')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('dayold-filter-withRule')));
    await t.pumpAndSettle();
    expect(find.text('Cuerno'), findsOneWidget);
    expect(find.text('Concha'), findsNothing);
    expect(find.text(r'$8.40'), findsOneWidget);
  });

  testWidgets('waste before the discount is refused before sending', (t) async {
    await pump(t, const DayOldRulesScreen());
    await t.tap(find.text('Concha'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('dayold-after')), '3');
    await t.enterText(find.byKey(const Key('dayold-waste')), '2');
    await t.tap(find.byKey(const Key('dayold-save')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('dayold-error')), findsOneWidget);
    expect(fake.catalog.products.first['dayOldDiscountBp'], isNull);
  });

  testWidgets('with catalog.cost, Costos sets and clears a cost', (t) async {
    final auth = BackofficeAuthService(restClient: RestClient(dio), dio: dio);
    await t.runAsync(() => auth.login('owner@panaderia.com', 'Admin123456!'));
    await pump(
      t,
      const StockAdminScreen(),
      more: [backofficeAuthServiceProvider.overrideWithValue(auth)],
    );
    await t.tap(find.byKey(const Key('tab-costs')));
    await t.pumpAndSettle();
    final concha = fake.catalog.variants.first;
    final id = concha['id'];
    expect(find.byKey(const Key('export-costs-pdf')), findsOneWidget);
    // Missing costs come first.
    expect(find.byKey(const Key('costs-filter-missing')), findsOneWidget);
    await t.tap(find.byKey(const Key('costs-filter-all')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(Key('cost-field-$id')), '4.50');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(concha['costCents'], 450);
    expect(find.byKey(Key('cost-margin-$id')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(Key('cost-margin-$id'))).data, '62.5%');

    await t.enterText(find.byKey(Key('cost-field-$id')), '');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(concha['costCents'], isNull);

    // Several at once.
    final others = fake.catalog.variants.skip(1).take(2).toList();
    for (final v in others) {
      await t.tap(find.byKey(Key('cost-select-${v['id']}')));
      await t.pump();
    }
    await t.enterText(find.byKey(const Key('costs-bulk-field')), '3');
    await t.tap(find.byKey(const Key('costs-bulk-apply')));
    await t.pumpAndSettle();
    expect(others.map((v) => v['costCents']), [300, 300]);
    expect(find.byKey(const Key('costs-bulk')), findsNothing);
  });
}
