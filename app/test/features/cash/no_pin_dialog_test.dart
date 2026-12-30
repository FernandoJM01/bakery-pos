import 'dart:convert';

import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/auth/data/till_auth_service.dart';
import 'package:bakery_pos/features/auth/domain/approval_models.dart';
import 'package:bakery_pos/features/auth/domain/till_auth_state.dart';
import 'package:bakery_pos/features/cash/data/shift_repository.dart';
import 'package:bakery_pos/features/cash/domain/cash_totals.dart';
import 'package:bakery_pos/features/cash/presentation/cash_screen.dart';
import 'package:bakery_pos/features/printing/data/printer_service.dart';
import 'package:bakery_pos/features/printing/domain/escpos.dart';
import 'package:bakery_pos/features/sale/data/sale_repository.dart';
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

/// Keeps what would have been printed; [works] false is no printer.
class _Printer extends PrinterService {
  _Printer(super.db);
  final docs = <List<PrintLine>>[];
  bool works = true;

  @override
  Future<bool> print(List<PrintLine> doc, {bool openDrawer = false}) async {
    if (works) docs.add(doc);
    return works;
  }
}

String _text(List<PrintLine> doc) =>
    [for (final l in doc) '${l.left} ${l.right ?? ''}'].join('\n');

/// Caja sin PIN (Fernando, 30 Dec 2026) at the till.
void main() {
  late AppDatabase db;
  late _Printer printer;
  final approvals = <String>[];
  ApprovalResult? approval;
  const cashierPerms = ['sale.create', 'cash.open_shift', 'cash.close_shift'];
  late String shiftId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    printer = _Printer(db);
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

  Future<void> pumpCash(WidgetTester t) async {
    t.view.physicalSize = const Size(1280, 1000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() async {
      await db.setSessionValue(folioPrefixKey, 'C1');
      shiftId = await ShiftRepository(db).open(
        staff: cashier,
        count: const {50000: 2},
        now: DateTime.utc(2026, 12, 30, 13),
      );
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          tillSessionProvider.overrideWith(
            () => _Session(
              TillSession(
                staff: cashier,
                permissions: cashierPerms,
                isOffline: true,
              ),
            ),
          ),
          enrolledBranchNameProvider.overrideWith((_) async => 'Centro'),
          printerServiceProvider.overrideWithValue(printer),
          saleClockProvider.overrideWithValue(
            () => DateTime.utc(2026, 12, 30, 15, 42),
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

  Future<void> typeIn(WidgetTester t, String key, String text) async {
    await t.ensureVisible(find.byKey(Key(key)));
    await t.enterText(find.byKey(Key(key)), text);
    await t.pump();
  }

  Future<void> salida(
    WidgetTester t, {
    required String amount,
    String reason = 'PURCHASE',
    String? what,
    String? who,
  }) async {
    await tapKey(t, 'cash-out');
    await typeIn(t, 'movement-amount', amount);
    await tapKey(t, 'movement-reason-$reason');
    if (what != null) await typeIn(t, 'movement-note', what);
    if (who != null) await typeIn(t, 'movement-payee', who);
  }

  Future<List<LocalCashMovement>> moves(WidgetTester t) async =>
      (await t.runAsync(() => db.select(db.localCashMovements).get()))!;

  testWidgets('within the limit a cashier takes cash out with no PIN; the '
      'slip prints and the cashier sees only what is left', (t) async {
    await pumpCash(t);
    await salida(t, amount: '150', what: 'Tanque de gas');
    expect(
      find.text(r'Sin PIN · te quedan $1,000.00 de $1,000.00 en este turno'),
      findsOneWidget,
    );
    expect(find.text('Guardar e imprimir comprobante'), findsOneWidget);
    expect(find.byKey(const Key('movement-no-pin-notice')), findsOneWidget);

    // Who received it is required without a PIN.
    await tapKey(t, 'movement-save');
    expect(find.byKey(const Key('movement-error')), findsOneWidget);
    expect(await moves(t), isEmpty);

    await typeIn(t, 'movement-payee', 'Don Beto (gasero)');
    await tapKey(t, 'movement-save');
    expect(approvals, isEmpty);
    final m = (await moves(t)).single;
    expect(m.noPin, isTrue);
    expect(m.approverStaffId, isNull);
    expect(m.slipFolio, 'S-C1-000001');
    final slip = _text(printer.docs.single);
    expect(slip, contains('COMPROBANTE DE SALIDA'));
    expect(slip, contains('Recibió: Don Beto (gasero)'));
    expect(slip, contains('(ciento cincuenta pesos 00/100 M.N.)'));
    expect(slip, contains('Sin PIN · Por revisar del dueño'));
    // Never what the drawer should hold.
    expect(find.textContaining('Debe haber'), findsNothing);

    await tapKey(t, 'cash-out');
    expect(
      find.text(r'Sin PIN · te quedan $850.00 de $1,000.00 en este turno'),
      findsOneWidget,
    );
    await finish(t);
  });

  testWidgets('a safe drop needs no PIN and does not count', (t) async {
    await pumpCash(t);
    await salida(t, amount: '2500', reason: 'SAFE_DROP');
    expect(find.text('Sin PIN · no cuenta en el límite'), findsOneWidget);
    await tapKey(t, 'movement-save');
    expect(approvals, isEmpty);
    final m = (await moves(t)).single;
    expect(m.noPin, isTrue);
    expect(m.slipFolio, 'S-C1-000001');
    expect(
      await t.runAsync(() => ShiftRepository(db).noPinUsedCents(shiftId)),
      0,
    );
    await finish(t);
  });

  testWidgets('over the limit: Urgente needs why, then saves and prints '
      'URGENTE', (t) async {
    await pumpCash(t);
    await t.runAsync(
      () => ShiftRepository(db).addMovement(
        shiftId: shiftId,
        kind: CashKind.cashOut,
        amountCents: 90000,
        reason: CashReason.purchase,
        note: 'Harina',
        payee: 'Molino',
        staffId: cashier.id,
        now: DateTime.utc(2026, 12, 30, 14),
        noPin: true,
        folioPrefix: 'C1',
      ),
    );
    await salida(
      t,
      amount: '1200',
      reason: 'SUPPLIER_PAYMENT',
      who: 'Harinera del Valle',
    );
    await tapKey(t, 'movement-save');
    expect(find.byKey(const Key('over-limit-dialog')), findsOneWidget);
    expect(
      find.textContaining(r'puedes sacar hasta $100.00 más sin PIN'),
      findsOneWidget,
    );
    await tapKey(t, 'over-limit-urgent');
    await tapKey(t, 'over-limit-save-urgent');
    expect(find.text('Escribe por qué no podía esperar'), findsOneWidget);
    await typeIn(
      t,
      'over-limit-why',
      'El proveedor no deja la harina sin pago',
    );
    await tapKey(t, 'over-limit-save-urgent');
    expect(approvals, isEmpty);
    final m = (await moves(t)).firstWhere((x) => x.amountCents == 120000);
    expect(m.urgent, isTrue);
    expect(m.urgentReason, 'El proveedor no deja la harina sin pago');
    expect(m.slipFolio, 'S-C1-000002');
    expect(_text(printer.docs.single), contains('*** URGENTE ***'));
    final payload = jsonDecode(
      (await t.runAsync(() => db.select(db.outboxEntries).get()))!.last.payload,
    ) as Map<String, dynamic>;
    expect(payload['urgent'], isTrue);
    await finish(t);
  });

  testWidgets('over the limit: the PIN path is the approval as before, '
      'with no slip', (t) async {
    await pumpCash(t);
    await salida(t, amount: '1500', what: 'Horno', who: 'Técnico');
    await tapKey(t, 'movement-save');
    approval = OfflineApprovalResult(
      id: 'a',
      approverStaffId: manager.id,
      requesterStaffId: cashier.id,
      action: 'cash.movement',
      createdAt: DateTime.utc(2026),
    );
    await tapKey(t, 'over-limit-pin');
    expect(approvals, ['cash.movement']);
    final m = (await moves(t)).single;
    expect(m.noPin, isFalse);
    expect(m.approverStaffId, manager.id);
    expect(m.slipFolio, isNull);
    expect(printer.docs, isEmpty);
    await finish(t);
  });

  testWidgets('with no printer it is saved anyway and offers a reprint', (
    t,
  ) async {
    printer.works = false;
    await pumpCash(t);
    await salida(t, amount: '80', reason: 'PERSON_PAYMENT', who: 'Lupita');
    await tapKey(t, 'movement-save');
    expect((await moves(t)).single.slipFolio, 'S-C1-000001');
    expect(find.textContaining('no se imprimió'), findsOneWidget);
    printer.works = true;
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Reimprimir'));
    await settle(t);
    expect(printer.docs, hasLength(1));
    await finish(t);
  });

  testWidgets('putting cash in needs no PIN and prints nothing', (t) async {
    await pumpCash(t);
    await tapKey(t, 'cash-in');
    await typeIn(t, 'movement-amount', '500');
    await tapKey(t, 'movement-reason-CHANGE_RETURN');
    expect(find.text('Sin PIN · queda como aviso'), findsOneWidget);
    await tapKey(t, 'movement-save');
    expect(approvals, isEmpty);
    final m = (await moves(t)).single;
    expect(m.noPin, isTrue);
    expect(m.slipFolio, isNull);
    expect(printer.docs, isEmpty);
    await finish(t);
  });
}
