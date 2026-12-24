/// Bills and coins a count asks for, largest first (M4 brief 2).
const denominationsCents = [
  100000,
  50000,
  20000,
  10000,
  5000,
  2000,
  1000,
  500,
  200,
  100,
  50,
];

/// What the cash-out and cash-in reasons are called in the contract.
enum CashReason {
  changeFund('CHANGE_FUND'),
  supplierPayment('SUPPLIER_PAYMENT'),
  bankDrop('BANK_DROP'),
  other('OTHER'),
  // M27: what a salida went on.
  purchase('PURCHASE'),
  personPayment('PERSON_PAYMENT'),
  safeDrop('SAFE_DROP'),
  changeReturn('CHANGE_RETURN');

  const CashReason(this.json);
  final String json;

  /// The choices for putting cash in, and for taking it out, in the order
  /// the till shows them.
  static const forIn = [changeFund, changeReturn, other];
  static const forOut = [
    purchase,
    personPayment,
    supplierPayment,
    safeDrop,
    bankDrop,
    other,
  ];

  /// The note says what was bought or what happened.
  bool get needsNote => this == other || this == purchase;

  /// The movement says who was paid.
  bool get needsPayee => this == personPayment;
}

enum CashKind {
  cashIn('IN'),
  cashOut('OUT');

  const CashKind(this.json);
  final String json;
}

class CloseResult {
  const CloseResult({
    required this.expectedCents,
    required this.varianceCents,
    required this.flagged,
  });

  final int expectedCents;
  final int varianceCents;
  final bool flagged;
}

int _sum(Iterable<int> xs) => xs.fold(0, (a, b) => a + b);

/// Expected cash and the difference at close, M4 brief section 4.3, with
/// prepayments from M6; sales and refunds paid from a balance stay out. Same
/// function as `server/src/shifts/cash-totals.ts`; both reproduce
/// `contracts/fixtures/shift-cash-cases.json` (E3).
CloseResult closeResult({
  required int floatCents,
  required List<int> saleAmountsCents,
  required List<int> cashInCents,
  required List<int> cashOutCents,
  required List<int> refundsCents,
  List<int> prepaymentsCents = const [],
  required int countedCents,
  required int flagCents,
}) {
  final expected =
      floatCents +
      _sum(saleAmountsCents) +
      _sum(prepaymentsCents) +
      _sum(cashInCents) -
      _sum(cashOutCents) -
      _sum(refundsCents);
  final variance = countedCents - expected;
  return CloseResult(
    expectedCents: expected,
    varianceCents: variance,
    flagged: variance.abs() > flagCents,
  );
}

/// What a count adds up to; keys are denominations in centavos.
int countTotal(Map<int, int> count) =>
    _sum(count.entries.map((e) => e.key * e.value));
