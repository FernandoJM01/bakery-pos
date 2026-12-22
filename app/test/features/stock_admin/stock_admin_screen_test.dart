import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/features/stock_admin/presentation/stock_admin_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _branch = '0192e2b0-0100-7000-8000-000000000001';
const _other = '0192e2b0-0100-7000-8000-000000000002';
const _variant = '0192e2b0-0400-7000-8000-000000000001';
const _staff = '0192e2b0-0300-7000-8000-000000000001';
const _transfer = '0192e2b0-7700-7000-8000-000000000001';

void main() {
  late FakeApiInterceptor fake;

  setUp(() {
    fake = FakeApiInterceptor();
    // Its first-time tour (M31) is already seen here.
    fake.fakeTutorials['web.stock'] = '2026-12-22T12:00:00Z';
    fake.catalog.stockLevels.add({
      'branchId': _branch,
      'variantId': _variant,
      'productName': 'Concha',
      'variantName': 'Pieza',
      'onHand': -3,
      'freshUnits': 0,
      'dayOldUnits': 0,
      'wasteDueUnits': 0,
    });
    fake.catalog.stockEvents.add({
      'id': '0192e2b0-7800-7000-8000-000000000001',
      'kind': 'SALE',
      'quantity': -3,
      'lotId': null,
      'referenceType': 'sale',
      'referenceId': null,
      'staffId': _staff,
      'occurredAt': '2026-11-01T14:00:00.000Z',
    });
    fake.catalog.stockCheck = {
      'checkedAt': '2026-11-01T09:00:00.000Z',
      'rowsChecked': 10,
      'mismatches': 2,
    };
    fake.catalog.waste.addAll([
      for (final (i, cost) in [400, null].indexed)
        {
          'id': '0192e2b0-7900-7000-8000-00000000000$i',
          'branchId': _branch,
          'variantId': _variant,
          'productName': 'Concha',
          'variantName': 'Pieza',
          'quantity': 2,
          'reason': 'BURNT',
          'staffId': _staff,
          'occurredAt': '2026-11-01T14:00:00.000Z',
          'costCents': cost,
        },
    ]);
    fake.catalog.transfers.add({
      'id': _transfer,
      'fromBranchId': _branch,
      'toBranchId': _other,
      'status': 'SENT',
      'sentByStaffId': _staff,
      'sentAt': '2026-11-01T14:00:00.000Z',
      'flagged': false,
      'lines': [
        {
          'variantId': _variant,
          'productName': 'Concha',
          'variantName': 'Pieza',
          'producedOn': '2026-11-01',
          'quantitySent': 10,
          'quantityReceived': null,
        },
      ],
    });
  });

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1400, 1000);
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
          home: StockAdminScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('shows stock, a failed nightly check and a product ledger', (
    t,
  ) async {
    await pump(t);
    expect(find.byKey(const Key('stock-check')), findsOneWidget);
    expect(find.textContaining('2 diferencias'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(DataTable), matching: find.text('-3')),
      findsOneWidget,
    );
    await t.tap(
      find.descendant(of: find.byType(DataTable), matching: find.text('-3')),
    );

    await t.pumpAndSettle();
    expect(find.byKey(const Key('ledger')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('ledger')),
        matching: find.text('Venta'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'M21: Resumen shows waste cost and reasons; Movimientos filters by kind',
    (t) async {
      fake.catalog.stockEvents.add({
        'id': '0192e2b0-7800-7000-8000-000000000002',
        'kind': 'COUNT_ADJUST',
        'quantity': -1,
        'lotId': null,
        'referenceType': 'count',
        'referenceId': null,
        'staffId': _staff,
        'occurredAt': '2026-11-01T15:00:00.000Z',
        'variantId': _variant,
        'productName': 'Concha',
        'variantName': 'Pieza',
        'staffName': 'Ana',
      });
      await pump(t);
      expect(
        find.descendant(
          of: find.byKey(const Key('kpi-waste')),
          matching: find.text(r'$8.00'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('waste-reasons')),
          matching: find.text('Quemado'),
        ),
        findsOneWidget,
      );

      fake.catalog.countLines.add({
        'countId': '0192e2b0-7a00-7000-8000-000000000001',
        'occurredAt': '2026-11-01T15:00:00.000Z',
        'branchName': 'Sucursal Centro',
        'staffName': 'Ana',
        'variantId': _variant,
        'productName': 'Concha',
        'variantName': 'Pieza',
        'expected': 18,
        'counted': 15,
        'costCents': -2100,
      });
      fake.catalog.uncounted.add({
        'branchName': 'Sucursal Centro',
        'productName': 'Oreja',
        'variantName': 'Pieza',
        'onHand': 9,
      });
      await t.tap(find.byKey(const Key('tab-counts')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('counts-how')), findsOneWidget);
      expect(find.byKey(const Key('export-counts-pdf')), findsOneWidget);
      final row = find.byKey(
        const Key('count-0192e2b0-7a00-7000-8000-000000000001-$_variant'),
      );
      expect(
        find.descendant(of: row, matching: find.text('-3')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('Ana')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text(r'-$21.00')),
        findsOneWidget,
      );
      expect(find.text('Oreja · Pieza · 9 pzas'), findsOneWidget);
      await t.tap(find.byKey(const Key('counts-filter-over')));
      await t.pumpAndSettle();
      expect(row, findsNothing);
    },
  );

  testWidgets('M29: Merma shows its cost, reasons, ranking and records', (
    t,
  ) async {
    await pump(t);
    await t.tap(find.byKey(const Key('tab-waste')));
    await t.pumpAndSettle();
    expect(t.widget<Text>(find.byKey(const Key('waste-total'))).data, r'$8.00');
    expect(find.byKey(const Key('waste-reasons')), findsOneWidget);
    expect(find.byKey(const Key('export-waste-pdf')), findsOneWidget);
    expect(find.byKey(Key('waste-top-$_variant')), findsOneWidget);
    // One record with a cost, one with a dash.
    expect(
      find.descendant(
        of: find.byKey(const Key('waste-0192e2b0-7900-7000-8000-000000000000')),
        matching: find.text(r'$8.00'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('waste-0192e2b0-7900-7000-8000-000000000001')),
        matching: find.text('—'),
      ),
      findsOneWidget,
    );
    expect(
      t.widget<Text>(find.byKey(const Key('waste-uncosted'))).data,
      '2 pzas',
    );
  });

  testWidgets('F6: 9 received of 10 flags the transfer', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('tab-transfers')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('receive-$_transfer')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('receive-line-0')), '9');
    await t.tap(find.byKey(const Key('receive-save')));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.flag), findsOneWidget);
  });
}
