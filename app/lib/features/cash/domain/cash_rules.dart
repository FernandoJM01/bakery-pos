import 'cash_totals.dart';

/// Caja sin PIN (Fernando, 30 Dec 2026): what a cashier may do at the till
/// without a manager's PIN, and the merma limits, all in one place. The
/// owner sets them in Administración › Caja (Light: Administrar › Caja);
/// the till keeps them and counts the limit itself, so it works offline.
/// Same rules as `server/src/shifts/cash-rules.ts`.
class CashRules {
  const CashRules({
    this.cashInNoPin = true,
    this.cashOutNoPinLimitCents = 100000,
    this.safeDropNoPin = true,
    this.bankDropNoPin = true,
    this.allowUrgent = true,
    this.mermaPieceLimit = 20,
    this.mermaValueLimitCents = 20000,
  });

  static const defaults = CashRules();

  /// Meter dinero without a PIN (a reason is still required).
  final bool cashInNoPin;

  /// No-PIN salidas of one shift may add up to this; 0 turns them off.
  final int cashOutNoPinLimitCents;

  /// Retiro a caja fuerte without a PIN; never counts in the limit.
  final bool safeDropNoPin;

  /// Depósito al banco without a PIN; never counts in the limit.
  final bool bankDropNoPin;

  /// Over the limit with no manager there: save it as «Urgente».
  final bool allowUrgent;

  /// Merma over this many pieces needs a PIN.
  final int mermaPieceLimit;

  /// Merma worth more than this needs a PIN.
  final int mermaValueLimitCents;

  static int _int(Object? v, int fallback) => v is int ? v : fallback;
  static bool _bool(Object? v, bool fallback) => v is bool ? v : fallback;

  factory CashRules.fromJson(Map<String, dynamic> j) => CashRules(
    cashInNoPin: _bool(j['cashInNoPin'], defaults.cashInNoPin),
    cashOutNoPinLimitCents: _int(
      j['cashOutNoPinLimitCents'],
      defaults.cashOutNoPinLimitCents,
    ),
    safeDropNoPin: _bool(j['safeDropNoPin'], defaults.safeDropNoPin),
    bankDropNoPin: _bool(j['bankDropNoPin'], defaults.bankDropNoPin),
    allowUrgent: _bool(j['allowUrgent'], defaults.allowUrgent),
    mermaPieceLimit: _int(j['mermaPieceLimit'], defaults.mermaPieceLimit),
    mermaValueLimitCents: _int(
      j['mermaValueLimitCents'],
      defaults.mermaValueLimitCents,
    ),
  );

  Map<String, dynamic> toJson() => {
    'cashInNoPin': cashInNoPin,
    'cashOutNoPinLimitCents': cashOutNoPinLimitCents,
    'safeDropNoPin': safeDropNoPin,
    'bankDropNoPin': bankDropNoPin,
    'allowUrgent': allowUrgent,
    'mermaPieceLimit': mermaPieceLimit,
    'mermaValueLimitCents': mermaValueLimitCents,
  };

  CashRules copyWith({
    bool? cashInNoPin,
    int? cashOutNoPinLimitCents,
    bool? safeDropNoPin,
    bool? bankDropNoPin,
    bool? allowUrgent,
    int? mermaPieceLimit,
    int? mermaValueLimitCents,
  }) => CashRules(
    cashInNoPin: cashInNoPin ?? this.cashInNoPin,
    cashOutNoPinLimitCents:
        cashOutNoPinLimitCents ?? this.cashOutNoPinLimitCents,
    safeDropNoPin: safeDropNoPin ?? this.safeDropNoPin,
    bankDropNoPin: bankDropNoPin ?? this.bankDropNoPin,
    allowUrgent: allowUrgent ?? this.allowUrgent,
    mermaPieceLimit: mermaPieceLimit ?? this.mermaPieceLimit,
    mermaValueLimitCents: mermaValueLimitCents ?? this.mermaValueLimitCents,
  );

  /// A drop the owner lets the cashier make without a PIN.
  bool dropAllowed(CashReason r) =>
      (r == CashReason.safeDrop && safeDropNoPin) ||
      (r == CashReason.bankDrop && bankDropNoPin);

  @override
  bool operator ==(Object other) =>
      other is CashRules && other.toJson().toString() == toJson().toString();

  @override
  int get hashCode => toJson().toString().hashCode;
}

/// Retiro a caja fuerte and Depósito al banco: the money stays the
/// business's, so they never count in the no-PIN limit.
bool isDrop(CashReason r) =>
    r == CashReason.safeDrop || r == CashReason.bankDrop;

