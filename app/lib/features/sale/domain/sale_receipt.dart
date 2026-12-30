import 'sale_totals.dart';
import 'ticket.dart';

/// Everything the receipt shows (M3 brief 4.1).
class SaleReceipt {
  const SaleReceipt({
    required this.saleId,
    required this.folio,
    required this.occurredAt,
    required this.cashierName,
    required this.ticket,
    required this.totals,
    required this.tenderedCents,
    required this.changeCents,
    this.prepaid = false,
    this.balanceAfterCents,
  });

  final String saleId;
  final String folio;
  final DateTime occurredAt;
  final String cashierName;
  final Ticket ticket;
  final SaleTotals totals;
  final int tenderedCents;
  final int changeCents;

  /// An order pickup paid from the customer's balance (M6).
  final bool prepaid;

  /// The balance after the pickup, as this till knows it.
  final int? balanceAfterCents;

  SaleReceipt withBalance(int cents) => SaleReceipt(
    saleId: saleId,
    folio: folio,
    occurredAt: occurredAt,
    cashierName: cashierName,
    ticket: ticket,
    totals: totals,
    tenderedCents: tenderedCents,
    changeCents: changeCents,
    prepaid: prepaid,
    balanceAfterCents: cents,
  );
}
