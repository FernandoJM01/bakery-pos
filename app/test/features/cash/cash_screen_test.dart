import 'dart:convert';

import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/auth/data/till_auth_service.dart';
import 'package:bakery_pos/features/auth/domain/approval_models.dart';
import 'package:bakery_pos/features/auth/domain/till_auth_state.dart';
import 'package:bakery_pos/features/cash/data/cash_rules_store.dart';
import 'package:bakery_pos/features/cash/data/shift_repository.dart';
import 'package:bakery_pos/features/cash/domain/cash_rules.dart';
import 'package:bakery_pos/features/cash/domain/cash_totals.dart';
import 'package:bakery_pos/features/cash/presentation/cash_screen.dart';
import 'package:bakery_pos/features/cash/presentation/count_form.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:bakery_pos/features/sale/presentation/discount_dialog.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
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
  final approvals = <String>[];
  ApprovalResult? approval;

  TillSession sessionOf(StaffEntry staff, List<String> permissions) =>
      TillSession(staff: staff, permissions: permissions, isOffline: true);
  const cashierPerms = ['sale.create', 'cash.open_shift', 'cash.close_shift'];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    approvals.clear();
    approval = null;
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await t.pump();
    }
  }

  Future<void> pumpCash(WidgetTester t, TillSession session) async {
    t.view.physicalSize = const Size(1280, 1000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          tillSessionProvider.overrideWith(() => _Session(session)),
          enrolledBranchNameProvider.overrideWith((_) async => 'Centro'),
          saleClockProvider.overrideWithValue(
            () => DateTime.utc(2026, 11, 2, 15, 30),
          ),
          approvalRequesterProvider.overrideWithValue((
            context, {
            required action,
            reference,
          }) async {
            approvals.add(action);
            return approval;
          }),
        ],
        child: const MaterialApp(
          locale: Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: CashScreen()),
        ),
      ),
    );
    await settle(t);
  }

  /// Lets the live queries of the disposed tree finish.
  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> tapKey(WidgetTester t, String key) async {
    await t.ensureVisible(find.byKey(Key(key)).first);
    await t.pump();
    await t.runAsync(() => t.tap(find.byKey(Key(key)).first));
    await settle(t);
  }

  Future<void> openShift() => ShiftRepository(db).open(
    staff: cashier,
    count: const {20000: 3},
    now: DateTime.utc(2026, 11, 2),
  );

  testWidgets('a cashier counts the float and opens the shift', (t) async {
    await pumpCash(t, sessionOf(cashier, cashierPerms));
    await t.enterText(find.byKey(const Key('count-50000')), '2');
    await t.enterText(find.byKey(const Key('count-100')), '3');
    await t.pump();
    expect(find.text(r'Total: $1,003.00'), findsOneWidget);
    await tapKey(t, 'count-submit');
    expect(find.byKey(const Key('shift-open')), findsOneWidget);
    final shift = await t.runAsync(() => db.select(db.localShifts).getSingle());
    expect(shift!.floatCents, 100300);
    await finish(t);
  });

  testWidgets('Abrir turno is above the bills, so nobody has to scroll to '
      'find it', (t) async {
    await pumpCash(t, sessionOf(cashier, cashierPerms));
    final button = t.getTopLeft(find.byKey(const Key('count-submit')));
    final bills = t.getTopLeft(find.text('Billetes'));
    expect(button.dy, lessThan(bills.dy));
    await finish(t);
  });

  testWidgets('the float can be counted with + and −, and typed', (t) async {
    await pumpCash(t, sessionOf(cashier, cashierPerms));
    // Two $200 bills with +, one too many, then − takes it back.
    for (var i = 0; i < 3; i++) {
      await t.ensureVisible(find.byKey(const Key('count-plus-20000')));
      await t.tap(find.byKey(const Key('count-plus-20000')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('count-minus-20000')));
    await t.pump();
    expect(
      t.widget<Text>(find.byKey(const Key('count-subtotal-20000'))).data,
      r'$400.00',
    );
    // Ten $10 coins typed.
    await t.ensureVisible(find.byKey(const Key('count-1000')));
    await t.enterText(find.byKey(const Key('count-1000')), '10');
    await t.pump();
    expect(find.text(r'Total: $500.00'), findsOneWidget);
    // Limpiar empties it; − is off at zero.
    await t.ensureVisible(find.byKey(const Key('count-clear')));
    await t.tap(find.byKey(const Key('count-clear')));
    await t.pump();
    expect(find.text(r'Total: $0.00'), findsOneWidget);
    expect(
      t
          .widget<IconButton>(find.byKey(const Key('count-minus-20000')))
          .onPressed,
      isNull,
    );
    await t.ensureVisible(find.byKey(const Key('count-plus-50000')));
    await t.tap(find.byKey(const Key('count-plus-50000')));
    await t.pump();
    await tapKey(t, 'count-submit');
    final shift = await t.runAsync(() => db.select(db.localShifts).getSingle());
    expect(shift!.floatCents, 50000);
    await finish(t);
  });

  testWidgets('E4: a cashier\'s movement asks for a manager; refused without', (
    t,
  ) async {
    await t.runAsync(openShift);
    // Caja sin PIN: the owner turned off bank drops without a PIN, and
    // Urgente, so a manager is the only way.
    await t.runAsync(
      () => writeCashRules(
        db,
        CashRules.defaults.copyWith(bankDropNoPin: false, allowUrgent: false),
      ),
    );
    await pumpCash(t, sessionOf(cashier, cashierPerms));
    await tapKey(t, 'cash-out');
    await t.enterText(find.byKey(const Key('movement-amount')), '100');
    await t.pump();
    await tapKey(t, 'movement-reason-BANK_DROP');
    await t.enterText(find.byKey(const Key('movement-payee')), 'Luis');
    await t.pump();
    await tapKey(t, 'movement-save');
    expect(approvals, ['cash.movement']);
    expect(find.byKey(const Key('movement-error')), findsOneWidget);
    expect(
      await t.runAsync(() => db.select(db.localCashMovements).get()),
      isEmpty,
    );

    approval = OfflineApprovalResult(
      id: 'a',
      approverStaffId: manager.id,
      requesterStaffId: cashier.id,
      action: 'cash.movement',
      createdAt: DateTime.utc(2026),
    );
    await tapKey(t, 'movement-save');
    final m = await t.runAsync(
      () => db.select(db.localCashMovements).getSingle(),
    );
    expect(m!.amountCents, 10000);
    expect(m.approverStaffId, manager.id);
    expect(m.noPin, isFalse);
    expect(m.slipFolio, isNull);
    await finish(t);
  });

  testWidgets('M27: a salida says what was bought and who was paid, '
      'typed on the keypad', (t) async {
    await t.runAsync(openShift);
    await pumpCash(t, sessionOf(manager, [...cashierPerms, 'cash.movement']));
    await tapKey(t, 'cash-out');
    for (final k in ['1', '5', '0']) {
      await tapKey(t, 'movement-key-$k');
    }
    await tapKey(t, 'movement-reason-PURCHASE');
    await tapKey(t, 'movement-save');
    expect(find.text('Escribe qué se compró'), findsOneWidget);
    await t.enterText(find.byKey(const Key('movement-note')), 'Vasos y tapas');
    await t.enterText(
      find.byKey(const Key('movement-payee')),
      'Abarrotes Mary',
    );
    await t.pump();
    expect(find.text(r'Sacar $150.00'), findsOneWidget);
    await tapKey(t, 'movement-save');
    final m = await t.runAsync(
      () => db.select(db.localCashMovements).getSingle(),
    );
    expect(m!.kind, 'OUT');
    expect(m.reason, 'PURCHASE');
    expect(m.amountCents, 15000);
    expect(m.note, 'Vasos y tapas');
    expect(m.payee, 'Abarrotes Mary');
    final out = await t.runAsync(
      () => (db.select(
        db.outboxEntries,
      )..where((e) => e.type.equals('cash.movement'))).getSingle(),
    );
    expect((jsonDecode(out!.payload) as Map)['payee'], 'Abarrotes Mary');

    // The next one offers who was paid before; a person needs a name.
    await tapKey(t, 'cash-out');
    await t.enterText(find.byKey(const Key('movement-amount')), '50');
    await tapKey(t, 'movement-reason-PERSON_PAYMENT');
    await tapKey(t, 'movement-save');
    expect(find.text('Escribe a quién se le pagó'), findsOneWidget);
    expect(find.byKey(const Key('movement-payee-suggest-0')), findsOneWidget);
    await tapKey(t, 'movement-payee-suggest-0');
    await tapKey(t, 'movement-save');
    final both = await t.runAsync(() => db.select(db.localCashMovements).get());
    expect(both!.map((m) => m.payee), everyElement('Abarrotes Mary'));
    await finish(t);
  });

  testWidgets('M27: meter efectivo offers only the reasons for putting in', (
    t,
  ) async {
    await t.runAsync(openShift);
    await pumpCash(t, sessionOf(manager, [...cashierPerms, 'cash.movement']));
    await tapKey(t, 'cash-in');
    expect(
      find.byKey(const Key('movement-reason-CHANGE_FUND')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('movement-reason-PURCHASE')), findsNothing);
    await tapKey(t, 'movement-kind-OUT');
    expect(find.byKey(const Key('movement-reason-PURCHASE')), findsOneWidget);
    await finish(t);
  });

  testWidgets('M27: a manager sees what the drawer should hold, the corte X '
      'and a suggested safe drop; the movement shows who was paid', (t) async {
    await t.runAsync(openShift);
    await t.runAsync(
      () => ShiftRepository(db).addMovement(
        shiftId: 'x',
        kind: CashKind.cashIn,
        amountCents: 300000,
        reason: CashReason.changeFund,
        staffId: manager.id,
        now: DateTime.utc(2026, 11, 2, 10),
      ),
    );
    // The movement belongs to the open shift.
    await t.runAsync(() async {
      final shift = await db.select(db.localShifts).getSingle();
      await db.customStatement(
        "UPDATE local_cash_movements SET shift_id = '${shift.id}'",
      );
    });
    await pumpCash(
      t,
      sessionOf(manager, [...cashierPerms, 'cash.movement', 'reports.branch']),
    );
    expect(
      t.widget<Text>(find.byKey(const Key('live-expected'))).data,
      r'$3,600.00',
    );
    expect(find.byKey(const Key('corte-x')), findsOneWidget);
    expect(find.text(r'Retirar $3,000.00 sugerido'), findsOneWidget);
    expect(find.text('Fondo de cambio'), findsWidgets);

    await tapKey(t, 'cash-suggest-drop');
    expect(
      t
          .widget<TextField>(find.byKey(const Key('movement-amount')))
          .controller!
          .text,
      '3000.00',
    );
    await tapKey(t, 'movement-save');
    await settle(t);
    expect(
      t.widget<Text>(find.byKey(const Key('live-expected'))).data,
      r'$600.00',
    );
    expect(find.text('Retiro a caja fuerte'), findsWidgets);
    expect(find.text('Hecho en este turno'), findsOneWidget);
    await finish(t);
  });

  testWidgets('M27: a cashier counts blind: no expected amount, no corte X', (
    t,
  ) async {
    await t.runAsync(openShift);
    await pumpCash(t, sessionOf(cashier, cashierPerms));
    expect(find.byKey(const Key('live-expected')), findsNothing);
    expect(find.byKey(const Key('corte-x')), findsNothing);
    expect(find.byKey(const Key('cash-suggest-drop')), findsNothing);
    expect(find.text('Conteo a ciegas'), findsOneWidget);
    await finish(t);
  });

  testWidgets(
    'E5: nothing shows the expected amount before the count is confirmed',
    (t) async {
      await t.runAsync(openShift);
      await pumpCash(t, sessionOf(cashier, cashierPerms));
      expect(find.byKey(const Key('live-expected')), findsNothing);
      await tapKey(t, 'cash-close');

      // The float itself shows on the panel behind; the dialog shows no amount.
      final dialog = find.byType(BlindCloseDialog);
      expect(
        find.descendant(
          of: dialog,
          matching: find.byKey(const Key('close-expected')),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: dialog, matching: find.text(r'$600.00')),
        findsNothing,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('Esperado')),
        findsNothing,
      );

      await t.enterText(find.byKey(const Key('count-20000')), '3');
      await t.pump();
      await tapKey(t, 'count-submit');
      // The confirmation still shows only what was counted.
      expect(find.byKey(const Key('close-expected')), findsNothing);
      await tapKey(t, 'close-confirm');

      expect(
        t.widget<Text>(find.byKey(const Key('close-expected'))).data,
        r'$600.00',
      );
      expect(
        t.widget<Text>(find.byKey(const Key('close-difference'))).data,
        r'$0.00',
      );
      await tapKey(t, 'close-see-z');
      expect(find.byKey(const Key('z-report')), findsOneWidget);
    },
  );

  testWidgets('E7: a flagged close needs a note before it syncs', (t) async {
    await t.runAsync(openShift);
    await pumpCash(t, sessionOf(cashier, cashierPerms));
    await tapKey(t, 'cash-close');
    await t.enterText(find.byKey(const Key('count-20000')), '2');
    await t.pump();
    await tapKey(t, 'count-submit');
    await tapKey(t, 'close-confirm');
    expect(find.byKey(const Key('close-flagged')), findsWidgets);
    await tapKey(t, 'close-to-note');

    Future<List<String>> types() async => [
      for (final r in await db.select(db.outboxEntries).get()) r.type,
    ];
    expect(await t.runAsync(types), isNot(contains('shift.closed')));

    await t.enterText(find.byKey(const Key('close-note')), 'Faltó un billete');
    await t.pump();
    await tapKey(t, 'close-note-save');
    expect(await t.runAsync(types), contains('shift.closed'));
    final rows = await t.runAsync(() => db.select(db.outboxEntries).get());
    final closed = rows!.firstWhere((r) => r.type == 'shift.closed');
    expect((jsonDecode(closed.payload) as Map)['note'], 'Faltó un billete');
    await finish(t);
  });

  testWidgets('M31: the float can be typed as a total, and the till '
      'remembers that way', (t) async {
    await pumpCash(t, sessionOf(cashier, cashierPerms));
    await tapKey(t, 'count-mode-typed');
    for (final k in ['1', '2', '5', '0', '.', '5']) {
      await tapKey(t, 'count-key-$k');
    }
    expect(
      t.widget<Text>(find.byKey(const Key('count-typed-total'))).data,
      r'$1,250.50',
    );
    await tapKey(t, 'count-key-del');
    await tapKey(t, 'count-key-del');
    // A quick amount replaces what was typed.
    await tapKey(t, 'count-quick-100000');
    expect(
      t.widget<Text>(find.byKey(const Key('count-typed-total'))).data,
      r'$1,000.00',
    );
    await tapKey(t, 'count-submit');
    expect(find.byKey(const Key('shift-open')), findsOneWidget);
    final shift = await t.runAsync(() => db.select(db.localShifts).getSingle());
    expect(shift!.floatCents, 100000);
    final opened = await t.runAsync(
      () => db.select(db.outboxEntries).getSingle(),
    );
    final payload = jsonDecode(opened!.payload) as Map;
    expect(payload['floatCents'], 100000);
    expect(payload['count'], isEmpty);
    final mode = await t.runAsync(
      () => (db.select(
        db.syncStateEntries,
      )..where((e) => e.key.equals(cashCountTypedKey))).getSingle(),
    );
    expect(mode!.intValue, 1);
    await finish(t);
  });

  testWidgets('M31: a blind close takes a typed total; nothing is listed '
      'by bill', (t) async {
    await t.runAsync(openShift);
    await pumpCash(t, sessionOf(cashier, cashierPerms));
    await tapKey(t, 'cash-close');
    // What was counted carries over when switching to the typed total.
    await t.enterText(find.byKey(const Key('count-20000')), '3');
    await t.pump();
    await tapKey(t, 'count-mode-typed');
    expect(
      t.widget<Text>(find.byKey(const Key('count-typed-total'))).data,
      r'$600.00',
    );
    expect(find.byKey(const Key('close-expected')), findsNothing);
    await tapKey(t, 'count-submit');
    await tapKey(t, 'close-confirm');
    expect(
      t.widget<Text>(find.byKey(const Key('close-difference'))).data,
      r'$0.00',
    );
    final rows = await t.runAsync(() => db.select(db.outboxEntries).get());
    final closed = rows!.firstWhere((r) => r.type == 'shift.closed');
    final payload = jsonDecode(closed.payload) as Map;
    expect(payload['countedCents'], 60000);
    expect(payload['count'], isEmpty);
    await finish(t);
  });
}
