import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../sale/domain/sale_receipt.dart';
import '../../sale/domain/sale_totals.dart';
import '../../sale/domain/ticket.dart';
import 'business_info.dart';
import 'escpos.dart';
import 'z_document.dart';

export 'business_info.dart';
export 'z_document.dart';

/// The name on a ticket line: "Concha · Vainilla", or just the product
/// when its option is the plain piece ("Pieza"), which says nothing on a
/// ticket and pushed long names onto a second line.
String receiptLineName(AppLocalizations l10n, SaleItem item) {
  final v = item.variantName.trim();
  return v.isEmpty ||
          v == item.productName ||
          v.toLowerCase() == 'pieza' ||
          v.toLowerCase() == 'piezas'
      ? item.productName
      : l10n.saleLineTitle(item.productName, v);
}

/// The printed ticket in the design the owner chose (M28): classic by
/// default. Every design has the business, folio, date and cashier, the
/// lines with their unit price, totals and taxes, cash and change, the
/// folio as a barcode, the thanks and the footer; the logo and the QR code
/// print when they are set.
List<PrintLine> receiptDocument(
  AppLocalizations l10n,
  SaleReceipt r,
  String? branch, {
  BusinessInfo business = BusinessInfo.demo,
}) => switch (business.design) {
  ReceiptDesign.classic => _classic(l10n, r, branch, business, saver: false),
  ReceiptDesign.classicSaver => _classic(
    l10n,
    r,
    branch,
    business,
    saver: true,
  ),
  ReceiptDesign.modern => _modern(l10n, r, branch, business),
  ReceiptDesign.artisan => _artisan(l10n, r, branch, business),
};

int _pieces(SaleReceipt r) => r.ticket.lines.fold(0, (a, l) => a + l.quantity);

bool _cheaper(SaleItem i) => i.dayOld && i.fullPriceCents != i.unitPriceCents;

/// What the customer saved: day-old bread below its normal price and the
/// discounts.
int receiptSavingsCents(SaleReceipt r) {
  var cents = r.totals.orderDiscountCents;
  for (final (i, l) in r.ticket.lines.indexed) {
    if (_cheaper(l.item)) {
      cents += (l.item.fullPriceCents - l.item.unitPriceCents) * l.quantity;
    }
    cents += r.totals.lines[i].lineDiscountCents;
  }
  return cents;
}

/// Text cut into pieces of at most [width], at spaces where it can.
List<String> _wrapTo(String text, int width) =>
    EscPos.row(text, null, width).map((t) => t.trimRight()).toList();

/// Rows of fixed columns: [cells] with their [widths] (a negative width is
/// right-aligned). The column at [wrap] wraps; the others sit on the first
/// row.
List<PrintLine> _table(
  List<String> cells,
  List<int> widths, {
  int wrap = 1,
  bool bold = false,
}) {
  final parts = _wrapTo(cells[wrap], widths[wrap].abs());
  return [
    for (final (row, part) in parts.indexed)
      PrintLine(
        [
          for (final (i, w) in widths.indexed)
            () {
              final text = i == wrap ? part : (row == 0 ? cells[i] : '');
              return w < 0 ? text.padLeft(-w) : text.padRight(w);
            }(),
        ].join(' ').trimRight(),
        bold: bold,
      ),
  ];
}

List<PrintLine> _header(
  AppLocalizations l10n,
  String? branch,
  BusinessInfo b, {
  bool left = false,
}) => [
  if (b.logo != null) PrintLine.image(b.logo!, center: !left),
  PrintLine(b.tradeName, bold: true, center: !left, large: true),
  if (b.showLegalName) PrintLine(b.legalName, center: !left),
  if (b.showRfc) PrintLine(l10n.receiptRfc(b.rfc), center: !left),
  if (branch != null) PrintLine(branch, bold: true, center: !left),
  if (b.branchAddress.isNotEmpty) PrintLine(b.branchAddress, center: !left),
  if (b.showPhone) PrintLine(l10n.receiptPhone(b.branchPhone), center: !left),
];

