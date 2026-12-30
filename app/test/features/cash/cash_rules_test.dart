import 'dart:convert';

import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/cash/data/cash_rules_store.dart';
import 'package:bakery_pos/features/cash/data/shift_repository.dart';
import 'package:bakery_pos/features/cash/domain/cash_rules.dart';
import 'package:bakery_pos/features/cash/domain/cash_totals.dart';
import 'package:bakery_pos/features/printing/domain/documents.dart';
import 'package:bakery_pos/features/printing/domain/escpos.dart';
import 'package:bakery_pos/l10n/app_localizations_es.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sale/sale_test_data.dart';

/// Caja sin PIN (Fernando, 30 Dec 2026).
void main() {
  group('the rules', () {
    const rules = CashRules.defaults;
    NoPinCheck out(
      int amount,
      int used, {
      CashReason r = CashReason.purchase,
    }) => checkNoPin(
      rules,
      kind: CashKind.cashOut,
      reason: r,
      amountCents: amount,
      usedCents: used,
    );

    test(r'the limit is $1,000.00 a shift, exactly', () {
      expect(rules.cashOutNoPinLimitCents, 100000);
      expect(out(40000, 60000), NoPinCheck.free);
      expect(out(40001, 60000), NoPinCheck.overLimit);
    });

    test('drops go without a PIN and never count; off, they need one', () {
      expect(out(900000, 100000, r: CashReason.safeDrop), NoPinCheck.free);
      expect(out(900000, 100000, r: CashReason.bankDrop), NoPinCheck.free);
      expect(
        checkNoPin(
          rules.copyWith(bankDropNoPin: false),
          kind: CashKind.cashOut,
          reason: CashReason.bankDrop,
          amountCents: 1,
          usedCents: 0,
        ),
        NoPinCheck.overLimit,
      );
      expect(
        usedOfLimit([
          (kind: 'OUT', reason: 'PURCHASE', amountCents: 30000, urgent: false),
          (kind: 'OUT', reason: 'SAFE_DROP', amountCents: 50000, urgent: false),
          (kind: 'OUT', reason: 'BANK_DROP', amountCents: 50000, urgent: false),
          (kind: 'OUT', reason: 'OTHER', amountCents: 90000, urgent: true),
          (kind: 'IN', reason: 'OTHER', amountCents: 90000, urgent: false),
        ]),
        30000,
      );
    });

    test('without Urgente, over the limit is a PIN', () {
      expect(
        checkNoPin(
          rules.copyWith(allowUrgent: false),
          kind: CashKind.cashOut,
          reason: CashReason.purchase,
          amountCents: 100001,
          usedCents: 0,
        ),
        NoPinCheck.needsPin,
      );
    });

    test('putting cash in follows its own toggle', () {
      NoPinCheck cashIn(CashRules r) => checkNoPin(
        r,
        kind: CashKind.cashIn,
        reason: CashReason.changeFund,
        amountCents: 999999,
        usedCents: 0,
      );
      expect(cashIn(rules), NoPinCheck.free);
      expect(cashIn(rules.copyWith(cashInNoPin: false)), NoPinCheck.needsPin);
    });

    test('round-trips as JSON and keeps defaults for what is missing', () {
      final r = rules.copyWith(cashOutNoPinLimitCents: 50000);
      expect(CashRules.fromJson(r.toJson()), r);
      expect(
        CashRules.fromJson(const {'allowUrgent': false}).mermaPieceLimit,
        20,
      );
    });
  });

  group('amount in words', () {
    test('as a Mexican slip writes it', () {
      expect(pesosInWords(15000), '(ciento cincuenta pesos 00/100 M.N.)');
      expect(pesosInWords(100), '(un peso 00/100 M.N.)');
      expect(pesosInWords(10000), '(cien pesos 00/100 M.N.)');
      expect(pesosInWords(120050), '(mil doscientos pesos 50/100 M.N.)');
      expect(
        pesosInWords(2131500),
        '(veintiún mil trescientos quince pesos 00/100 M.N.)',
      );
      expect(pesosInWords(9999), '(noventa y nueve pesos 99/100 M.N.)');
      expect(pesosInWords(100000000), '(un millón de pesos 00/100 M.N.)');
    });
  });

  group('on the till', () {
    late AppDatabase db;
    late ShiftRepository shifts;
    final now = DateTime.utc(2026, 12, 30, 15);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      shifts = ShiftRepository(db);
    });
    tearDown(() => db.close());

    test('the rules are kept on the tablet; defaults until set', () async {
      expect(await readCashRules(db), CashRules.defaults);
      await writeCashRules(db, CashRules.defaults.copyWith(mermaPieceLimit: 5));
      expect((await readCashRules(db)).mermaPieceLimit, 5);
    });

    test('a no-PIN salida takes the next S- folio and counts in the '
        'limit; a drop and an Urgente do not', () async {
      final shift = await shifts.open(
        staff: cashier,
        count: const {50000: 2},
        now: now,
      );
      Future<SavedMovement> add(
        int amount, {
        CashReason reason = CashReason.purchase,
        bool urgent = false,
        CashKind kind = CashKind.cashOut,
      }) => shifts.addMovement(
        shiftId: shift,
        kind: kind,
        amountCents: amount,
        reason: reason,
        note: 'Gas',
        payee: 'Don Beto',
        staffId: cashier.id,
        now: now,
        noPin: true,
        urgent: urgent,
        urgentReason: urgent ? 'No podía esperar' : null,
        folioPrefix: 'T1',
      );
      final first = await add(15000);
      expect(first.slipFolio, 'S-T1-000001');
      expect(
        (await add(20000, reason: CashReason.safeDrop)).slipFolio,
        'S-T1-000002',
      );
      await add(50000, urgent: true);
      final cashIn = await add(9000, kind: CashKind.cashIn);
      expect(cashIn.slipFolio, isNull);
      expect(await shifts.noPinUsedCents(shift), 15000);

      final payloads = [
        for (final r in await db.select(db.outboxEntries).get())
          if (r.type == 'cash.movement')
            jsonDecode(r.payload) as Map<String, dynamic>,
      ];
      expect(payloads.first, containsPair('noPin', true));
      expect(payloads.first, containsPair('slipFolio', 'S-T1-000001'));
      expect(payloads.first.containsKey('urgent'), isFalse);
      expect(payloads[2], containsPair('urgent', true));
      expect(payloads[2], containsPair('urgentReason', 'No podía esperar'));

      // Light: the owner reviews once; it stays in the history.
      expect(await shifts.noPinMovements(), hasLength(4));
      await shifts.reviewNoPin(
        first.id,
        outcome: 'UNAUTHORIZED',
        note: 'No avisó',
        reviewerName: 'Dueño',
        now: now,
      );
      await shifts.reviewNoPin(
        first.id,
        outcome: 'REVIEWED',
        reviewerName: 'Otro',
        now: now,
      );
      expect(await shifts.noPinMovements(), hasLength(3));
      final all = await shifts.noPinMovements(all: true);
      final done = all.firstWhere((m) => m.id == first.id);
      expect(done.reviewOutcome, 'UNAUTHORIZED');
      expect(done.reviewNote, 'No avisó');
      expect((await shifts.movements(shift)), hasLength(4));
    });
  });

  test('the «Comprobante de salida» has what the mockup shows', () {
    final l10n = AppLocalizationsEs();
    String text(List<PrintLine> lines) =>
        [for (final l in lines) '${l.left} ${l.right ?? ''}'].join('\n');
    final doc = text(
      cashOutSlipDocument(
        l10n,
        branch: 'Sucursal Centro',
        business: BusinessInfo.demo,
        folio: 'S-C1-000012',
        at: DateTime(2026, 12, 30, 9, 42),
        shiftOpenedAt: DateTime(2026, 12, 30, 7, 2),
        reason: 'Compra de insumos',
        what: 'Tanque de gas',
        receivedBy: 'Don Beto (gasero)',
        givenBy: 'Ana',
        amountCents: 15000,
        amountInWords: pesosInWords(15000),
      ),
    );
    for (final s in [
      'COMPROBANTE DE SALIDA',
      'Folio S-C1-000012',
      'Compra de insumos',
      'Qué: Tanque de gas',
      'Recibió: Don Beto (gasero)',
      'Entregó: Ana',
      r'$150.00',
      '(ciento cincuenta pesos 00/100 M.N.)',
      'Sin PIN · Por revisar del dueño',
      'Firma de quien recibe',
      'Firma de quien entrega',
    ]) {
      expect(doc, contains(s));
    }
    expect(doc, isNot(contains('URGENTE')));
    final urgent = text(
      cashOutSlipDocument(
        l10n,
        branch: null,
        business: BusinessInfo.demo,
        folio: 'S-000001',
        at: DateTime(2026, 12, 30),
        shiftOpenedAt: DateTime(2026, 12, 30),
        reason: 'Pago a proveedor',
        givenBy: 'Ana',
        amountCents: 120000,
        amountInWords: pesosInWords(120000),
        urgent: true,
        urgentReason: 'El proveedor no deja la harina',
      ),
    );
    expect(urgent, contains('*** URGENTE ***'));
    expect(urgent, contains('Por qué: El proveedor no deja la harina'));
    expect(urgent, isNot(contains('Por revisar')));
  });
}
