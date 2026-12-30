import 'dart:convert';
import 'dart:typed_data';

import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/auth/data/till_auth_service.dart';
import 'package:bakery_pos/features/auth/domain/approval_models.dart';
import 'package:bakery_pos/features/auth/domain/till_auth_state.dart';
import 'package:bakery_pos/features/printing/domain/documents.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:bakery_pos/features/sale/presentation/discount_dialog.dart';
import 'package:bakery_pos/features/sale/presentation/sale_screen.dart';
import 'package:bakery_pos/features/standalone/data/local_reports_repository.dart';
import 'package:bakery_pos/features/stock/data/stock_repository.dart';
import 'package:bakery_pos/features/till_catalog/data/photo_cache.dart';
import 'package:bakery_pos/features/till_catalog/data/till_catalog_repository.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/l10n/app_localizations_es.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sale_test_data.dart';

class _NoPhotos implements PhotoCache {
  @override
  Future<Uint8List?> get(String photoId) async => null;
}

class _Session extends TillSessionNotifier {
  _Session(this._session);
  final TillSession _session;
  @override
  TillSession? build() => _session;
}

TillSession _sessionOf(StaffEntry staff, List<String> permissions) =>
    TillSession(staff: staff, permissions: permissions, isOffline: true);

const _cashierPermissions = ['sale.create', 'stock.waste'];

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pumpAndSettle();
}

Future<void> _addStaff(AppDatabase db) async {
  for (final s in [cashier, manager]) {
    await db
        .into(db.staffEntries)
        .insert(
          StaffEntriesCompanion.insert(
            id: s.id,
            displayName: s.displayName,
            role: s.role,
            offlinePinVerifier: s.offlinePinVerifier,
            pinUpdatedAt: s.pinUpdatedAt,
          ),
        );
  }
}

