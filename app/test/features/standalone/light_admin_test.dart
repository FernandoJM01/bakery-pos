import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/edition/edition.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/auth/data/till_auth_service.dart';
import 'package:bakery_pos/features/auth/domain/till_auth_state.dart';
import 'package:bakery_pos/features/auth/presentation/till_home_screen.dart';
import 'package:bakery_pos/features/printing/data/bluetooth_printer.dart';
import 'package:bakery_pos/features/printing/data/printer_service.dart';
import 'package:bakery_pos/features/printing/domain/business_info.dart';
import 'package:bakery_pos/features/printing/domain/escpos.dart';
import 'package:bakery_pos/features/sale/data/sale_repository.dart';
import 'package:bakery_pos/features/standalone/data/light_demo_seed.dart';
import 'package:bakery_pos/features/standalone/data/local_catalog_repository.dart';
import 'package:bakery_pos/features/standalone/data/local_reports_repository.dart';
import 'package:bakery_pos/features/standalone/data/local_staff_repository.dart';
import 'package:bakery_pos/features/standalone/data/standalone_setup.dart';
import 'package:bakery_pos/features/standalone/domain/pin_hasher.dart';
import 'package:bakery_pos/features/standalone/presentation/standalone_setup_screen.dart';
import 'package:bakery_pos/features/standalone/domain/role_permissions.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../fakes/idle_sync.dart';
import '../../fakes/memory_secure_storage.dart';

/// Argon2 is slow on purpose; these tests only need a stand-in.
class _FakeHasher extends PinHasher {
  const _FakeHasher();
  @override
  Future<String> hash(String pin) async => 'fake-$pin';
}

class _FakeBluetooth extends BluetoothPrinter {
  _FakeBluetooth();
  final sent = <(String, Uint8List)>[];
  @override
  Future<void> send(String address, Uint8List bytes) async =>
      sent.add((address, bytes));
}

Future<(AppDatabase, String)> _setUp() async {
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
  final owner = (await db.getAllStaff()).single.id;
  return (db, owner);
}