List<PrintLine> _discounts(AppLocalizations l10n, SaleReceipt r, int i) {
  final l = r.ticket.lines[i];
  if (l.discount == null) return const [];
  return [
    PrintLine(
      '     ${l.discount!.kind == DiscountKind.percent ? l10n.receiptLineDiscountPercent(formatPercentBp(l.discount!.value)) : l10n.saleDiscountButton}',
      right: '-${formatCents(r.totals.lines[i].lineDiscountCents)}',
    ),
  ];
}

List<PrintLine> _ticketDiscount(AppLocalizations l10n, SaleReceipt r) => [
  if (r.ticket.orderDiscount != null)
    PrintLine(
      l10n.saleDiscountTicketLabel,
      right: '-${formatCents(r.totals.orderDiscountCents)}',
    ),
];

List<PrintLine> _taxes(AppLocalizations l10n, SaleReceipt r) => [
  PrintLine(l10n.receiptTaxIncluded, center: true),
  for (final x in r.totals.taxes)
    PrintLine(
      l10n.receiptTaxLine(
        x.kind,
        formatPercentBp(x.rateBp),
        formatCents(x.baseCents),
        formatCents(x.taxCents),
      ),
      center: true,
    ),
];

/// Cash and change, or what the order's balance paid; [leaders] fills the
/// gap with dots.
List<PrintLine> _payment(
  AppLocalizations l10n,
  SaleReceipt r, {
  bool leaders = false,
}) {
  PrintLine row(String left, String right, {bool bold = false}) => leaders
      ? PrintLine(
          '$left ${'.' * (receiptColumns - left.length - right.length - 2)} $right',
          bold: bold,
        )
      : PrintLine(left, right: right, bold: bold);
  if (r.prepaid) {
    return [
      PrintLine(l10n.receiptPaidFromBalance, bold: true),
      if (r.balanceAfterCents != null)
        row(l10n.receiptBalance, formatCents(r.balanceAfterCents!)),
    ];
  }
  return [
    row(l10n.receiptCash, formatCents(r.tenderedCents)),
    row(l10n.receiptChange, formatCents(r.changeCents), bold: true),
  ];
}

List<PrintLine> _qr(AppLocalizations l10n, BusinessInfo b) => [
  if (b.showQr) ...[
    PrintLine.qr(b.qrUrl),
    PrintLine(l10n.receiptQrHint, center: true),
  ],
];

/// A: centred, columns Cant · Producto · P/U · Importe, the total on a
/// black band, or between double lines in the ink saver.
List<PrintLine> _classic(
  AppLocalizations l10n,
  SaleReceipt r,
  String? branch,
  BusinessInfo b, {
  required bool saver,
}) {
  const widths = [4, 22, -9, -10];
  final total = formatCents(r.totals.totalCents);
  return [
    ..._header(l10n, branch, b),
    const PrintLine.rule(),
    PrintLine(l10n.receiptFolio(r.folio), bold: true, center: true),
    PrintLine(
      '${formatPrintDate(r.occurredAt)} · ${r.cashierName}',
      center: true,
    ),
    const PrintLine.rule(),
    ..._table(
      [
        l10n.receiptColQty,
        l10n.receiptColProduct,
        l10n.receiptColUnit,
        l10n.receiptColAmount,
      ],
      widths,
      bold: true,
    ),
    const PrintLine.rule(),
    for (final (i, l) in r.ticket.lines.indexed) ...[
      ..._table([
        '${l.quantity}',
        receiptLineName(l10n, l.item),
        formatCents(l.item.unitPriceCents),
        formatCents(r.totals.lines[i].grossCents),
      ], widths),
      if (_cheaper(l.item))
        PrintLine(
          '     ${l10n.receiptDayOldWas(formatCents(l.item.fullPriceCents))}',
        ),
      ..._discounts(l10n, r, i),
    ],
    const PrintLine.rule(),
    PrintLine(l10n.receiptPieces(_pieces(r))),
    ..._ticketDiscount(l10n, r),
    if (saver) ...[
      const PrintLine.rule('='),
      PrintLine(
        l10n.saleTotal.toUpperCase(),
        right: total,
        bold: true,
        tall: true,
      ),
      const PrintLine.rule('='),
    ] else
      PrintLine(
        l10n.saleTotal.toUpperCase(),
        right: total,
        bold: true,
        tall: true,
        inverse: true,
      ),
    ..._payment(l10n, r),
    ..._taxes(l10n, r),
    PrintLine.barcode(r.folio),
    ..._qr(l10n, b),
    const PrintLine.rule(),
    PrintLine(l10n.receiptThanks, bold: true, center: true),
    PrintLine(b.footer, center: true),
  ];
}

