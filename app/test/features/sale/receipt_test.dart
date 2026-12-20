import 'dart:async';

import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/printing/domain/documents.dart';
import 'package:bakery_pos/features/printing/domain/escpos.dart';
import 'package:bakery_pos/features/sale/data/sale_repository.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:bakery_pos/features/sale/presentation/receipt_dialog.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/l10n/app_localizations_es.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../printing/escpos_test.dart' as escpos;

const _concha = SaleItem(
  variantId: 'v1',
  productName: 'Concha',
  variantName: 'Vainilla',
  unitPriceCents: 1500,
  ivaRateId: 'iva0',
  ivaBp: 0,
);
const _oldConcha = SaleItem(
  variantId: 'v1',
  productName: 'Concha',
  variantName: 'Vainilla',
  unitPriceCents: 1100,
  fullPriceCents: 2200,
  dayOld: true,
  ivaRateId: 'iva0',
  ivaBp: 0,
);

SaleReceipt _receipt() {
  const ticket = Ticket(
    lines: [
      TicketLine(item: _concha, quantity: 2),
      TicketLine(item: _oldConcha, quantity: 1),
    ],
  );
  return SaleReceipt(
    saleId: 's1',
    folio: 'SUC1-02-000007',
    occurredAt: DateTime(2026, 12, 11, 9, 30),
    cashierName: 'Ana',
    ticket: ticket,
    totals: ticket.totals,
    tenderedCents: 5000,
    changeCents: 900,
  );
}

void main() {
  test('the plain piece is left off ticket lines; real options stay', () {
    final l10n = AppLocalizationsEs();
    SaleItem item(String product, String variant) => SaleItem(
      variantId: 'v',
      productName: product,
      variantName: variant,
      unitPriceCents: 1800,
      ivaRateId: 'iva0',
      ivaBp: 0,
    );
    expect(
      receiptLineName(l10n, item('Pay de queso', 'Pieza')),
      'Pay de queso',
    );
    expect(receiptLineName(l10n, item('Bolillo', 'piezas ')), 'Bolillo');
    expect(
      receiptLineName(l10n, item('Concha', 'Vainilla')),
      l10n.saleLineTitle('Concha', 'Vainilla'),
    );
  });

  final l10n = AppLocalizationsEs();

  test('M19: the ticket has the business, the branch address, day-old at '
      'its normal price, and the folio as a CODE128 barcode', () {
    final doc = receiptDocument(l10n, _receipt(), 'Sucursal Centro');
    final text = [for (final l in doc) '${l.left} ${l.right ?? ''}'].join('\n');
    expect(doc.first.left, BusinessInfo.demo.tradeName);
    // No RFC or phone yet: those lines are left off, not printed empty.
    expect(text, isNot(contains('RFC')));
    final full = receiptDocument(
      l10n,
      _receipt(),
      null,
      business: const BusinessInfo(
        tradeName: 'Panadería',
        legalName: 'Panadería S.A. de C.V.',
        rfc: 'PAN240101AB1',
        branchAddress: 'Calle 1',
        branchPhone: '55 1234 5678',
        footer: 'Gracias',
      ),
    ).map((l) => l.left).join('\n');
    expect(full, contains('RFC: PAN240101AB1'));
    expect(full, contains('Panadería S.A. de C.V.'));
    expect(full, contains('55 1234 5678'));
    expect(text, contains('Sucursal Centro'));
    expect(text, contains(BusinessInfo.demo.branchAddress));
    // M28 classic: Cant · Producto · P/U · Importe, no "x".
    expect(text, contains('CANT PRODUCTO'));
    expect(text, contains(r'2    Concha · Vainilla         $15.00     $30.00'));
    expect(text, contains(r'Día anterior, antes $22.00'));
    expect(text, contains('3 piezas'));
    expect(text, contains(r'Efectivo $50.00'));
    expect(text, contains(r'Cambio $9.00'));
    expect(text, contains('¡Gracias por su compra!'));
    expect(doc.where((l) => l.barcode == 'SUC1-02-000007'), hasLength(1));

    final bytes = EscPos.document(doc);
    expect(
      escpos.contains(bytes, [
        0x1D,
        0x6B,
        73,
        16,
        0x7B,
        0x42,
        ...'SUC1-02-000007'.codeUnits,
      ]),
      isTrue,
    );
  });

  Future<void> pump(WidgetTester t, {Future<bool>? firstPrint}) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          enrolledBranchNameProvider.overrideWith((_) async => 'Centro'),
        ],
        child: MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => ReceiptDialog(
                    receipt: _receipt(),
                    firstPrint: firstPrint,
                    onPrint: firstPrint == null ? null : () async => true,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }

  testWidgets('after a good print it goes back to a new sale in 5 s', (
    t,
  ) async {
    final print = Completer<bool>();
    await pump(t, firstPrint: print.future);
    expect(find.text('Imprimiendo ticket…'), findsOneWidget);
    expect(
      t.widget<Text>(find.byKey(const Key('receipt-change'))).data,
      r'$9.00',
    );
    print.complete(true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 1500));
    expect(find.text('Ticket impreso'), findsOneWidget);
    expect(find.textContaining('Nueva venta ('), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('receipt-dialog')), findsNothing);
  });

  testWidgets('"Quedarme" stops the countdown; no printer, no countdown', (
    t,
  ) async {
    await pump(t, firstPrint: Future.value(true));
    await t.pump(const Duration(milliseconds: 1500));
    await t.tap(find.byKey(const Key('receipt-hold')));
    await t.pump(const Duration(seconds: 8));
    expect(find.byKey(const Key('receipt-dialog')), findsOneWidget);
    await t.tap(find.byKey(const Key('receipt-new-sale')));
    await t.pump(const Duration(milliseconds: 300));

    await pump(t);
    expect(find.text('Sin impresora configurada'), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
    expect(find.byKey(const Key('receipt-dialog')), findsOneWidget);
    expect(find.text('Folio SUC1-02-000007'), findsOneWidget);
  });
}
