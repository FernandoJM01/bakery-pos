import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_database.dart';

/// One row of a breakdown: a product, a cashier or an hour.
class ReportRow {
  ReportRow(this.label);
  final String label;
  int quantity = 0;
  int cents = 0;
  int tickets = 0;
}

/// A closed corte (Z) in the period.
class ReportShift {
  const ReportShift({
    this.id = '',
    this.flagged = false,
    this.reviewedAt,
    this.reviewedByName,
    required this.zNumber,
    required this.openedAt,
    required this.closedAt,
    required this.openedBy,
    required this.closedBy,
    required this.expectedCents,
    required this.countedCents,
    required this.varianceCents,
  });
  final int? zNumber;
  final DateTime openedAt;
  final DateTime? closedAt;
  final String openedBy;
  final String? closedBy;
  final int? expectedCents;
  final int? countedCents;
  final int? varianceCents;

  final String id;

  /// The difference is past the tolerance.
  final bool flagged;
  final DateTime? reviewedAt;
  final String? reviewedByName;

  /// Flagged and nobody has reviewed it yet.
  bool get needsReview => flagged && reviewedAt == null;
}

/// What the tablet sold in a period, from its own data (Light, M27).
class LocalReport {
  LocalReport({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  /// Sold minus what was returned, voided sales left out.
  int netCents = 0;
  int grossCents = 0;
  int discountCents = 0;
  int refundedCents = 0;
  int tickets = 0;
  int voided = 0;
  int voidedCents = 0;
  int prepaidCents = 0;
  final byProduct = <String, ReportRow>{};
  final byCashier = <String, ReportRow>{};

  /// Net sold per hour of the day, 0 to 23.
  final byHour = List<int>.filled(24, 0);
  final shifts = <ReportShift>[];

  /// Merma by reason code: pieces and value at the normal price (30 Dec 2026).
  final wasteByReason = <String, ReportRow>{};

  /// Bread given to employees, per person; tickets counts the slips.
  final wasteByRecipient = <String, ReportRow>{};

  List<ReportRow> get wasteReasons =>
      wasteByReason.values.toList()
        ..sort((a, b) => b.quantity.compareTo(a.quantity));
  List<ReportRow> get wasteRecipients =>
      wasteByRecipient.values.toList()
        ..sort((a, b) => b.cents.compareTo(a.cents));

  int get averageCents => tickets == 0 ? 0 : (netCents / tickets).round();

  List<ReportRow> get products =>
      byProduct.values.toList()..sort((a, b) => b.cents.compareTo(a.cents));
  List<ReportRow> get cashiers =>
      byCashier.values.toList()..sort((a, b) => b.cents.compareTo(a.cents));
}

String _lineName(String product, String variant) =>
    variant.isEmpty || variant == 'Pieza' || variant == product
    ? product
    : '$product · $variant';

class LocalReportsRepository {
  LocalReportsRepository(this._db);
  final AppDatabase _db;

  /// [from] inclusive, [to] exclusive, local time.
  Future<LocalReport> report(DateTime from, DateTime to) async {
    final r = LocalReport(from: from, to: to);
    final sales =
        await (_db.select(_db.localSales)..where(
              (s) =>
                  s.occurredAt.isBiggerOrEqualValue(from.toUtc()) &
                  s.occurredAt.isSmallerThanValue(to.toUtc()),
            ))
            .get();
    final ids = [for (final s in sales) s.id];
    final lines = ids.isEmpty
        ? const <LocalSaleLine>[]
        : await (_db.select(
            _db.localSaleLines,
          )..where((l) => l.saleId.isIn(ids))).get();
    final voidedIds = <String>{};
    for (final s in sales) {
      if (s.status == 'VOIDED') {
        r.voided++;
        r.voidedCents += s.totalCents;
        voidedIds.add(s.id);
        continue;
      }
      final net = s.totalCents - s.refundedCents;
      r.tickets++;
      r.netCents += net;
      r.grossCents += s.grossCents;
      r.discountCents += s.discountCents;
      r.refundedCents += s.refundedCents;
      if (s.paymentMethod == 'PREPAID') r.prepaidCents += net;
      r.byHour[s.occurredAt.toLocal().hour] += net;
      r.byCashier.putIfAbsent(s.cashierName, () => ReportRow(s.cashierName))
        ..tickets += 1
        ..cents += net;
    }
    for (final l in lines) {
      if (voidedIds.contains(l.saleId)) continue;
      final name = _lineName(l.productName, l.variantName);
      r.byProduct.putIfAbsent(name, () => ReportRow(name))
        ..quantity += l.quantity - l.refundedQuantity
        ..cents += l.netCents - l.refundedCents;
    }
    final shifts =
        await (_db.select(_db.localShifts)
              ..where(
                (s) =>
                    s.closedAt.isBiggerOrEqualValue(from.toUtc()) &
                    s.closedAt.isSmallerThanValue(to.toUtc()),
              )
              ..orderBy([(s) => OrderingTerm.desc(s.closedAt)]))
            .get();
    r.shifts.addAll([
      for (final s in shifts)
        ReportShift(
          id: s.id,
          flagged: s.flagged,
          reviewedAt: s.reviewedAt,
          reviewedByName: s.reviewedByName,
          zNumber: s.zNumber,
          openedAt: s.openedAt,
          closedAt: s.closedAt,
          openedBy: s.openedByName,
          closedBy: s.closedByName,
          expectedCents: s.expectedCents,
          countedCents: s.countedCents,
          varianceCents: s.varianceCents,
        ),
    ]);
    await _waste(r, from, to);
    return r;
  }

  /// Merma from the tablet's own records (`stock.wasted`).
  Future<void> _waste(LocalReport r, DateTime from, DateTime to) async {
    final records =
        await (_db.select(_db.outboxEntries)..where(
              (e) =>
                  e.type.equals('stock.wasted') &
                  e.occurredAt.isBiggerOrEqualValue(from.toUtc()) &
                  e.occurredAt.isSmallerThanValue(to.toUtc()),
            ))
            .get();
    if (records.isEmpty) return;
    final prices = {
      for (final v in await _db.select(_db.catalogVariants).get())
        v.id: v.priceCents,
    };
    final slips = <String, Set<String>>{};
    for (final e in records) {
      final p = jsonDecode(e.payload) as Map<String, dynamic>;
      final qty = (p['quantity'] as num).toInt();
      final cents = qty * (prices[p['variantId']] ?? 0);
      final reason = p['reason'] as String? ?? 'UNSOLD';
      r.wasteByReason.putIfAbsent(reason, () => ReportRow(reason))
        ..quantity += qty
        ..cents += cents;
      if (reason != 'EMPLOYEE') continue;
      final name = (p['recipientName'] as String?)?.trim();
      final who = name == null || name.isEmpty ? '—' : name;
      final row = r.wasteByRecipient.putIfAbsent(who, () => ReportRow(who))
        ..quantity += qty
        ..cents += cents;
      final slip = p['slipId'] as String? ?? e.id;
      if ((slips[who] ??= {}).add(slip)) row.tickets += 1;
    }
  }
}

final localReportsRepositoryProvider = Provider<LocalReportsRepository>(
  (ref) => LocalReportsRepository(ref.watch(tillDatabaseProvider)),
);
