import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_database.dart';
import '../domain/cash_totals.dart';
import 'shift_repository.dart';

/// Above this much in the drawer, Caja suggests taking some to the safe.
const safeDropThresholdCents = 300000;

/// One line of "Movimientos del turno": a cash movement, or the drawer
/// opened without a sale (kind `DRAWER`).
class ShiftEvent {
  const ShiftEvent({
    required this.at,
    required this.kind,
    required this.staffName,
    this.reason,
    this.note,
    this.payee,
    this.approverName,
    this.amountCents,
    this.noPin = false,
    this.urgent = false,
    this.slipFolio,
  });

  final DateTime at;

  /// `IN`, `OUT` or `DRAWER`.
  final String kind;
  final String? reason;
  final String? note;
  final String? payee;
  final String staffName;
  final String? approverName;
  final int? amountCents;

  /// Caja sin PIN: done without a PIN, Urgente, and its slip.
  final bool noPin;
  final bool urgent;
  final String? slipFolio;
}

/// The open shift as it stands: what the drawer should hold and how it got
/// there, the live corte X, and what happened.
class ShiftLive {
  const ShiftLive({
    required this.floatCents,
    required this.cashSalesCents,
    required this.prepaidSalesCents,
    required this.prepaymentsCents,
    required this.cashInCents,
    required this.cashOutCents,
    required this.cashRefundsCents,
    required this.refundCents,
    required this.voidCount,
    required this.tickets,
    required this.netCents,
    required this.lastSaleAt,
    required this.events,
  });

  final int floatCents;
  final int cashSalesCents;
  final int prepaidSalesCents;

  /// Anticipos taken in cash for pedidos.
  final int prepaymentsCents;
  final int cashInCents;
  final int cashOutCents;
  final int cashRefundsCents;
  final int refundCents;
  final int voidCount;
  final int tickets;
  final int netCents;
  final DateTime? lastSaleAt;
  final List<ShiftEvent> events;

  /// What the drawer should hold now, as the blind close works it out.
  int get expectedCents =>
      floatCents +
      cashSalesCents +
      prepaymentsCents +
      cashInCents -
      cashOutCents -
      cashRefundsCents;

  /// Sales and anticipos in cash, less cash refunds.
  int get cashTakenCents =>
      cashSalesCents + prepaymentsCents - cashRefundsCents;

  /// How much to take to the safe, in whole $100, leaving the float; null
  /// below [safeDropThresholdCents].
  int? get suggestedDropCents {
    if (expectedCents <= safeDropThresholdCents) return null;
    final drop = (expectedCents - floatCents) ~/ 10000 * 10000;
    return drop > 0 ? drop : null;
  }
}

extension ShiftLiveRepository on ShiftRepository {
  Future<ShiftLive> live(AppDatabase db, LocalShift shift) async {
    final sales = await (db.select(
      db.localSales,
    )..where((s) => s.shiftId.equals(shift.id))).get();
    final refunds = await (db.select(
      db.localRefunds,
    )..where((r) => r.shiftId.equals(shift.id))).get();
    final prepayments = await (db.select(
      db.localPrepayments,
    )..where((p) => p.shiftId.equals(shift.id))).get();
    final moves = await movements(shift.id);
    final z = await zReport(shift.id);
    final names = {for (final s in await db.getAllStaff()) s.id: s.displayName};
    final drawers =
        await (db.select(db.outboxEntries)..where(
              (e) =>
                  e.type.equals('audit.offline_event') &
                  e.occurredAt.isBiggerOrEqualValue(shift.openedAt),
            ))
            .get();
    int sum(Iterable<int> xs) => xs.fold(0, (a, b) => a + b);
    final events = <ShiftEvent>[
      for (final m in moves)
        ShiftEvent(
          at: m.occurredAt,
          kind: m.kind,
          reason: m.reason,
          note: m.note,
          payee: m.payee,
          staffName: names[m.staffId] ?? '—',
          approverName: m.approverStaffId == null
              ? null
              : names[m.approverStaffId],
          amountCents: m.amountCents,
          noPin: m.noPin,
          urgent: m.urgent,
          slipFolio: m.slipFolio,
        ),
      for (final e in drawers)
        if ((jsonDecode(e.payload) as Map)['action'] == 'cash.drawer_opened')
          ShiftEvent(
            at: e.occurredAt,
            kind: 'DRAWER',
            staffName: names[e.actorStaffId] ?? '—',
            approverName:
                names[(jsonDecode(e.payload) as Map)['approverStaffId']],
          ),
    ]..sort((a, b) => b.at.compareTo(a.at));
    DateTime? last;
    for (final s in sales) {
      if (last == null || s.occurredAt.isAfter(last)) last = s.occurredAt;
    }
    return ShiftLive(
      floatCents: shift.floatCents,
      cashSalesCents: sum([
        for (final s in sales)
          if (s.paymentMethod == 'CASH') s.totalCents,
      ]),
      prepaidSalesCents: sum([
        for (final s in sales)
          if (s.paymentMethod != 'CASH') s.totalCents,
      ]),
      prepaymentsCents: sum([for (final p in prepayments) p.amountCents]),
      cashInCents: sum([
        for (final m in moves)
          if (m.kind == CashKind.cashIn.json) m.amountCents,
      ]),
      cashOutCents: sum([
        for (final m in moves)
          if (m.kind == CashKind.cashOut.json) m.amountCents,
      ]),
      cashRefundsCents: sum([
        for (final r in refunds)
          if (r.cash) r.totalCents,
      ]),
      refundCents: z.refundCents,
      voidCount: z.voidCount,
      tickets: z.saleCount,
      netCents: z.netCents,
      lastSaleAt: last,
      events: events,
    );
  }
}

/// The open shift's live numbers; Caja invalidates it after a movement and
/// it is read again whenever Caja opens.
final shiftLiveProvider = FutureProvider.autoDispose<ShiftLive?>((ref) async {
  final shift = await ref.watch(currentShiftProvider.future);
  if (shift == null || shift.status != 'OPEN') return null;
  return ref
      .read(shiftRepositoryProvider)
      .live(ref.read(tillDatabaseProvider), shift);
});