/// B: logo and name at the left, folio, date and cashier as a block, the
/// unit price under each line, dotted leaders and the QR code.
List<PrintLine> _modern(
  AppLocalizations l10n,
  SaleReceipt r,
  String? branch,
  BusinessInfo b,
) {
  const widths = [4, 32, -10];
  String label(String s) => s.padRight(9);
  return [
    ..._header(l10n, branch, b, left: true),
    const PrintLine.rule('='),
    PrintLine('${label(l10n.receiptFolioLabel)}${r.folio}', bold: true),
    PrintLine(
      '${label(l10n.receiptDateLabel)}${formatPrintDate(r.occurredAt)}',
    ),
    PrintLine('${label(l10n.receiptServedLabel)}${r.cashierName}'),
    const PrintLine.rule('='),
    ..._table(
      [l10n.receiptColQty, l10n.receiptColProduct, l10n.receiptColAmount],
      widths,
      bold: true,
    ),
    const PrintLine.rule(),
    for (final (i, l) in r.ticket.lines.indexed) ...[
      ..._table([
        '${l.quantity}',
        receiptLineName(l10n, l.item),
        formatCents(r.totals.lines[i].grossCents),
      ], widths),
      PrintLine(
        '     ${l10n.receiptEach(formatCents(l.item.unitPriceCents))}'
        '${_cheaper(l.item) ? ' · ${l10n.receiptDayOldWas(formatCents(l.item.fullPriceCents))}' : ''}',
      ),
      ..._discounts(l10n, r, i),
    ],
    const PrintLine.rule(),
    PrintLine(l10n.receiptPieces(_pieces(r)), right: l10n.receiptTaxIncluded),
    ..._ticketDiscount(l10n, r),
    const PrintLine.rule('='),
    PrintLine(
      l10n.saleTotal.toUpperCase(),
      right: formatCents(r.totals.totalCents),
      bold: true,
      tall: true,
    ),
    const PrintLine.rule('='),
    ..._payment(l10n, r, leaders: true),
    for (final x in r.totals.taxes)
      PrintLine(
        l10n.receiptTaxLine(
          x.kind,
          formatPercentBp(x.rateBp),
          formatCents(x.baseCents),
          formatCents(x.taxCents),
        ),
      ),
    ..._qr(l10n, b),
    PrintLine.barcode(r.folio),
    const PrintLine.rule(),
    PrintLine(l10n.receiptThanks, bold: true, center: true),
    PrintLine(b.footer, center: true),
  ];
}

