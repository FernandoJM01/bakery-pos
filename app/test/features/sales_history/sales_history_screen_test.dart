import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/auth/data/till_auth_service.dart';
import 'package:bakery_pos/features/auth/domain/till_auth_state.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:bakery_pos/features/sales_history/data/sales_history_repository.dart';
import 'package:bakery_pos/features/sales_history/presentation/sales_history_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sale/sale_test_data.dart';

class _Session extends TillSessionNotifier {
  _Session(this.value);
  final TillSession value;
  @override
  TillSession? build() => value;
}

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 11, 12);

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> sale(
    String id,
    int n, {
    required String? shiftId,
    required int cents,
    required DateTime at,
    String status = 'COMPLETED',
  }) async {
    await db
        .into(db.localSales)
        .insert(
          LocalSalesCompanion.insert(
            id: id,
            folio: 'C1-$n',
            folioNumber: n,
            shiftId: Value(shiftId),
            cashierStaffId: cashier.id,
            cashierName: 'Ana',
            occurredAt: at,
            grossCents: cents,
            discountCents: 0,
            totalCents: cents,
            tenderedCents: 20000,
            changeCents: 20000 - cents,
            status: Value(status),
          ),
        );
    await db
        .into(db.localSaleLines)
        .insert(
          LocalSaleLinesCompanion.insert(
            saleId: id,
            lineNo: 1,
            variantId: concha.variantId,
            productName: 'Concha',
            variantName: 'Pieza',
            quantity: cents ~/ 1500,
            unitPriceCents: 1500,
            grossCents: cents,
            lineDiscountCents: 0,
            orderDiscountCents: 0,
            netCents: cents,
            ivaRateId: iva0,
            ivaBp: 0,
            iepsBp: 0,
            baseCents: cents,
            iepsCents: 0,
            ivaCents: 0,
          ),
        );
  }

  Future<void> seed() async {
    await seedTill(db);
    // seedTill opens 'test-shift' for the cashier.
    await sale(
      's1',
      1,
      shiftId: 'old',
      cents: 3000,
      at: now.subtract(const Duration(days: 1)),
    );
    await sale(
      's2',
      2,
      shiftId: 'test-shift',
      cents: 4500,
      at: now.subtract(const Duration(hours: 2)),
    );
    await sale(
      's3',
      3,
      shiftId: 'test-shift',
      cents: 1500,
      at: now.subtract(const Duration(hours: 1)),
    );
  }

  Future<void> pump(WidgetTester t, List<String> permissions) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(seed);
    // No network: every call fails, as on a till that lost the internet.
    final offline = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) => h.reject(
            DioException(
              requestOptions: o,
              type: DioExceptionType.connectionError,
            ),
          ),
        ),
      );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          restClientProvider.overrideWithValue(RestClient(offline)),
          enrolledBranchIdProvider.overrideWith((_) async => 'branch-1'),
          tillSessionProvider.overrideWith(
            () => _Session(
              TillSession(
                staff: cashier,
                permissions: permissions,
                isOffline: true,
              ),
            ),
          ),
          saleClockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          locale: Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SalesHistoryScreen()),
        ),
      ),
    );
    await settle(t);
  }

  testWidgets(
    'M26: a cashier sees only the sales of their open shift, offline, '
    'with the detail of the latest one',
    (t) async {
      await pump(t, const ['sale.create']);
      expect(find.text('Mis ventas de este turno'), findsOneWidget);
      expect(find.byKey(const Key('history-C1-2')), findsOneWidget);
      expect(find.byKey(const Key('history-C1-3')), findsOneWidget);
      expect(find.byKey(const Key('history-C1-1')), findsNothing);
      expect(t.widget<Text>(find.byKey(const Key('history-count'))).data, '2');
      expect(
        t.widget<Text>(find.byKey(const Key('history-sold'))).data,
        r'$60.00',
      );
      // The newest is open on the right; tap the other one.
      expect(
        t.widget<Text>(find.byKey(const Key('history-folio'))).data,
        'C1-3',
      );
      await t.tap(find.byKey(const Key('history-C1-2')));
      await settle(t);
      expect(
        t.widget<Text>(find.byKey(const Key('history-folio'))).data,
        'C1-2',
      );
      expect(
        t.widget<Text>(find.byKey(const Key('history-total'))).data,
        r'$45.00',
      );
      expect(find.byKey(const Key('history-range')), findsNothing);
    },
  );

  testWidgets('M26: search finds a ticket by folio', (t) async {
    await pump(t, const ['sale.create']);
    await t.enterText(find.byKey(const Key('history-search')), 'c1-2');
    await t.pump();
    expect(find.byKey(const Key('history-C1-2')), findsOneWidget);
    expect(find.byKey(const Key('history-C1-3')), findsNothing);
  });

  testWidgets(
    'M26: a manager sees the whole day; with no internet the till shows '
    'its own sales and says so',
    (t) async {
      await pump(t, const ['sale.create', 'reports.branch']);
      expect(find.text('Toda la sucursal'), findsOneWidget);
      expect(find.byKey(const Key('history-range')), findsOneWidget);
      expect(find.byKey(const Key('history-offline')), findsOneWidget);
      expect(find.byKey(const Key('history-C1-2')), findsOneWidget);
      expect(find.byKey(const Key('history-C1-1')), findsNothing);
      await t.tap(find.text('Ayer'));
      await settle(t);
      expect(find.byKey(const Key('history-C1-1')), findsOneWidget);
      expect(find.byKey(const Key('history-C1-2')), findsNothing);
    },
  );

  test('M26: the reprint is marked as a copy and keeps the folio', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('es', 'MX'));
    final s = HistorySale(
      id: 's2',
      folio: 'C1-2',
      occurredAt: now,
      cashierName: 'Ana',
      totalCents: 4500,
      refundedCents: 0,
      status: 'COMPLETED',
      lineCount: 1,
      local: true,
      prepaid: false,
    );
    final doc = reprintDocument(
      l10n,
      s,
      const HistoryDetail(
        lines: [HistoryLine('Concha', 3, 4500, 0)],
        totalCents: 4500,
        discountCents: 0,
        tenderedCents: 5000,
        changeCents: 500,
        prepaid: false,
        refundedCents: 0,
      ),
      now: now,
    );
    final text = doc.map((l) => l.left).join('\n');
    expect(text, contains('COPIA'));
    expect(text, contains('C1-2'));
  });
}