void main() {
  late AppDatabase db;
  late List<String> approvalsAsked;
  ApprovalResult? approval;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    approvalsAsked = [];
    approval = null;
  });
  tearDown(() => db.close());

  Future<void> pumpSale(WidgetTester tester, TillSession session) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await seedTill(db);
      await _addStaff(db);
    });
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          tillCatalogRepositoryProvider.overrideWithValue(
            TillCatalogRepository(db, RestClient(Dio()).sync),
          ),
          photoCacheProvider.overrideWithValue(_NoPhotos()),
          tillSessionProvider.overrideWith(() => _Session(session)),
          enrolledBranchNameProvider.overrideWith(
            (_) async => 'Sucursal Centro',
          ),
          saleClockProvider.overrideWithValue(
            () => DateTime.utc(2026, 12, 30, 14),
          ),
          approvalRequesterProvider.overrideWithValue((
            context, {
            required action,
            reference,
          }) async {
            approvalsAsked.add(action);
            return approval;
          }),
        ],
        child: MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SaleScreen()),
        ),
      ),
    );
    await _settle(tester);
  }

  Future<List<Map<String, dynamic>>> wasted(WidgetTester tester) async => [
    for (final e in (await tester.runAsync(
      () => db.select(db.outboxEntries).get(),
    ))!)
      if (e.type == 'stock.wasted')
        jsonDecode(e.payload) as Map<String, dynamic>,
  ];

  testWidgets('no Merma button without stock.waste', (tester) async {
    await pumpSale(tester, _sessionOf(cashier, const ['sale.create']));
    expect(find.byKey(const Key('ticket-merma')), findsNothing);
  });

  testWidgets(
    'a cashier gives two conchas and galletas to an employee on one slip',
    (tester) async {
      await pumpSale(tester, _sessionOf(cashier, _cashierPermissions));
      await tester.tap(find.text('Concha'));
      await tester.tap(find.text('Concha'));
      await tester.tap(find.text('Galletas'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('ticket-merma')));
      await _settle(tester);
      expect(find.byKey(const Key('merma-dialog')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('merma-value'))).data,
        r'$38.00',
      );

      await tester.tap(find.byKey(const Key('merma-reason-EMPLOYEE')));
      await tester.pump();
      // Who is required for «Para empleado».
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('merma-save')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(Key('merma-who-${manager.id}')));
      await tester.enterText(
        find.byKey(const Key('merma-note')),
        'Lo autorizó el dueño',
      );
      await tester.pump();
      await tester.runAsync(
        () => tester.tap(find.byKey(const Key('merma-save'))),
      );
      await _settle(tester);

      expect(find.byKey(const Key('merma-dialog')), findsNothing);
      expect(approvalsAsked, isEmpty);
      final rows = await wasted(tester);
      expect(rows, hasLength(2));
      expect(rows.map((r) => r['quantity']), [2, 1]);
      for (final r in rows) {
        expect(r['reason'], 'EMPLOYEE');
        expect(r['staffId'], cashier.id);
        expect(r['recipientStaffId'], manager.id);
        expect(r['recipientName'], 'Carlos');
        expect(r['note'], 'Lo autorizó el dueño');
        expect(r['folio'], 'M-SUC1-02-000001');
        expect(r['slipId'], rows.first['slipId']);
      }
      expect(find.byKey(const Key('ticket-empty')), findsOneWidget);
    },
  );

  testWidgets('«Salió mal» needs no person; «Otra persona» takes a name', (
    tester,
  ) async {
    await pumpSale(tester, _sessionOf(cashier, _cashierPermissions));
    await tester.tap(find.text('Pastel'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ticket-merma')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('merma-reason-DEFECTIVE')));
    await tester.pump();
    expect(find.byKey(const Key('merma-who-other')), findsNothing);
    await tester.runAsync(
      () => tester.tap(find.byKey(const Key('merma-save'))),
    );
    await _settle(tester);
    var rows = await wasted(tester);
    expect(rows.single['reason'], 'DEFECTIVE');
    expect(rows.single.containsKey('recipientName'), isFalse);

    await tester.tap(find.text('Pastel'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ticket-merma')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('merma-reason-EMPLOYEE')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('merma-who-other')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('merma-other-name')),
      'Don Pepe',
    );
    await tester.pump();
    await tester.runAsync(
      () => tester.tap(find.byKey(const Key('merma-save'))),
    );
    await _settle(tester);
    rows = await wasted(tester);
    expect(rows.last['recipientName'], 'Don Pepe');
    expect(rows.last.containsKey('recipientStaffId'), isFalse);
    expect(rows.last['folio'], 'M-SUC1-02-000002');
  });

  testWidgets(
    'more than 20 pieces asks a manager; without the PIN nothing is saved',
    (tester) async {
      await pumpSale(tester, _sessionOf(cashier, _cashierPermissions));
      for (var i = 0; i < 21; i++) {
        await tester.tap(find.text('Galletas'));
      }
      await tester.pump();
      await tester.tap(find.byKey(const Key('ticket-merma')));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('merma-reason-UNSOLD')));
      await tester.pump();
      await tester.runAsync(
        () => tester.tap(find.byKey(const Key('merma-save'))),
      );
      await _settle(tester);
      expect(approvalsAsked, ['stock.waste']);
      expect(await wasted(tester), isEmpty);
      expect(find.byKey(const Key('merma-dialog')), findsOneWidget);

      approval = OfflineApprovalResult(
        id: 'a1',
        approverStaffId: manager.id,
        requesterStaffId: cashier.id,
        action: 'stock.waste',
        createdAt: DateTime.utc(2026, 12, 30),
      );
      await tester.runAsync(
        () => tester.tap(find.byKey(const Key('merma-save'))),
      );
      await _settle(tester);
      final rows = await wasted(tester);
      expect(rows.single['quantity'], 21);
      expect(rows.single['approvedBy'], manager.id);
    },
  );

  test('the slip says it is not a sale, who got the bread and the value', () {
    final doc = mermaSlipDocument(
      AppLocalizationsEs(),
      branch: 'Sucursal Centro',
      business: BusinessInfo.demo,
      folio: 'M-SUC1-02-000007',
      at: DateTime(2026, 12, 30, 7, 42),
      recordedBy: 'Ana',
      reason: 'Para empleado',
      recipient: 'Luis',
      note: 'Desayuno',
      lines: const [
        MermaSlipLine(name: 'Bolillo', quantity: 4, valueCents: 1200),
        MermaSlipLine(name: 'Concha', quantity: 1, valueCents: 1200),
      ],
    );
    final text = [for (final l in doc) '${l.left} ${l.right ?? ''}'].join('\n');
    expect(text, contains('COMPROBANTE DE MERMA'));
    expect(text, contains(r'NO ES VENTA · $0.00'));
    expect(text, contains('Folio: M-SUC1-02-000007'));
    expect(text, contains('Entregado a: Luis'));
    expect(text, contains('Nota: Desayuno'));
    expect(text, contains(r'Valor de venta $24.00'));
    expect(text, contains('Firma de quien recibe'));
  });

  test('wasteSlip without a folio prefix numbers M-000001', () async {
    await seedTill(db, prefix: null);
    final slip = await StockRepository(db, null).wasteSlip(
      lines: [WasteSlipLine(variantId: concha.variantId, quantity: 1)],
      reason: 'DEFECTIVE',
      staffId: cashier.id,
      now: DateTime.utc(2026, 12, 30),
    );
    expect(slip.folio, 'M-000001');
  });

  test('Light Reportes adds merma by reason and bread per employee', () async {
    await seedTill(db);
    final stock = StockRepository(db, null);
    final at = DateTime(2026, 12, 30, 9);
    for (final who in ['Luis', 'Luis', 'Rosa']) {
      await stock.wasteSlip(
        lines: [
          WasteSlipLine(variantId: concha.variantId, quantity: 2),
          WasteSlipLine(variantId: galletas.variantId, quantity: 1),
        ],
        reason: 'EMPLOYEE',
        staffId: cashier.id,
        recipientName: who,
        now: at,
      );
    }
    await stock.waste(
      variantId: concha.variantId,
      quantity: 3,
      reason: 'BURNT',
      staffId: cashier.id,
      now: at,
    );
    final r = await LocalReportsRepository(db)
        .report(DateTime(2026, 12, 30), DateTime(2026, 12, 31));
    expect(r.wasteByReason['EMPLOYEE']!.quantity, 9);
    expect(r.wasteByReason['BURNT']!.cents, 4500);
    final luis = r.wasteByRecipient['Luis']!;
    expect(luis.tickets, 2);
    expect(luis.quantity, 6);
    expect(luis.cents, 2 * (2 * 1500 + 800));
    expect(r.wasteRecipients.first.label, 'Luis');
  });
}