/// C: ornaments, the lines as a list, and what the customer saved on a
/// black band.
List<PrintLine> _artisan(
  AppLocalizations l10n,
  SaleReceipt r,
  String? branch,
  BusinessInfo b,
) {
  const ornament = PrintLine('*  ~~~~~~~~~~  *  ~~~~~~~~~~  *', center: true);
  final saved = receiptSavingsCents(r);
  return [
    ornament,
    ..._header(l10n, branch, b),
    ornament,
    PrintLine(
      '${l10n.receiptFolio(r.folio)} · ${formatPrintDate(r.occurredAt)}',
      center: true,
    ),
    PrintLine(l10n.receiptCashier(r.cashierName), center: true),
    const PrintLine.rule(),
    for (final (i, l) in r.ticket.lines.indexed) ...[
      PrintLine(
        '${l.quantity}  ${receiptLineName(l10n, l.item)}',
        right: formatCents(r.totals.lines[i].grossCents),
      ),
      PrintLine(
        '   ${l10n.receiptEach(formatCents(l.item.unitPriceCents))}'
        '${_cheaper(l.item) ? ' · ${l10n.receiptDayOldWas(formatCents(l.item.fullPriceCents))}' : ''}',
      ),
      ..._discounts(l10n, r, i),
    ],
    const PrintLine.rule(),
    PrintLine(l10n.receiptPieces(_pieces(r))),
    ..._ticketDiscount(l10n, r),
    PrintLine(
      l10n.saleTotal.toUpperCase(),
      right: formatCents(r.totals.totalCents),
      bold: true,
      tall: true,
    ),
    ..._payment(l10n, r),
    if (saved > 0)
      PrintLine(
        l10n.receiptSaved(formatCents(saved)),
        bold: true,
        center: true,
        inverse: true,
      ),
    ..._taxes(l10n, r),
    ..._qr(l10n, b),
    PrintLine.barcode(r.folio),
    const PrintLine('*   *   *', center: true),
    PrintLine(l10n.receiptThanksArtisan, bold: true, center: true),
    PrintLine(b.footer, center: true),
  ];
}

/// The slip for a prepayment (M6 brief 2): who paid, how much, and the new
/// balance.
List<PrintLine> claimDocument(
  AppLocalizations l10n, {
  required String? branch,
  required String customerName,
  required int amountCents,
  required int balanceCents,
  required DateTime at,
  required String cashierName,
  required List<String> orderLines,
}) => [
  if (branch != null) PrintLine(branch, bold: true, center: true),
  PrintLine(l10n.claimTitle, bold: true, center: true),
  PrintLine(formatPrintDate(at), center: true),
  PrintLine(l10n.receiptCashier(cashierName), center: true),
  const PrintLine.rule(),
  PrintLine(customerName, bold: true),
  for (final l in orderLines) PrintLine(l),
  const PrintLine.rule(),
  PrintLine(l10n.claimPaid, right: formatCents(amountCents), bold: true),
  PrintLine(l10n.receiptBalance, right: formatCents(balanceCents)),
];

/// One product on a «Comprobante de merma».
class MermaSlipLine {
  const MermaSlipLine({
    required this.name,
    required this.quantity,
    required this.valueCents,
  });
  final String name;
  final int quantity;
  final int valueCents;
}