/// One no-PIN movement already in the shift.
typedef NoPinMove = ({
  String kind,
  String reason,
  int amountCents,
  bool urgent,
});

/// What the shift's no-PIN salidas add up to against the limit: not the
/// drops and not the Urgentes.
int usedOfLimit(Iterable<NoPinMove> earlier) => earlier
    .where(
      (m) =>
          m.kind == CashKind.cashOut.json &&
          !m.urgent &&
          m.reason != CashReason.safeDrop.json &&
          m.reason != CashReason.bankDrop.json,
    )
    .fold(0, (a, m) => a + m.amountCents);

/// How the till lets a cashier without `cash.movement` record a movement.
enum NoPinCheck {
  /// Without a PIN, inside the rules.
  free,

  /// Needs a manager's PIN, or Urgente if the owner allows it.
  overLimit,

  /// Needs a manager's PIN; no Urgente.
  needsPin,
}

/// What [rules] say about [kind]/[reason] for [amountCents] when the shift
/// has already used [usedCents] of the no-PIN limit.
NoPinCheck checkNoPin(
  CashRules rules, {
  required CashKind kind,
  required CashReason reason,
  required int amountCents,
  required int usedCents,
}) {
  if (kind == CashKind.cashIn) {
    return rules.cashInNoPin ? NoPinCheck.free : NoPinCheck.needsPin;
  }
  if (isDrop(reason)) {
    if (rules.dropAllowed(reason)) return NoPinCheck.free;
    return rules.allowUrgent ? NoPinCheck.overLimit : NoPinCheck.needsPin;
  }
  if (usedCents + amountCents <= rules.cashOutNoPinLimitCents) {
    return NoPinCheck.free;
  }
  return rules.allowUrgent ? NoPinCheck.overLimit : NoPinCheck.needsPin;
}

const _units = [
  '',
  'un',
  'dos',
  'tres',
  'cuatro',
  'cinco',
  'seis',
  'siete',
  'ocho',
  'nueve',
  'diez',
  'once',
  'doce',
  'trece',
  'catorce',
  'quince',
  'dieciséis',
  'diecisiete',
  'dieciocho',
  'diecinueve',
  'veinte',
  'veintiún',
  'veintidós',
  'veintitrés',
  'veinticuatro',
  'veinticinco',
  'veintiséis',
  'veintisiete',
  'veintiocho',
  'veintinueve',
];
const _tens = [
  '',
  '',
  '',
  'treinta',
  'cuarenta',
  'cincuenta',
  'sesenta',
  'setenta',
  'ochenta',
  'noventa',
];
const _hundreds = [
  '',
  'ciento',
  'doscientos',
  'trescientos',
  'cuatrocientos',
  'quinientos',
  'seiscientos',
  'setecientos',
  'ochocientos',
  'novecientos',
];

String _below1000(int n) {
  if (n == 100) return 'cien';
  final parts = <String>[];
  if (n >= 100) parts.add(_hundreds[n ~/ 100]);
  final rest = n % 100;
  if (rest > 0 && rest < 30) {
    parts.add(_units[rest]);
  } else if (rest >= 30) {
    final u = rest % 10;
    parts.add(
      u == 0 ? _tens[rest ~/ 10] : '${_tens[rest ~/ 10]} y ${_units[u]}',
    );
  }
  return parts.join(' ');
}

String _words(int n) {
  if (n == 0) return 'cero';
  final parts = <String>[];
  final millions = n ~/ 1000000;
  final thousands = n % 1000000 ~/ 1000;
  final rest = n % 1000;
  if (millions > 0) {
    parts.add(millions == 1 ? 'un millón' : '${_below1000(millions)} millones');
  }
  if (thousands > 0) {
    parts.add(thousands == 1 ? 'mil' : '${_below1000(thousands)} mil');
  }
  if (rest > 0) parts.add(_below1000(rest));
  return parts.join(' ');
}

/// "(ciento cincuenta pesos 00/100 M.N.)": the amount in words, as a
/// Mexican cash slip writes it.
String pesosInWords(int cents) {
  final pesos = cents ~/ 100;
  final c = (cents % 100).toString().padLeft(2, '0');
  final w = _words(pesos);
  final unit = pesos == 1 ? 'peso' : 'pesos';
  // "un millón de pesos", "dos millones de pesos".
  final de = pesos >= 1000000 && pesos % 1000000 == 0 ? ' de' : '';
  return '($w$de $unit $c/100 M.N.)';
}
