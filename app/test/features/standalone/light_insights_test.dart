import 'dart:convert';
import 'dart:io';

import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/printing/domain/business_info.dart';
import 'package:bakery_pos/features/reports/data/insights.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:bakery_pos/features/standalone/data/light_demo_seed.dart';
import 'package:bakery_pos/features/standalone/data/local_catalog_repository.dart';
import 'package:bakery_pos/features/standalone/data/local_insights.dart';
import 'package:bakery_pos/features/standalone/data/standalone_setup.dart';
import 'package:bakery_pos/features/standalone/domain/pin_hasher.dart';
import 'package:bakery_pos/features/standalone/presentation/local_insights_tab.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/memory_secure_storage.dart';

class _FakeHasher extends PinHasher {
  const _FakeHasher();
  @override
  Future<String> hash(String pin) async => 'fake-$pin';
}

Future<AppDatabase> _bakery() async {
  final db = AppDatabase(NativeDatabase.memory());
  await StandaloneSetup(
    db,
    SecureStorageService(MemorySecureStorage()),
    const _FakeHasher(),
  ).run(
    business: BusinessInfo.demo,
    branchName: 'Centro',
    ownerName: 'Rosa',
    pin: '4821',
  );
  return db;
}

Future<AppDatabase> _demo(DateTime now) async {
  final db = AppDatabase(NativeDatabase.memory());
  await LightDemoSeed(
    db,
    SecureStorageService(MemorySecureStorage()),
    const _FakeHasher(),
  ).run(now: now);
  return db;
}

Map<String, dynamic> _list() =>
    jsonDecode(File('assets/catalog/precios-cliente.json').readAsStringSync())
        as Map<String, dynamic>;

var _folio = 0;

/// One sale of [qty] of [variantId] at [at], and its till record.
Future<void> _sell(
  AppDatabase db,
  String variantId,
  int qty,
  int unit,
  DateTime at,
) async {
  final id = 'sale-${++_folio}';
  await db
      .into(db.localSales)
      .insert(
        LocalSalesCompanion.insert(
          id: id,
          folio: 'L-$_folio',
          folioNumber: _folio,
          cashierStaffId: 'x',
          cashierName: 'Ana',
          occurredAt: at.toUtc(),
          grossCents: qty * unit,
          discountCents: 0,
          totalCents: qty * unit,
          tenderedCents: qty * unit,
          changeCents: 0,
        ),
      );
  await db
      .into(db.localSaleLines)
      .insert(
        LocalSaleLinesCompanion.insert(
          saleId: id,
          lineNo: 1,
          variantId: variantId,
          productName: 'Bolillo',
          variantName: 'Pieza',
          quantity: qty,
          unitPriceCents: unit,
          grossCents: qty * unit,
          lineDiscountCents: 0,
          orderDiscountCents: 0,
          netCents: qty * unit,
          ivaRateId: 'iva',
          ivaBp: 0,
          iepsBp: 0,
          baseCents: qty * unit,
          iepsCents: 0,
          ivaCents: 0,
        ),
      );
}

Future<void> _bake(AppDatabase db, String variantId, int qty, DateTime day) =>
    db
        .into(db.outboxEntries)
        .insert(
          OutboxEntriesCompanion.insert(
            id: 'bake-${day.toIso8601String()}',
            type: 'stock.produced',
            occurredAt: day.add(const Duration(hours: 6)).toUtc(),
            payload: jsonEncode({
              'variantId': variantId,
              'quantity': qty,
              'producedOn':
                  '${day.year}-${day.month.toString().padLeft(2, '0')}-'
                  '${day.day.toString().padLeft(2, '0')}',
            }),
          ),
        );