/// The «Comprobante de merma» (30 Dec 2026): bread given to an employee or
/// that came out wrong. Not a sale: it charges $0.00, has its own folio
/// and lines for who received it and who authorised it.
List<PrintLine> mermaSlipDocument(
  AppLocalizations l10n, {
  required String? branch,
  required BusinessInfo business,
  required String folio,
  required DateTime at,
  required String recordedBy,
  required String reason,
  String? recipient,
  String? note,
  String? approvedBy,
  required List<MermaSlipLine> lines,
  bool signatures = true,
}) {
  final pieces = lines.fold(0, (a, l) => a + l.quantity);
  final value = lines.fold(0, (a, l) => a + l.valueCents);
  return [
    PrintLine(business.tradeName, bold: true, center: true),
    if (branch != null) PrintLine(branch, center: true),
    const PrintLine.rule('='),
    PrintLine(l10n.mermaSlipTitle, bold: true, center: true),
    PrintLine(l10n.mermaSlipNotSale, bold: true, center: true),
    const PrintLine.rule('='),
    PrintLine(l10n.mermaSlipFolio(folio)),
    PrintLine(formatPrintDate(at)),
    PrintLine(l10n.mermaSlipBy(recordedBy)),
    const PrintLine.rule(),
    PrintLine(l10n.mermaSlipReason(reason.toUpperCase()), bold: true),
    if (recipient != null && recipient.isNotEmpty)
      PrintLine(l10n.mermaSlipTo(recipient)),
    if (note != null && note.isNotEmpty) PrintLine(l10n.mermaSlipNote(note)),
    if (approvedBy != null) PrintLine(l10n.mermaSlipApproved(approvedBy)),
    const PrintLine.rule(),
    PrintLine(l10n.mermaSlipHeader, right: l10n.mermaSlipValueCol, bold: true),
    for (final l in lines)
      PrintLine(
        '${l.quantity.toString().padLeft(3)}  ${l.name}',
        right: formatCents(l.valueCents),
      ),
    const PrintLine.rule(),
    PrintLine(l10n.mermaSlipPieces, right: '$pieces'),
    PrintLine(l10n.mermaSlipValue, right: formatCents(value)),
    PrintLine(l10n.mermaSlipCharged, right: formatCents(0), bold: true),
    if (signatures) ...[
      const PrintLine(''),
      const PrintLine(''),
      const PrintLine.rule('_'),
      PrintLine(l10n.mermaSlipSignature, center: true),
      const PrintLine(''),
      const PrintLine(''),
      const PrintLine.rule('_'),
      PrintLine(l10n.mermaSlipAuthorized, center: true),
    ],
  ];
}

/// The «Comprobante de salida» (Caja sin PIN, 30 Dec 2026): cash a cashier
/// took out without a manager's PIN, for whoever received it to sign. It
/// has its own folio (`S-<prefix>-000001`) and says it waits for the owner,
/// or that it was Urgente and why.
List<PrintLine> cashOutSlipDocument(
  AppLocalizations l10n, {
  required String? branch,
  required BusinessInfo business,
  required String folio,
  required DateTime at,
  required DateTime shiftOpenedAt,
  required String reason,
  String? what,
  String? receivedBy,
  required String givenBy,
  required int amountCents,
  required String amountInWords,
  bool urgent = false,
  String? urgentReason,
}) => [
  PrintLine(business.tradeName, bold: true, center: true),
  if (branch != null) PrintLine(branch, center: true),
  const PrintLine.rule(),
  PrintLine(l10n.cashSlipTitle, bold: true, center: true),
  PrintLine(l10n.cashSlipFolio(folio), center: true),
  PrintLine(l10n.cashSlipDate, right: formatPrintDate(at)),
  PrintLine(
    l10n.cashSlipShift,
    right: l10n.cashSlipShiftOpened(formatPrintDate(shiftOpenedAt)),
  ),
  const PrintLine.rule(),
  PrintLine(l10n.cashSlipReason, right: reason),
  if (what != null && what.isNotEmpty) PrintLine(l10n.cashSlipWhat(what)),
  if (receivedBy != null && receivedBy.isNotEmpty)
    PrintLine(l10n.cashSlipReceived(receivedBy)),
  PrintLine(l10n.cashSlipGiven(givenBy)),
  const PrintLine(''),
  PrintLine(
    l10n.cashSlipAmount,
    right: formatCents(amountCents),
    bold: true,
    tall: true,
  ),
  PrintLine(amountInWords, center: true),
  const PrintLine.rule(),
  if (urgent) ...[
    PrintLine(l10n.cashSlipUrgent, bold: true, center: true),
    if (urgentReason != null && urgentReason.isNotEmpty)
      PrintLine(l10n.cashSlipUrgentWhy(urgentReason)),
  ] else
    PrintLine(l10n.cashSlipToReview, center: true),
  const PrintLine(''),
  const PrintLine(''),
  const PrintLine.rule('_'),
  PrintLine(l10n.cashSlipSignReceived, center: true),
  const PrintLine(''),
  const PrintLine(''),
  const PrintLine.rule('_'),
  PrintLine(l10n.cashSlipSignGiven, center: true),
  const PrintLine.rule(),
  PrintLine(l10n.cashSlipKeep, center: true),
];
