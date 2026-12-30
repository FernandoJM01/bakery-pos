/// Where a movement made without a PIN stands for the owner (Caja sin PIN,
/// 30 Dec 2026), in the order the list shows them.
enum NoPinState {
  urgent('URGENT'),
  pending('PENDING'),
  notice('NOTICE'),
  reviewed('REVIEWED'),
  unauthorized('UNAUTHORIZED');

  const NoPinState(this.wire);
  final String wire;

  static NoPinState parse(String? v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => pending);

  /// Still waiting for the owner (the badge counts these).
  bool get open => this == urgent || this == pending;
}

/// One movement made without a PIN, as the owner reviews it: from the
/// server in the back office, from the tablet in Light.
class NoPinItem {
  const NoPinItem({
    required this.id,
    required this.kind,
    required this.amountCents,
    required this.reason,
    required this.staffName,
    required this.occurredAt,
    required this.state,
    this.note,
    this.payee,
    this.branchName,
    this.deviceName,
    this.shiftOpenedAt,
    this.urgent = false,
    this.urgentReason,
    this.slipFolio,
    this.outsideRules = false,
    this.reviewNote,
    this.reviewedAt,
    this.reviewedByName,
  });

  final String id;

  /// `IN` or `OUT`.
  final String kind;
  final int amountCents;
  final String reason;
  final String? note;
  final String? payee;
  final String staffName;
  final DateTime occurredAt;
  final NoPinState state;
  final String? branchName;
  final String? deviceName;
  final DateTime? shiftOpenedAt;
  final bool urgent;
  final String? urgentReason;
  final String? slipFolio;

  /// The server found it outside the owner's rules (over the limit, or a
  /// toggle that was off when it was done).
  final bool outsideRules;
  final String? reviewNote;
  final DateTime? reviewedAt;
  final String? reviewedByName;

  bool get out => kind == 'OUT';

  factory NoPinItem.fromJson(Map<String, dynamic> j) => NoPinItem(
    id: j['id'] as String,
    kind: j['kind'] as String? ?? 'OUT',
    amountCents: j['amountCents'] as int? ?? 0,
    reason: j['reason'] as String? ?? 'OTHER',
    note: j['note'] as String?,
    payee: j['payee'] as String?,
    staffName: j['staffName'] as String? ?? '—',
    occurredAt: DateTime.parse(j['occurredAt'] as String),
    state: NoPinState.parse(j['state'] as String?),
    branchName: j['branchName'] as String?,
    deviceName: j['deviceName'] as String?,
    shiftOpenedAt: j['shiftOpenedAt'] == null
        ? null
        : DateTime.parse(j['shiftOpenedAt'] as String),
    urgent: j['urgent'] == true,
    urgentReason: j['urgentReason'] as String?,
    slipFolio: j['slipFolio'] as String?,
    outsideRules: j['outsideRules'] == true,
    reviewNote: j['reviewNote'] as String?,
    reviewedAt: j['reviewedAt'] == null
        ? null
        : DateTime.parse(j['reviewedAt'] as String),
    reviewedByName: j['reviewedByName'] as String?,
  );
}

/// Light: the state of a movement the tablet stored, as the server works
/// it out (`server/src/shifts/cash.service.ts`, stateOf).
NoPinState noPinStateOf({
  required String kind,
  required bool urgent,
  required String? reviewOutcome,
}) {
  if (reviewOutcome != null) {
    return reviewOutcome == 'UNAUTHORIZED'
        ? NoPinState.unauthorized
        : NoPinState.reviewed;
  }
  if (kind == 'IN') return NoPinState.notice;
  return urgent ? NoPinState.urgent : NoPinState.pending;
}

/// Urgente, Por revisar, Aviso, then those already looked at; newest
/// first within each.
List<NoPinItem> sortNoPin(Iterable<NoPinItem> items) {
  int rank(NoPinState s) => switch (s) {
    NoPinState.urgent => 0,
    NoPinState.pending => 1,
    NoPinState.notice => 2,
    _ => 3,
  };
  return [...items]..sort((a, b) {
    final r = rank(a.state).compareTo(rank(b.state));
    return r != 0 ? r : b.occurredAt.compareTo(a.occurredAt);
  });
}