void main() {
  setupFlowTests();

  test('M27: Light routes have no Producción, Pedidos or Horno but add '
      'Administrar', () {
    final all = [
      'sale.create',
      'cash.open_shift',
      'stock.production_entry',
      'orders.pickup',
      'oven.board',
      'reports.branch',
      'staff.manage',
    ];
    final connected = getPermittedTillRoutes(all);
    expect(connected, contains(AppRoutes.tillProduction));
    expect(connected, isNot(contains(AppRoutes.tillAdmin)));
    // Reportes for the owner on a connected tablet; Light has Administrar.
    expect(connected, contains(AppRoutes.tillInsights));
    expect(
      getPermittedTillRoutes(['sale.create', 'cash.open_shift']),
      isNot(contains(AppRoutes.tillInsights)),
    );
    final light = getPermittedTillRoutes(all, EditionCapabilities.standalone);
    expect(light, isNot(contains(AppRoutes.tillProduction)));
    expect(light, isNot(contains(AppRoutes.tillOrders)));
    expect(light, isNot(contains(AppRoutes.tillOven)));
    expect(light, containsAll([AppRoutes.tillSales, AppRoutes.tillAdmin]));
    expect(light, isNot(contains(AppRoutes.tillInsights)));
    // Setup never grants what Light turns off.
    final granted = EditionCapabilities.standalone.grantable(ownerPermissions);
    expect(granted, isNot(contains('stock.production_entry')));
    expect(granted.where((p) => p.startsWith('orders.')), isEmpty);
    expect(granted, contains('staff.manage'));
  });

  test(
    'M27: employees — PIN, roles, never the last owner nor yourself',
    () async {
      final (db, owner) = await _setUp();
      addTearDown(db.close);
      final staff = LocalStaffRepository(db, const _FakeHasher());
      final ana = await staff.add(name: ' Ana ', role: 'CASHIER', pin: '1111');
      expect((await db.getStaffById(ana))!.displayName, 'Ana');
      expect((await db.getStaffById(ana))!.offlinePinVerifier, 'fake-1111');

      // The only owner cannot stop being one or be removed.
      await expectLater(
        staff.update(owner, name: 'Rosa', role: 'CASHIER', byStaffId: ana),
        throwsA(
          isA<LocalStaffException>().having((e) => e.code, 'code', 'lastOwner'),
        ),
      );
      await expectLater(
        staff.remove(owner, byStaffId: owner),
        throwsA(
          isA<LocalStaffException>().having((e) => e.code, 'code', 'self'),
        ),
      );
      await expectLater(
        staff.remove(owner, byStaffId: ana),
        throwsA(
          isA<LocalStaffException>().having((e) => e.code, 'code', 'lastOwner'),
        ),
      );

      await staff.update(
        ana,
        name: 'Ana López',
        role: 'BRANCH_MANAGER',
        pin: '2222',
        byStaffId: owner,
      );
      final updated = (await db.getStaffById(ana))!;
      expect(updated.role, 'BRANCH_MANAGER');
      expect(updated.offlinePinVerifier, 'fake-2222');

      await staff.remove(ana, byStaffId: owner);
      expect(await db.getStaffById(ana), isNull);
    },
  );

  test('M27: products — presentations are added, renamed, and a removed one '
      'is hidden, never deleted', () async {
    final (db, _) = await _setUp();
    addTearDown(db.close);
    final repo = LocalCatalogRepository(db);
    final cat = await repo.saveCategory(name: 'Pan dulce', color: '#C2410C');
    final id = await repo.saveProduct(
      name: 'Concha',
      categoryId: cat,
      ivaRateId: 'iva-0',
      variants: [
        VariantDraft(name: 'Vainilla', priceCents: 1200),
        VariantDraft(name: 'Chocolate', priceCents: 1400),
      ],
    );
    var c = await repo.load();
    final concha = c.products.single;
    expect(concha.product.name, 'Concha');
    expect(concha.variants.map((v) => v.priceCents), [1200, 1400]);

    final vainilla = concha.variants.firstWhere((v) => v.name == 'Vainilla');
    await repo.saveProduct(
      id: id,
      name: 'Concha',
      categoryId: cat,
      ivaRateId: 'iva-16',
      iepsRateId: 'ieps-8',
      variants: [
        VariantDraft(id: vainilla.id, name: 'Vainilla', priceCents: 1300),
      ],
    );
    c = await repo.load();
    final after = c.products.single;
    expect(after.product.ivaRateId, 'iva-16');
    expect(after.product.iepsRateId, 'ieps-8');
    expect(after.variants, hasLength(2));
    expect(
      after.variants.firstWhere((v) => v.id == vainilla.id).priceCents,
      1300,
    );
    expect(
      after.variants.firstWhere((v) => v.name == 'Chocolate').isActive,
      isFalse,
    );

    await repo.setProductActive(id, false);
    expect((await repo.load()).products.single.product.isActive, isFalse);
  });

  test('M27: reports add up sales, leave voided ones apart and list the '
      'cortes', () async {
    final (db, owner) = await _setUp();
    addTearDown(db.close);
    final repo = LocalCatalogRepository(db);
    final cat = await repo.saveCategory(name: 'Pan', color: '#C2410C');
    await repo.saveProduct(
      name: 'Bolillo',
      categoryId: cat,
      ivaRateId: 'iva-0',
      variants: [VariantDraft(name: 'Pieza', priceCents: 300)],
    );
    final variant = (await repo.load()).products.single.variants.single.id;
    final day = DateTime(2026, 12, 12);
    Future<void> sale(
      int n,
      int cents, {
      String status = 'COMPLETED',
      int hour = 9,
      String method = 'CASH',
    }) async {
      final id = 'sale-$n';
      await db
          .into(db.localSales)
          .insert(
            LocalSalesCompanion.insert(
              id: id,
              folio: 'T1-$n',
              folioNumber: n,
              cashierStaffId: owner,
              cashierName: 'Rosa',
              occurredAt: day.add(Duration(hours: hour)).toUtc(),
              grossCents: cents,
              discountCents: 0,
              totalCents: cents,
              tenderedCents: cents,
              changeCents: 0,
              status: Value(status),
              paymentMethod: Value(method),
            ),
          );
      await db
          .into(db.localSaleLines)
          .insert(
            LocalSaleLinesCompanion.insert(
              saleId: id,
              lineNo: 1,
              variantId: variant,
              productName: 'Bolillo',
              variantName: 'Pieza',
              quantity: cents ~/ 300,
              unitPriceCents: 300,
              grossCents: cents,
              lineDiscountCents: 0,
              orderDiscountCents: 0,
              netCents: cents,
              ivaRateId: 'iva-0',
              ivaBp: 0,
              iepsBp: 0,
              baseCents: cents,
              iepsCents: 0,
              ivaCents: 0,
            ),
          );
    }

    await sale(1, 3000);
    await sale(2, 1500, hour: 13);
    await sale(3, 900, status: 'VOIDED');
    final r = await LocalReportsRepository(db)
        .report(day, day.add(const Duration(days: 1)));
    expect(r.netCents, 4500);
    expect(r.tickets, 2);
    expect(r.voided, 1);
    expect(r.voidedCents, 900);
    expect(r.byHour[9], 3000);
    expect(r.byHour[13], 1500);
    expect(r.byCashier['Rosa']!.tickets, 2);
    final bolillo = r.byProduct.values.single;
    expect(bolillo.quantity, 15);
    expect(bolillo.cents, 4500);

    final yesterday = await LocalReportsRepository(db)
        .report(day.subtract(const Duration(days: 1)), day);
    expect(yesterday.tickets, 0);
  });

  test('M27: a Bluetooth printer gets the same ticket bytes with the chosen '
      'code page', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final bt = _FakeBluetooth();
    var tcp = 0;
    final service = PrinterService(db, (_, _, _) async => tcp++, bt);
    expect(await service.print([const PrintLine('Hola')]), isFalse);

    await service.saveBluetooth('66:02:BD:06:18:7B', 'Kinwodon');
    await service.saveCodePage(2);
    final c = (await service.config())!;
    expect(c.kind, PrinterKind.bluetooth);
    expect(c.btName, 'Kinwodon');
    expect(c.codePage, 2);

    expect(await service.print([const PrintLine('Piña')]), isTrue);
    expect(tcp, 0);
    final (address, bytes) = bt.sent.single;
    expect(address, '66:02:BD:06:18:7B');
    expect(
      bytes,
      EscPos.document([const PrintLine('Piña')], codePageNumber: 2),
    );

    // Back to the network printer.
    await service.saveConfig('192.168.1.50', 9100);
    expect(await service.print([const PrintLine('Hola')]), isTrue);
    expect(tcp, 1);
  });

  test('M27: finishing setup does not rebuild the HTTP client or the '
      'sign-in service, so the router keeps the session', () async {
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(
          SecureStorageService(MemorySecureStorage()),
        ),
        tillDatabaseProvider.overrideWithValue(
          AppDatabase(NativeDatabase.memory()),
        ),
      ],
    );
    addTearDown(container.dispose);
    final dio = container.read(dioProvider);
    final auth = container.read(tillAuthServiceProvider);
    container.read(editionProvider.notifier).set(Edition.standalone);
    expect(container.read(dioProvider), same(dio));
    expect(container.read(tillAuthServiceProvider), same(auth));
    // And from now on nothing leaves the tablet.
    await expectLater(
      dio.get<dynamic>('/health'),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.connectionError,
        ),
      ),
    );
  });

  test('M27: demo data — four roles, a catalog, a week of sales and '
      'Producción on for the Panadero', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime(2026, 12, 12, 10);
    await LightDemoSeed(
      db,
      SecureStorageService(MemorySecureStorage()),
      const _FakeHasher(),
    ).run(now: now);
    final staff = await db.getAllStaff();
    expect(staff.map((s) => s.role).toSet(), {
      'OWNER',
      'BRANCH_MANAGER',
      'CASHIER',
      'BAKER',
    });
    expect((await LocalCatalogRepository(db).load()).products, hasLength(21));
    final week = await LocalReportsRepository(db)
        .report(DateTime(2026, 12, 5), DateTime(2026, 12, 12));
    expect(week.tickets, greaterThan(150));
    expect(week.shifts, hasLength(7));
    expect(week.netCents, greaterThan(0));
    expect(await db.getPermissionsForRole('BAKER'), [
      'stock.production_entry',
      'stock.waste',
    ]);
    // The next real sale continues the folio count.
    final last = await SaleRepository(db).lastFolioNumber();
    expect(last, greaterThan(150));

    // Turning Producción off takes production away from every role; Merma
    // (stock.waste) stays, the till records employee bread without it.
    await applyLightRoles(db, EditionCapabilities.standalone);
    expect(await db.getPermissionsForRole('BAKER'), ['stock.waste']);
    expect(await db.getPermissionsForRole('CASHIER'), contains('stock.waste'));
    expect(
      await db.getPermissionsForRole('OWNER'),
      isNot(contains('stock.production_entry')),
    );
  });

  testWidgets('M27: the Light home shows Administrar and the Light pill, '
      'and no Producción, Pedidos or Horno', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    final owner = StaffEntry(
      id: '0192e2b0-0010-7000-8000-000000000010',
      displayName: 'Rosa',
      role: 'OWNER',
      offlinePinVerifier: 'v',
      pinUpdatedAt: DateTime.utc(2026, 1, 1),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...idleSyncOverrides,
          tillDatabaseProvider.overrideWithValue(
            AppDatabase(NativeDatabase.memory()),
          ),
          editionProvider.overrideWith(
            () => EditionNotifier(Edition.standalone),
          ),
          tillSessionProvider.overrideWith(
            () => _StaticSession(
              TillSession(
                staff: owner,
                permissions: ownerPermissions,
                isOffline: true,
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TillHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('es', 'MX'));
    expect(find.text(l10n.navSales), findsWidgets);
    expect(find.text(l10n.navAdmin), findsWidgets);
    expect(find.text(l10n.navProduction), findsNothing);
    expect(find.text(l10n.navOrders), findsNothing);
    expect(find.text(l10n.navOven), findsNothing);
    expect(find.byKey(const Key('status-light')), findsOneWidget);
  });
}

void setupFlowTests() {
  testWidgets('M27: setup asks the business, then the owner and PIN, and '
      'leaves the tablet ready as Light', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final mem = MemorySecureStorage();
    final storage = SecureStorageService(mem);
    final router = GoRouter(
      initialLocation: AppRoutes.tillSetup,
      routes: [
        GoRoute(
          path: AppRoutes.tillSetup,
          builder: (_, _) => const StandaloneSetupScreen(),
        ),
        GoRoute(
          path: AppRoutes.tillLogin,
          builder: (_, _) => const Text('login', key: Key('at-login')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          secureStorageProvider.overrideWithValue(storage),
          standaloneSetupProvider.overrideWithValue(
            StandaloneSetup(db, storage, const _FakeHasher()),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Nothing moves on without a name.
    await tester.tap(find.byKey(const Key('setup-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('setup-owner')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('setup-trade')),
      'Panadería La Espiga',
    );
    await tester.enterText(find.byKey(const Key('setup-branch')), 'Centro');
    await tester.tap(find.byKey(const Key('setup-next')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('setup-owner')), 'Rosa');
    await tester.enterText(find.byKey(const Key('setup-pin')), '4821');
    await tester.enterText(find.byKey(const Key('setup-pin2')), '4820');
    await tester.tap(find.byKey(const Key('setup-finish')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('at-login')), findsNothing);

    await tester.enterText(find.byKey(const Key('setup-pin2')), '4821');
    await tester.tap(find.byKey(const Key('setup-finish')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('at-login')), findsOneWidget);
    expect(Edition.parse(await storage.getEdition()), Edition.standalone);
    expect(await storage.getEnrolledBranchName(), 'Centro');
    final owner = (await db.getAllStaff()).single;
    expect(owner.displayName, 'Rosa');
    expect(owner.offlinePinVerifier, 'fake-4821');
  });
}

class _StaticSession extends TillSessionNotifier {
  _StaticSession(this._initial);
  final TillSession _initial;
  @override
  TillSession? build() => _initial;
  @override
  Future<List<String>> refreshPermissions() async => _initial.permissions;
}
