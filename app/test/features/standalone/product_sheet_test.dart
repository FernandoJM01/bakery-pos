import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/printing/domain/business_info.dart';
import 'package:bakery_pos/features/standalone/data/local_catalog_repository.dart';
import 'package:bakery_pos/features/standalone/data/standalone_setup.dart';
import 'package:bakery_pos/features/standalone/domain/pin_hasher.dart';
import 'package:bakery_pos/features/standalone/presentation/product_sheet.dart';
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

void main() {
  late AppDatabase db;
  late LocalCatalogRepository repo;
  late String pan;
  late String bebidas;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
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
    repo = LocalCatalogRepository(db);
    pan = await repo.saveCategory(name: 'Pan dulce', color: '#F3E1C7');
    bebidas = await repo.saveCategory(name: 'Bebidas', color: '#E6EDD5');
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester t, {AdminProduct? product}) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final catalog = await t.runAsync(repo.load);
    await t.pumpWidget(
      ProviderScope(
        overrides: [tillDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showProductSheet(
                  context,
                  catalog: catalog!,
                  product: product,
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
  }

  Future<void> save(WidgetTester t, String key) async {
    await t.tap(find.byKey(Key(key)));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pumpAndSettle();
  }

  testWidgets('M27: a new product with a category chip, two presentations '
      'and 16 % IVA is saved; the preview follows what is typed', (t) async {
    await open(t);
    expect(find.byKey(const Key('product-dialog')), findsOneWidget);
    await t.enterText(find.byKey(const Key('product-name')), 'Café de olla');
    await t.tap(find.byKey(Key('product-category-$bebidas')));
    await t.enterText(find.byKey(const Key('variant-price-0')), '25');
    await t.tap(find.byKey(const Key('variant-suggest-Grande')));
    await t.pump();
    await t.enterText(find.byKey(const Key('variant-price-1')), '35');
    await t.tap(find.text('IVA 16%'));
    await t.pump();
    expect(find.text('Café de olla'), findsWidgets);
    await save(t, 'product-save');
    expect(find.byKey(const Key('product-dialog')), findsNothing);

    final p = (await t.runAsync(repo.load))!.products.single;
    expect(p.product.name, 'Café de olla');
    expect(p.product.categoryId, bebidas);
    expect(p.product.ivaRateId, isNot('iva-0'));
    expect(p.variants.map((v) => (v.name, v.priceCents)), [
      ('Pieza', 2500),
      ('Grande', 3500),
    ]);
  });

  testWidgets('M27: "Guardar y agregar otro" keeps the panel open, clean, '
      'in the same category', (t) async {
    await open(t);
    await t.enterText(find.byKey(const Key('product-name')), 'Concha');
    await t.enterText(find.byKey(const Key('variant-price-0')), '12');
    await save(t, 'product-save-next');
    expect(find.byKey(const Key('product-dialog')), findsOneWidget);
    final name = t.widget<TextFormField>(find.byKey(const Key('product-name')));
    expect(name.controller!.text, isEmpty);
    await t.enterText(find.byKey(const Key('product-name')), 'Oreja');
    await t.enterText(find.byKey(const Key('variant-price-0')), '14');
    await save(t, 'product-save');
    final names = (await t.runAsync(repo.load))!.products
        .map((p) => (p.product.name, p.product.categoryId));
    expect(names, containsAll([('Concha', pan), ('Oreja', pan)]));
  });

  testWidgets('M27: a price is required before saving', (t) async {
    await open(t);
    await t.enterText(find.byKey(const Key('product-name')), 'Bolillo');
    await t.tap(find.byKey(const Key('product-save')));
    await t.pumpAndSettle();
    expect(find.text('Precio mayor a 0'), findsOneWidget);
    expect(find.byKey(const Key('product-dialog')), findsOneWidget);
  });
}
