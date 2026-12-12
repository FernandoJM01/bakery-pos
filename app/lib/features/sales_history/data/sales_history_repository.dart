import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/models/sale_status.dart';
import '../../../core/api/generated/rest_client.dart';
import '../../../core/storage/local_database.dart';

/// One sale in the till's history (M26), from this till's own database or
/// from the server.
class HistorySale {
  const HistorySale({
    required this.id,
    required this.folio,
    required this.occurredAt,
    required this.cashierName,
    required this.totalCents,
    required this.refundedCents,
    required this.status,
    required this.lineCount,
    required this.local,
    this.deviceId,
    this.prepaid = false,
    this.summary,
  });

  final String id;
  final String folio;
  final DateTime occurredAt;
  final String cashierName;
  final int totalCents;
  final int refundedCents;

  /// `COMPLETED`, `PARTIALLY_REFUNDED`, `REFUNDED` or `VOIDED`.
  final String status;
  final int lineCount;

  /// Read from this till's database (works offline).
  final bool local;
  final String? deviceId;
  final bool prepaid;

  /// "6 × Concha, 2 × Bolillo", when known without another call.
  final String? summary;

  bool get voided => status == 'VOIDED';
  bool get refunded => status == 'REFUNDED' || status == 'PARTIALLY_REFUNDED';
}

class HistoryLine {
  const HistoryLine(this.name, this.quantity, this.netCents, this.refunded);
  final String name;
  final int quantity;
  final int netCents;
  final int refunded;
}

class HistoryDetail {
  const HistoryDetail({
    required this.lines,
    required this.totalCents,
    required this.discountCents,
    this.tenderedCents,
    this.changeCents,
    required this.prepaid,
    required this.refundedCents,
  });

  final List<HistoryLine> lines;
  final int totalCents;
  final int discountCents;
  final int? tenderedCents;
  final int? changeCents;
  final bool prepaid;
  final int refundedCents;
}

String lineName(String product, String variant) =>
    variant.isEmpty || variant == 'Pieza' ? product : '$product · $variant';

class SalesHistoryRepository {
  SalesHistoryRepository(this._db, this._api);

  final AppDatabase _db;
  final RestClient _api;

  /// This till's sales, in a shift or in [from, to).
  Future<List<HistorySale>> local({
    String? shiftId,
    DateTime? from,
    DateTime? to,
  }) async {
    final q = _db.select(_db.localSales)
      ..orderBy([(s) => OrderingTerm.desc(s.occurredAt)]);
    if (shiftId != null) q.where((s) => s.shiftId.equals(shiftId));
    if (from != null) {
      q.where((s) => s.occurredAt.isBiggerOrEqualValue(from.toUtc()));
    }
    if (to != null) q.where((s) => s.occurredAt.isSmallerThanValue(to.toUtc()));
    final sales = await q.get();
    if (sales.isEmpty) return const [];
    final lines =
        await (_db.select(_db.localSaleLines)
              ..where((l) => l.saleId.isIn([for (final s in sales) s.id]))
              ..orderBy([(l) => OrderingTerm.asc(l.lineNo)]))
            .get();
    final bySale = <String, List<LocalSaleLine>>{};
    for (final l in lines) {
      bySale.putIfAbsent(l.saleId, () => []).add(l);
    }
    return [
      for (final s in sales)
        HistorySale(
          id: s.id,
          folio: s.folio,
          occurredAt: s.occurredAt,
          cashierName: s.cashierName,
          totalCents: s.totalCents,
          refundedCents: s.refundedCents,
          status: s.status,
          lineCount: bySale[s.id]?.length ?? 0,
          local: true,
          prepaid: s.paymentMethod == 'PREPAID',
          summary: [
            for (final l in bySale[s.id] ?? const <LocalSaleLine>[])
              '${l.quantity} × ${lineName(l.productName, l.variantName)}',
          ].join(', '),
        ),
    ];
  }

  /// The branch's sales from the server, newest first (at most [max]).
  Future<List<HistorySale>> server({
    required DateTime from,
    required DateTime to,
    String? branchId,
    int max = 600,
  }) async {
    final out = <HistorySale>[];
    String? cursor;
    do {
      final page = await _api.sales.listSales(
        limit: 200,
        from: from.toUtc(),
        to: to.toUtc(),
        branchId: branchId,
        cursor: cursor,
      );
      for (final s in page.items) {
        out.add(
          HistorySale(
            id: s.id,
            folio: s.folio,
            occurredAt: s.occurredAt,
            cashierName: s.cashierName,
            totalCents: s.totalCents,
            refundedCents: s.refundedCents,
            status: s.status.json ?? 'COMPLETED',
            lineCount: s.lineCount,
            local: false,
            deviceId: s.deviceId,
          ),
        );
      }
      cursor = page.nextCursor;
    } while (cursor != null && out.length < max);
    out.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return out;
  }

  Future<HistoryDetail> detail(HistorySale s) async {
    if (s.local) {
      final sale = await (_db.select(
        _db.localSales,
      )..where((x) => x.id.equals(s.id))).getSingle();
      final lines =
          await (_db.select(_db.localSaleLines)
                ..where((l) => l.saleId.equals(s.id))
                ..orderBy([(l) => OrderingTerm.asc(l.lineNo)]))
              .get();
      return HistoryDetail(
        lines: [
          for (final l in lines)
            HistoryLine(
              lineName(l.productName, l.variantName),
              l.quantity,
              l.netCents,
              l.refundedQuantity,
            ),
        ],
        totalCents: sale.totalCents,
        discountCents: sale.discountCents,
        tenderedCents: sale.paymentMethod == 'PREPAID'
            ? null
            : sale.tenderedCents,
        changeCents: sale.paymentMethod == 'PREPAID' ? null : sale.changeCents,
        prepaid: sale.paymentMethod == 'PREPAID',
        refundedCents: sale.refundedCents,
      );
    }
    final sale = await _api.sales.getSale(saleId: s.id);
    final cash = sale.payments.where((p) => p.method.json == 'CASH');
    final prepaid = sale.payments.any((p) => p.method.json == 'PREPAID');
    return HistoryDetail(
      lines: [
        for (final l in sale.lines)
          HistoryLine(
            lineName(l.productName, l.variantName),
            l.quantity,
            l.netCents,
            l.refundedQuantity,
          ),
      ],
      totalCents: sale.totalCents,
      discountCents: sale.discountCents,
      tenderedCents: cash.isEmpty ? null : cash.first.tenderedCents,
      changeCents: cash.isEmpty ? null : cash.first.changeCents,
      prepaid: prepaid,
      refundedCents: sale.refundedCents,
    );
  }
}

final salesHistoryRepositoryProvider = Provider<SalesHistoryRepository>(
  (ref) => SalesHistoryRepository(
    ref.watch(tillDatabaseProvider),
    ref.watch(restClientProvider),
  ),
);

/// For [SaleStatus] values the server may add later.
String saleStatusOf(SaleStatus s) => s.json ?? 'COMPLETED';