void main() {
  test('M28: Light works out Producción vs venta as the server does — '
      'sold out, sales missed and tomorrow\'s suggestion', () async {
    final db = await _bakery();
    addTearDown(db.close);
    final repo = LocalCatalogRepository(db);
    final cat = await repo.saveCategory(name: 'Pan salado');
    final iva = (await db.select(db.catalogTaxRates).get()).first.id;
    final productId = await repo.saveProduct(
      name: 'Bolillo',
      categoryId: cat,
      ivaRateId: iva,
      variants: [VariantDraft(name: 'Pieza', priceCents: 300)],
    );
    final v = (await (db.select(
      db.catalogVariants,
    )..where((x) => x.productId.equals(productId))).get()).single.id;

    // Wednesday 16 Dec 2026 and the four Wednesdays before: 15 made, 10
    // sold at 9:00 and 5 at 15:00, so each ran out at 15:00.
    final today = DateTime(2026, 12, 16);
    for (var w = 1; w <= 4; w++) {
      final d = today.subtract(Duration(days: 7 * w));
      await _bake(db, v, 15, d);
      await _sell(db, v, 10, 300, d.add(const Duration(hours: 9)));
      await _sell(db, v, 5, 300, d.add(const Duration(hours: 15)));
    }
    // Today only 10 were made and they were gone at 9:00.
    await _bake(db, v, 10, today);
    await _sell(db, v, 10, 300, today.add(const Duration(hours: 9)));

    final local = LocalInsights(db, () => today.add(const Duration(hours: 20)));
    final r = ProductionReport(await local.production(date: '2026-12-16'));
    final row = r.items.single;
    expect(row.name, 'Bolillo');
    expect(row.produced, 10);
    expect(row.sold, 10);
    expect(row.soldOutAt, '09:00');
    // The normal days sold 5 more after 9:00.
    expect(row.lostPieces, 5);
    expect(row.lostCents, 1500);
    expect(r.soldOutCount, 1);

    // The day before a Wednesday: 15 sold on average, out of stock on all
    // four, so 10% more: 17.
    final eve = ProductionReport(await local.production(date: '2026-12-15'));
    expect(eve.items.single.suggested, 17);
    final item = ProductionItem(
      await local.productionItem(v, date: '2026-12-15'),
    );
    expect(item.averageSold, 15);
    expect(item.soldOutDays, 4);
    expect(item.soldOutExtra, 2);
    expect(item.suggested, 17);
  });

  test('M28: Light ¿Cómo vamos? compares with the last four same weekdays '
      'up to the same time', () async {
    final db = await _bakery();
    addTearDown(db.close);
    final today = DateTime(2026, 12, 16);
    for (var w = 1; w <= 4; w++) {
      final d = today.subtract(Duration(days: 7 * w));
      await _sell(db, 'v', 10, 1000, d.add(const Duration(hours: 9)));
      await _sell(db, 'v', 10, 1000, d.add(const Duration(hours: 18)));
    }
    await _sell(db, 'v', 12, 1000, today.add(const Duration(hours: 9)));
    final local = LocalInsights(db, () => today.add(const Duration(hours: 12)));
    final p = Pulse(await local.pulse());
    expect(p.date, '2026-12-16');
    expect(p.until, '12:00');
    expect(p.today.netCents, 12000);
    // Normal days up to 12:00 only: the 18:00 sale is not counted.
    expect(p.normalNetCents, 10000);
    expect(p.lastWeek.date, '2026-12-09');
    // Half of a normal day is sold by now, so it should end near $240.
    expect(p.projectedCents, 24000);
    expect(p.series, hasLength(9));
    expect(p.hours[13], isNull);
    expect(p.hours[9], 12000);
  });

  test('M28: the demo bakery gives both reports something to show', () async {
    final now = DateTime(2026, 12, 12, 10);
    final db = await _demo(now);
    addTearDown(db.close);
    final local = LocalInsights(db, () => now);
    final y = ProductionReport(await local.production(date: '2026-12-11'));
    expect(y.items, isNotEmpty);
    // Only what is baked: drinks and cookies are never in Producción.
    expect(y.items.map((x) => x.category).toSet(), {'Pan dulce', 'Pan salado'});
    expect(y.produced, greaterThanOrEqualTo(y.sold));
    expect(y.wasted, greaterThan(0));
    expect(y.soldOutCount, greaterThan(0));
    expect(y.suggested, greaterThan(0));
    final t = ProductionReport(await local.production());
    expect(t.produced, greaterThan(0));
    final p = Pulse(await local.pulse(date: '2026-12-11'));
    expect(p.until, isNull);
    expect(p.today.netCents, greaterThan(0));
    expect(p.normalNetCents, greaterThan(0));
    expect(p.today.wastePermille, isNotNull);
    expect(p.heat, isNotEmpty);
  });

  test('M28: the price list loads its 61 products once', () async {
    final db = await _bakery();
    addTearDown(db.close);
    final repo = LocalCatalogRepository(db);
    final first = await repo.loadPriceList(_list());
    expect(first.created, 61);
    final again = await repo.loadPriceList(_list());
    expect((again.created, again.updated, again.same), (0, 0, 61));
    final c = await repo.load();
    expect(c.products, hasLength(61));
    final concha = c.products.singleWhere((p) => p.product.name == 'Concha');
    expect(concha.variants.map((v) => (v.name, v.priceCents)), [
      ('Vainilla', 950),
      ('Chocolate', 950),
    ]);
    expect(c.categories.map((k) => k.name), [
      'Pan dulce',
      'Salado',
      'Pays y pasteles',
      'Extras',
      'Pan frío',
    ]);
    final bag = c.products.singleWhere((p) => p.product.packSize != null);
    expect(bag.product.name, 'Bolsa pan frío (4 pzas)');
    expect(bag.product.packSize, 4);
    expect(bag.variants.single.priceCents, 2000);
    final piojosa = c.products.singleWhere((p) => p.product.name == 'Piojosa');
    expect(piojosa.variants.single.name, 'Pieza');
    expect(piojosa.variants.single.priceCents, 950);
    final covillano = c.products.singleWhere(
      (p) => p.product.name == 'Covillano',
    );
    expect(covillano.variants.single.priceCents, 1600);
  });

  test('M28: flavors sold as products of their own join as variants, '
      'keeping their sales', () async {
    final db = await _bakery();
    addTearDown(db.close);
    final repo = LocalCatalogRepository(db);
    final iva = (await db.select(db.catalogTaxRates).get()).first.id;
    final cat = await repo.saveCategory(name: 'Pan dulce');
    final vainilla = await repo.saveProduct(
      name: 'Concha vainilla',
      categoryId: cat,
      ivaRateId: iva,
      variants: [VariantDraft(name: 'Pieza', priceCents: 900)],
    );
    final chocolate = await repo.saveProduct(
      name: 'Concha chocolate',
      categoryId: cat,
      ivaRateId: iva,
      variants: [VariantDraft(name: 'Pieza', priceCents: 900)],
    );
    Future<List<String>> pieceIds(String productId) async => [
      for (final v in await (db.select(
        db.catalogVariants,
      )..where((x) => x.productId.equals(productId))).get())
        v.id,
    ];
    final ids = [...await pieceIds(vainilla), ...await pieceIds(chocolate)];

    await repo.loadPriceList(_list());
    final c = await repo.load();
    final concha = c.products.singleWhere((p) => p.product.name == 'Concha');
    expect(concha.product.id, vainilla);
    expect(concha.product.optionKind, 'FLAVOR');
    // The same variants (and so their sales), renamed and repriced.
    expect(concha.variants.map((v) => (v.id, v.name, v.priceCents)), [
      (ids[0], 'Vainilla', 950),
      (ids[1], 'Chocolate', 950),
    ]);
    expect(
      c.products
          .singleWhere((p) => p.product.name == 'Concha chocolate')
          .product
          .isActive,
      isFalse,
    );
    final again = await repo.loadPriceList(_list());
    expect((again.created, again.updated), (0, 0));
  });

  test('M28: a product already there keeps its own presentations unless '
      'the rest is hidden', () async {
    final db = await _bakery();
    addTearDown(db.close);
    final repo = LocalCatalogRepository(db);
    final iva = (await db.select(db.catalogTaxRates).get()).first.id;
    final cat = await repo.saveCategory(name: 'PAN DULCE');
    final dona = await repo.saveProduct(
      name: 'Doná',
      categoryId: cat,
      ivaRateId: iva,
      variants: [VariantDraft(name: 'Azúcar', priceCents: 1500)],
    );
    final other = await repo.saveProduct(
      name: 'Galleta',
      categoryId: cat,
      ivaRateId: iva,
      variants: [VariantDraft(name: 'Pieza', priceCents: 800)],
    );
    final kept = await repo.loadPriceList(_list());
    expect(kept.created, 60);
    var dv = (await repo.load()).products.singleWhere(
      (p) => p.product.id == dona,
    );
    expect(dv.variants.map((v) => v.name), ['Azúcar']);

    final hidden = await repo.loadPriceList(_list(), hideOthers: true);
    expect(hidden.updated, 1);
    expect(hidden.hidden, 1);
    final c = await repo.load();
    dv = c.products.singleWhere((p) => p.product.id == dona);
    expect(
      {for (final v in dv.variants) v.name: (v.isActive, v.priceCents)},
      {'Azúcar': (false, 1500), 'Pieza': (true, 1300)},
    );
    expect(
      c.products.singleWhere((p) => p.product.id == other).product.isActive,
      isFalse,
    );
    // Its category was reused, not copied.
    expect(c.categories, hasLength(5));
  });

  test('M28: the app ships the same price list as the server', () {
    expect(
      File('assets/catalog/precios-cliente.json').readAsStringSync(),
      File('../server/catalog/precios-cliente.json').readAsStringSync(),
    );
  });

  testWidgets('M28: Light shows ¿Cómo vamos? and Producción vs venta from '
      'the tablet, and prints the baker\'s list', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime(2026, 12, 12, 10);
    late AppDatabase db;
    await tester.runAsync(() async => db = await _demo(now));
    addTearDown(() => tester.runAsync(db.close));
    Widget app(Widget child) => ProviderScope(
      overrides: [
        tillDatabaseProvider.overrideWithValue(db),
        saleClockProvider.overrideWithValue(() => now),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(body: child),
      ),
    );

    await tester.pumpWidget(app(const LocalInsightsTab()));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    for (
      var i = 0;
      i < 20 && find.byKey(const Key('pulse')).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.byKey(const Key('pulse')), findsOneWidget);
    expect(find.byKey(const Key('pulse-net')), findsOneWidget);
    expect(find.byKey(const Key('insights-day')), findsOneWidget);

    await tester.pumpWidget(app(const LocalInsightsTab(production: true)));
    for (
      var i = 0;
      i < 20 && find.byKey(const Key('production')).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.byKey(const Key('production')), findsOneWidget);
    final l10n = await AppLocalizations.delegate.load(const Locale('es'));
    expect(find.text(l10n.rpBakerPrint), findsOneWidget);
    expect(find.text(l10n.rpBakerList), findsNothing);
  });
}
