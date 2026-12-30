import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/cash/data/cash_rules_store.dart';
import 'package:bakery_pos/features/cash/data/shift_repository.dart';
import 'package:bakery_pos/features/cash/domain/cash_totals.dart';
import 'package:bakery_pos/features/cash/presentation/cash_settings_screen.dart';
import 'package:bakery_pos/features/shifts_admin/presentation/shifts_admin_screen.dart';
import 'package:bakery_pos/features/standalone/presentation/local_cash_tab.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../sale/sale_test_data.dart';

Map<String, dynamic> _move(
  String id, {
  required String state,
  String kind = 'OUT',
  int amount = 15000,
  bool urgent = false,
}) => {
  'id': id,
  'shiftId': 'shift-1',
  'branchId': 'b1',
  'branchName': 'Centro',
  'deviceName': 'Caja 1',
  'tillNumber': 1,
  'shiftOpenedAt': '2026-12-30T14:00:00.000Z',
  'kind': kind,
  'amountCents': amount,
  'reason': kind == 'IN' ? 'FLOAT_TOP_UP' : 'PURCHASE',
  'note': 'Gas',
  'payee': kind == 'IN' ? null : 'Don Beto',
  'staffId': 's1',
  'staffName': 'Ana',
  'occurredAt': '2026-12-30T16:00:00.000Z',
  'urgent': urgent,
  'urgentReason': urgent ? 'Se acabó el gas' : null,
  'slipFolio': kind == 'IN' ? null : 'S-T1-00000${id.length}',
  'outsideRules': false,
  'state': state,
  'reviewNote': null,
  'reviewedAt': null,
  'reviewedByName': null,
};

Widget _app(List<Override> overrides, Widget home) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    locale: const Locale('es', 'MX'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: home),
  ),
);

void _size(WidgetTester t) {
  t.view.physicalSize = const Size(1400, 1100);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

void main() {
  test('Administración › Caja is for whoever manages settings', () {
    expect(
      getPermittedBackofficeRoutes(['settings.manage']),
      contains(AppRoutes.backofficeCash),
    );
    expect(
      getPermittedBackofficeRoutes(['reports.branch']),
      isNot(contains(AppRoutes.backofficeCash)),
    );
  });

  testWidgets('back office: Turnos › Movimientos sin PIN lists Urgente '
      'first; the owner marks one no autorizado with a note', (t) async {
    _size(t);
    final fake = FakeApiInterceptor();
    fake.noPinMovements.addAll([
      _move('aa', state: 'PENDING'),
      _move('bbb', state: 'URGENT', amount: 180000, urgent: true),
      _move('c', state: 'NOTICE', kind: 'IN', amount: 50000),
    ]);
    final dio = Dio()..interceptors.add(fake);
    await t.pumpWidget(
      _app([
        restClientProvider.overrideWithValue(RestClient(dio)),
        dioProvider.overrideWithValue(dio),
      ], ShiftsAdminScreen(today: DateTime(2026, 12, 30))),
    );
    await t.pumpAndSettle();
    // Urgente and Por revisar count; the Aviso does not.
    expect(find.text('Movimientos sin PIN · 2'), findsWidgets);

    await t.tap(find.byKey(const Key('tu-tab-no-pin')));
    await t.pumpAndSettle();
    final rows = [
      for (final id in ['bbb', 'aa', 'c'])
        t.getTopLeft(find.byKey(Key('no-pin-row-$id'))).dy,
    ];
    expect(rows[0] < rows[1] && rows[1] < rows[2], isTrue);
    // The first open one is shown: the Urgente, with why.
    expect(find.text('Se acabó el gas'), findsOneWidget);

    await t.enterText(find.byKey(const Key('no-pin-note')), 'Avisa antes');
    await t.tap(find.byKey(const Key('no-pin-unauthorized')));
    await t.pumpAndSettle();
    expect(fake.noPinReviews.single, {
      'id': 'bbb',
      'outcome': 'UNAUTHORIZED',
      'note': 'Avisa antes',
    });
    expect(find.byKey(const Key('no-pin-row-bbb')), findsNothing);
    expect(find.text('Movimientos sin PIN · 1'), findsWidgets);

    // An entrada is only an Aviso: it can be marked revisado, nothing else.
    await t.tap(find.byKey(const Key('no-pin-row-c')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('no-pin-unauthorized')), findsNothing);
    expect(find.byKey(const Key('no-pin-reviewed')), findsOneWidget);

    // Reviewed ones come back with «Ver también los revisados».
    await t.tap(find.byKey(const Key('no-pin-show-all')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('no-pin-row-bbb')), findsOneWidget);
  });

  testWidgets('back office: Administración › Caja saves the new limit and '
      'the merma limits', (t) async {
    _size(t);
    final fake = FakeApiInterceptor();
    final dio = Dio()..interceptors.add(fake);
    await t.pumpWidget(
      _app([dioProvider.overrideWithValue(dio)], const CashSettingsScreen()),
    );
    await t.pumpAndSettle();
    expect(
      t.widget<TextField>(find.byKey(const Key('cr-limit'))).controller!.text,
      '1000.00',
    );
    await t.enterText(find.byKey(const Key('cr-limit')), '1500');
    await t.tap(find.byKey(const Key('cr-bank-drop')));
    await t.enterText(find.byKey(const Key('cr-merma-pieces')), '30');
    await t.tap(find.byKey(const Key('cr-save')));
    await t.pumpAndSettle();
    final put = fake.cashSettingsPuts.single;
    expect(put['cashOutNoPinLimitCents'], 150000);
    expect(put['bankDropNoPin'], false);
    expect(put['safeDropNoPin'], true);
    expect(put['mermaPieceLimit'], 30);
    expect(put['mermaValueLimitCents'], 20000);
    expect(find.byKey(const Key('cr-saved')), findsOneWidget);

    // Not a number: nothing is sent.
    await t.enterText(find.byKey(const Key('cr-merma-pieces')), '');
    await t.tap(find.byKey(const Key('cr-save')));
    await t.pumpAndSettle();
    expect(fake.cashSettingsPuts, hasLength(1));
  });

  testWidgets('Light: Administrar › Caja reviews on the tablet and keeps the '
      'rules there', (t) async {
    _size(t);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final shifts = ShiftRepository(db);
    final now = DateTime.utc(2026, 12, 30, 15);
    final shift = await shifts.open(
      staff: cashier,
      count: const {50000: 2},
      now: now,
    );
    final saved = await shifts.addMovement(
      shiftId: shift,
      kind: CashKind.cashOut,
      amountCents: 15000,
      reason: CashReason.purchase,
      note: 'Gas',
      payee: 'Don Beto',
      staffId: cashier.id,
      now: now,
      noPin: true,
      folioPrefix: 'T1',
    );
    await t.pumpWidget(
      _app([tillDatabaseProvider.overrideWithValue(db)], const LocalCashTab()),
    );
    await t.pumpAndSettle();
    expect(find.byKey(Key('no-pin-row-${saved.id}')), findsOneWidget);
    expect(find.textContaining('S-T1-000001'), findsWidgets);

    await t.tap(find.byKey(const Key('no-pin-reviewed')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('no-pin-empty')), findsOneWidget);
    final done = (await shifts.noPinMovements(all: true)).single;
    expect(done.reviewOutcome, 'REVIEWED');

    await t.tap(find.byKey(const Key('lc-settings')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('cr-urgent')));
    await t.tap(find.byKey(const Key('cr-save')));
    await t.pumpAndSettle();
    expect((await readCashRules(db)).allowUrgent, isFalse);
  });
}
