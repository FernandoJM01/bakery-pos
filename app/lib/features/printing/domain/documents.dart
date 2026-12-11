import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../sale/data/sale_repository.dart';
import '../../sale/domain/sale_totals.dart';
import '../../sale/domain/ticket.dart';
import 'business_info.dart';
import 'escpos.dart';
import 'z_document.dart';

export 'business_info.dart';
export 'z_document.dart';

/// The name on a ticket line: "Concha · Vainilla", or just the product
/// when its only option is the plain piece.
String receiptLineName(AppLocalizations l10n, SaleItem item) =>
    item.variantName.isEmpty || item.variantName == item.productName
    ? item.productName
    : l10n.saleLineTitle(item.productName, item.variantName);

/// The printed ticket (M19 design): business header with the branch's
/// address, folio, lines with unit price, day-old marked with its normal
/// price, totals and taxes, cash and change, the folio as a barcode and
/// the thanks. The receipt screen shows the same.
List<PrintLine> receiptDocument(
  AppLocalizations l10n,
  SaleReceipt r,
  String? branch, {
  BusinessInfo business = BusinessInfo.demo,
}) {
  final t = r.totals;
  final pieces = r.ticket.lines.fold(0, (a, l) => a + l.quantity);
  return [
    PrintLine(business.tradeName, bold: true, center: true, large: true),
    if (business.showLegalName) PrintLine(business.legalName, center: true),
    if (business.showRfc)
      PrintLine(l10n.receiptRfc(business.rfc), center: true),
    if (branch != null) PrintLine(branch, bold: true, center: true),
    PrintLine(business.branchAddress, center: true),
    if (business.showPhone)
      PrintLine(l10n.receiptPhone(business.branchPhone), center: true),
    const PrintLine.rule(),
    PrintLine(l10n.receiptFolio(r.folio), bold: true, center: true),
    PrintLine(formatPrintDate(r.occurredAt), center: true),
    PrintLine(l10n.receiptCashier(r.cashierName), center: true),
    const PrintLine.rule(),
    for (final (i, l) in r.ticket.lines.indexed) ...[
      PrintLine(
        l10n.receiptLineQty(l.quantity, receiptLineName(l10n, l.item)),
        right: formatCents(t.lines[i].grossCents),
      ),
      PrintLine(
        l.item.dayOld && l.item.fullPriceCents != l.item.unitPriceCents
            ? l10n.receiptUnitDayOld(
                formatCents(l.item.unitPriceCents),
                formatCents(l.item.fullPriceCents),
              )
            : l10n.receiptUnitPrice(formatCents(l.item.unitPriceCents)),
      ),
      if (l.discount != null)
        PrintLine(
          l.discount!.kind == DiscountKind.percent
              ? l10n.receiptLineDiscountPercent(
                  formatPercentBp(l.discount!.value),
                )
              : l10n.saleDiscountButton,
          right: '-${formatCents(t.lines[i].lineDiscountCents)}',
        ),
    ],
    const PrintLine.rule(),
    PrintLine(l10n.receiptItems(pieces)),
    if (r.ticket.orderDiscount != null)
      PrintLine(
        l10n.saleDiscountTicketLabel,
        right: '-${formatCents(t.orderDiscountCents)}',
      ),
    PrintLine(
      l10n.saleTotal,
      right: formatCents(t.totalCents),
      bold: true,
      large: true,
    ),
    PrintLine(l10n.receiptTaxIncluded),
    for (final x in t.taxes)
      PrintLine(
        l10n.receiptTaxLine(
          x.kind,
          formatPercentBp(x.rateBp),
          formatCents(x.baseCents),
          formatCents(x.taxCents),
        ),
      ),
    const PrintLine.rule(),
    if (r.prepaid) ...[
      PrintLine(l10n.receiptPaidFromBalance, bold: true),
      if (r.balanceAfterCents != null)
        PrintLine(
          l10n.receiptBalance,
          right: formatCents(r.balanceAfterCents!),
        ),
    ] else ...[
      PrintLine(l10n.receiptCash, right: formatCents(r.tenderedCents)),
      PrintLine(
        l10n.receiptChange,
        right: formatCents(r.changeCents),
        bold: true,
      ),
    ],
    const PrintLine.rule(),
    PrintLine.barcode(r.folio),
    PrintLine(l10n.receiptThanks, bold: true, center: true),
    PrintLine(business.footer, center: true),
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
