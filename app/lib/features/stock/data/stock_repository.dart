import 'package:flutter/foundation.dart';

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/stock/stock_api_client.dart';
import '../../../core/storage/local_database.dart';
import '../domain/stock_math.dart';

/// The last «Comprobante de merma» number this till used (sync state).
const wasteSlipNumberKey = 'waste.slipNumber';

/// "M-T1-000012": merma slips have their own series, apart from sales.
String formatWasteFolio(String? prefix, int number) {
  final n = number.toString().padLeft(6, '0');
  return prefix == null || prefix.isEmpty ? 'M-$n' : 'M-$prefix-$n';
}

/// One product on a merma slip.
class WasteSlipLine {
  const WasteSlipLine({required this.variantId, required this.quantity});
  final String variantId;
  final int quantity;
}

/// A recorded merma slip.
class WasteSlip {
  const WasteSlip({required this.id, required this.folio, required this.at});
  final String id;
  final String folio;
  final DateTime at;
}

/// A lot as the till sees it, with what is waiting in its outbox applied.
class ViewLot {
  ViewLot({
    required this.id,
    required this.variantId,
    required this.producedOn,
    required this.left,
  });

  final String id;
  final String variantId;
  final String producedOn;
  int left;
}

/// One variant's stock today on this till.
class VariantStock {
  const VariantStock({
    required this.fresh,
    required this.dayOld,
    required this.wasteDue,
    required this.short,
    required this.lots,
    this.dayOldLotIds = const {},
  });

  final int fresh;
  final int dayOld;
  final int wasteDue;

  /// Units sold with no lot to take from.
  final int short;
  final List<ViewLot> lots;

  /// The lots counted as Día anterior by the product's rule (M26).
  final Set<String> dayOldLotIds;

  int get onHand => fresh + dayOld - short;
}

class WasteDue {
  const WasteDue({
    required this.lot,
    required this.productName,
    required this.variantName,
  });

  final ViewLot lot;
  final String productName;
  final String variantName;
}

/// One "Registrar producción" in the day's log (M20).
class BakeEntry {
  BakeEntry({
    required this.id,
    required this.variantId,
    required this.productName,
    required this.variantName,
    required this.staffId,
    required this.staffName,
    required this.pieces,
    required this.occurredAt,
    this.unitName,
    this.unitPieces,
    this.unitQty,
    this.note,
    this.undoneAt,
    this.undoneByName,
    this.undoReason,
    this.pending = false,
  });

  final String id;
  final String variantId;
  final String productName;
  final String variantName;
  final String staffId;
  final String staffName;
  final int pieces;
  final String? unitName;
  final int? unitPieces;
  final double? unitQty;
  final String? note;
  final DateTime occurredAt;
  DateTime? undoneAt;
  String? undoneByName;
  String? undoReason;

  /// Not on the server yet.
  final bool pending;

  /// "Concha · Vainilla", or just the product for its only piece.
  String get name =>
      variantName.isEmpty ||
          variantName == productName ||
          variantName == 'Pieza'
      ? productName
      : '$productName · $variantName';

  /// The baker who made it can undo it this long after (M20).
  static const undoWindow = Duration(minutes: 5);

  bool undoableBy(String staffId, DateTime now) =>
      undoneAt == null &&
      staffId == this.staffId &&
      now.difference(occurredAt) <= undoWindow;
}

/// Baked and sold of one variant on the day.
class BakeTotal {
  BakeTotal({
    required this.variantId,
    required this.name,
    required this.produced,
    required this.sold,
  });

  final String variantId;
  final String name;
  int produced;
  final int sold;
}

class BakeLog {
  const BakeLog({
    required this.day,
    required this.entries,
    required this.totals,
    required this.online,
  });

  final String day;
  final List<BakeEntry> entries;
  final List<BakeTotal> totals;

  /// False when only this till's unsent entries could be shown.
  final bool online;
}

/// Stock on the till: the server's lots plus what this till has not synced.
/// The server assigns lots for real (M5 brief 2); this is the till's best
/// view for its buttons and warnings, and it works offline.
class StockRepository {
  StockRepository(this._db, this._api, [this._uuid = const Uuid()]);

  final AppDatabase _db;
  final StockApiClient? _api;
  final Uuid _uuid;

  /// Replaces the lots with the server's.
  Future<void> pull() async {
    final api = _api;
    if (api == null) return;
    final sw = Stopwatch()..start();
    final stock = await api.listBranchLots();
    if (kDebugMode) {
      debugPrint(
        'sync: stock received (${stock.lots.length} lots) '
        '+${sw.elapsedMilliseconds}ms',
      );
    }
    await _db.transaction(() async {
      await _db.delete(_db.localLots).go();
      await _db.batch((b) {
        b.insertAll(_db.localLots, [
          for (final l in stock.lots)
            LocalLotsCompanion.insert(
              id: l.id,
              variantId: l.variantId,
              producedOn: l.producedOn,
              quantityLeft: l.quantityLeft,
            ),
        ]);
      });
    });
    if (kDebugMode) {
      debugPrint('sync: stock saved +${sw.elapsedMilliseconds}ms');
    }
  }

  Future<void> _record(
    String id,
    String type,
    DateTime at,
    String staffId,
    Map<String, Object?> payload,
  ) => _db
      .into(_db.outboxEntries)
      .insert(
        OutboxEntriesCompanion.insert(
          id: id,
          type: type,
          occurredAt: at.toUtc(),
          actorStaffId: Value(staffId),
          payload: jsonEncode(payload),
        ),
      );

  /// A baker's entry: one lot dated today (M5.1), with the unit counted
  /// in and a note (M20). Returns the entry (and lot) id.
  Future<String> produce({
    required String variantId,
    required int quantity,
    required String staffId,
    required DateTime now,
    String? unitName,
    int? unitPieces,
    double? unitQty,
    String? note,
  }) async {
    final id = _uuid.v7();
    final n = note?.trim() ?? '';
    await _record(id, 'stock.produced', now, staffId, {
      'variantId': variantId,
      'quantity': quantity,
      'producedOn': localDayOf(now),
      'staffId': staffId,
      if (unitName != null) ...{
        'unitName': unitName,
        'unitPieces': unitPieces,
        'unitQty': unitQty,
      },
      if (n.isNotEmpty) 'note': n,
    });
    return id;
  }

  /// Takes an entry back (M20): its own within 5 minutes, or a manager's
  /// correction with [reason]. The server checks both again.
  Future<void> undoProduction({
    required BakeEntry entry,
    required String staffId,
    String? reason,
    required DateTime now,
  }) => _record(_uuid.v7(), 'stock.production_undone', now, staffId, {
    'entryId': entry.id,
    'variantId': entry.variantId,
    'pieces': entry.pieces,
    'staffId': staffId,
    if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
  });

  /// One day of production in this branch: the server's log when it can
  /// be reached, with what this till has not sent yet on top (M20).
  Future<BakeLog> productionLog(String day, DateTime now) async {
    final entries = <String, BakeEntry>{};
    final totals = <String, BakeTotal>{};
    var online = false;
    final api = _api;
    if (api != null) {
      try {
        final log = await api.getProductionLog(date: day);
        online = true;
        for (final e in log.entries) {
          entries[e.id] = BakeEntry(
            id: e.id,
            variantId: e.variantId,
            productName: e.productName,
            variantName: e.variantName,
            staffId: e.staffId,
            staffName: e.staffName,
            pieces: e.pieces,
            unitName: e.unitName,
            unitPieces: e.unitPieces,
            unitQty: e.unitQty?.toDouble(),
            note: e.note,
            occurredAt: e.occurredAt,
            undoneAt: e.undoneAt,
            undoneByName: e.undoneByName,
            undoReason: e.undoReason,
          );
        }
        for (final t in log.totals) {
          totals[t.variantId] = BakeTotal(
            variantId: t.variantId,
            name: t.variantName == t.productName || t.variantName == 'Pieza'
                ? t.productName
                : '${t.productName} · ${t.variantName}',
            produced: t.produced,
            sold: t.sold,
          );
        }
      } on Object {
        online = false;
      }
    }
    final staff = {
      for (final s in await _db.select(_db.staffEntries).get())
        s.id: s.displayName,
    };
    final names = <String, (String, String)>{};
    final q = _db.select(_db.catalogVariants).join([
      innerJoin(
        _db.catalogProducts,
        _db.catalogProducts.id.equalsExp(_db.catalogVariants.productId),
      ),
    ]);
    for (final r in await q.get()) {
      names[r.readTable(_db.catalogVariants).id] = (
        r.readTable(_db.catalogProducts).name,
        r.readTable(_db.catalogVariants).name,
      );
    }
    for (final r in await _db.pendingOutbox(limit: 100000)) {
      final p = jsonDecode(r.payload) as Map<String, dynamic>;
      switch (r.type) {
        case 'stock.produced':
          if (localDayOf(r.occurredAt) != day) continue;
          final v = p['variantId'] as String;
          final (product, variant) = names[v] ?? ('', '');
          final pieces = p['quantity'] as int;
          entries[r.id] = BakeEntry(
            id: r.id,
            variantId: v,
            productName: product,
            variantName: variant,
            staffId: p['staffId'] as String,
            staffName: staff[p['staffId']] ?? '',
            pieces: pieces,
            unitName: p['unitName'] as String?,
            unitPieces: p['unitPieces'] as int?,
            unitQty: (p['unitQty'] as num?)?.toDouble(),
            note: p['note'] as String?,
            occurredAt: r.occurredAt,
            pending: true,
          );
          final t = totals[v] ??= BakeTotal(
            variantId: v,
            name: variant == product || variant == 'Pieza'
                ? product
                : '$product · $variant',
            produced: 0,
            sold: 0,
          );
          t.produced += pieces;
        case 'stock.production_undone':
          final e = entries[p['entryId']];
          if (e == null || e.undoneAt != null) continue;
          e.undoneAt = r.occurredAt;
          e.undoneByName = staff[p['staffId']] ?? '';
          e.undoReason = p['reason'] as String?;
          totals[e.variantId]?.produced -= e.pieces;
      }
    }
    final list = entries.values.toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return BakeLog(
      day: day,
      entries: list,
      totals: totals.values.toList()
        ..sort((a, b) => b.produced.compareTo(a.produced)),
      online: online,
    );
  }

  Future<void> waste({
    required String variantId,
    required int quantity,
    required String reason,
    String? lotId,
    required String staffId,
    required DateTime now,
  }) => _record(_uuid.v7(), 'stock.wasted', now, staffId, {
    'variantId': variantId,
    'quantity': quantity,
    'reason': reason,
    'lotId': lotId,
    'staffId': staffId,
  });

  /// Pan frío: day-old pieces into [bags] bags of [packVariantId]. The
  /// pieces in [lines] must fill the bags exactly; [leftovers] go to merma
  /// as Sin vender. One transaction, so a bag never exists without its
  /// pieces gone. Returns the bags' lot id.
  Future<String> pack({
    required String packVariantId,
    required int bags,
    required Map<String, int> lines,
    Map<String, int> leftovers = const {},
    required String staffId,
    required DateTime now,
  }) => _db.transaction(() async {
    final id = _uuid.v7();
    await _record(id, 'stock.packed', now, staffId, {
      'staffId': staffId,
      'packVariantId': packVariantId,
      'bags': bags,
      'producedOn': localDayOf(now),
      'lines': [
        for (final e in lines.entries)
          if (e.value > 0) {'variantId': e.key, 'quantity': e.value},
      ],
    });
    for (final e in leftovers.entries) {
      if (e.value < 1) continue;
      await waste(
        variantId: e.key,
        quantity: e.value,
        reason: 'UNSOLD',
        staffId: staffId,
        now: now,
      );
    }
    return id;
  });

  /// A «Comprobante de merma» from the till (30 Dec 2026): every line of
  /// the ticket as one `stock.wasted` record sharing [slipId] and a folio
  /// of its own series (`M-<prefix>-000001`), all written in one go. Works
  /// offline: the outbox uploads it when the connection comes back.
  Future<WasteSlip> wasteSlip({
    required List<WasteSlipLine> lines,
    required String reason,
    required String staffId,
    required DateTime now,
    String? recipientStaffId,
    String? recipientName,
    String? note,
    String? approvedBy,
    String? folioPrefix,
  }) => _db.transaction(() async {
    final row = await (_db.select(
      _db.syncStateEntries,
    )..where((t) => t.key.equals(wasteSlipNumberKey))).getSingleOrNull();
    final number = (row?.intValue ?? 0) + 1;
    final folio = formatWasteFolio(folioPrefix, number);
    final slipId = _uuid.v7();
    final cleanNote = note?.trim();
    final cleanName = recipientName?.trim();
    for (final l in lines) {
      await _record(_uuid.v7(), 'stock.wasted', now, staffId, {
        'variantId': l.variantId,
        'quantity': l.quantity,
        'reason': reason,
        'lotId': null,
        'staffId': staffId,
        'slipId': slipId,
        'folio': folio,
        'recipientStaffId': ?recipientStaffId,
        if (cleanName != null && cleanName.isNotEmpty)
          'recipientName': cleanName,
        if (cleanNote != null && cleanNote.isNotEmpty) 'note': cleanNote,
        'approvedBy': ?approvedBy,
      });
    }
    await _db
        .into(_db.syncStateEntries)
        .insertOnConflictUpdate(
          SyncStateEntriesCompanion.insert(
            key: wasteSlipNumberKey,
            intValue: number,
          ),
        );
    return WasteSlip(id: slipId, folio: folio, at: now);
  });

  /// Units on hand per variant; the server works out each difference.
  Future<void> count({
    required Map<String, int> counted,
    required String staffId,
    required DateTime now,
  }) => _record(_uuid.v7(), 'stock.counted', now, staffId, {
    'staffId': staffId,
    'lines': [
      for (final e in counted.entries) {'variantId': e.key, 'counted': e.value},
    ],
  });

  /// Stock by variant today.
  Future<Map<String, VariantStock>> view(DateTime now) async {
    final today = localDayOf(now);
    final rules = <String, CatalogProduct>{};
    final query = _db.select(_db.catalogVariants).join([
      innerJoin(
        _db.catalogProducts,
        _db.catalogProducts.id.equalsExp(_db.catalogVariants.productId),
      ),
    ]);
    for (final r in await query.get()) {
      rules[r.readTable(_db.catalogVariants).id] = r.readTable(
        _db.catalogProducts,
      );
    }

    final lots = <String, List<ViewLot>>{};
    final short = <String, int>{};
    void take(String variantId, int quantity, {String? aged, String? lotId}) {
      final mine = lots[variantId] ?? const <ViewLot>[];
      final pool = lotId == null
          ? mine
          : mine.where((l) => l.id == lotId).toList();
      final r = assignLots(
        [
          for (final l in pool)
            FifoLot(id: l.id, producedOn: l.producedOn, left: l.left),
        ],
        quantity,
        aged,
      );
      for (final (id, units) in r.takes) {
        mine.firstWhere((l) => l.id == id).left -= units;
      }
      if (r.unassigned > 0) {
        short[variantId] = (short[variantId] ?? 0) + r.unassigned;
      }
    }

    for (final l in await _db.select(_db.localLots).get()) {
      (lots[l.variantId] ??= []).add(
        ViewLot(
          id: l.id,
          variantId: l.variantId,
          producedOn: l.producedOn,
          left: l.quantityLeft,
        ),
      );
    }

    for (final r in await _db.pendingOutbox(limit: 100000)) {
      final p = jsonDecode(r.payload) as Map<String, dynamic>;
      switch (r.type) {
        case 'stock.produced':
          final variantId = p['variantId'] as String;
          (lots[variantId] ??= []).add(
            ViewLot(
              id: r.id,
              variantId: variantId,
              producedOn: p['producedOn'] as String,
              left: p['quantity'] as int,
            ),
          );
        case 'stock.production_undone':
          // Its own lot first, then the oldest, as the server does.
          final v = p['variantId'] as String;
          final pieces = p['pieces'] as int;
          final own = (lots[v] ?? const <ViewLot>[])
              .where((l) => l.id == p['entryId'])
              .fold(0, (a, l) => a + l.left);
          final first = own < pieces ? own : pieces;
          if (first > 0) take(v, first, lotId: p['entryId'] as String);
          if (pieces > first) take(v, pieces - first);
        case 'stock.wasted':
          take(
            p['variantId'] as String,
            p['quantity'] as int,
            lotId: p['lotId'] as String?,
          );
        case 'stock.packed':
          // The pieces leave oldest first and the bags come in as a lot.
          for (final l in (p['lines'] as List).cast<Map<String, dynamic>>()) {
            take(l['variantId'] as String, l['quantity'] as int);
          }
          final bag = p['packVariantId'] as String;
          (lots[bag] ??= []).add(
            ViewLot(
              id: r.id,
              variantId: bag,
              producedOn: p['producedOn'] as String,
              left: p['bags'] as int,
            ),
          );
        case 'sale.completed':
          for (final l in (p['lines'] as List).cast<Map<String, dynamic>>()) {
            final variantId = l['variantId'] as String;
            final after = rules[variantId]?.dayOldDiscountAfterDays;
            take(
              variantId,
              l['quantity'] as int,
              aged: l['dayOld'] == true ? daysBefore(today, after ?? 0) : null,
            );
          }
      }
    }

    return {
      for (final v in {...lots.keys, ...short.keys})
        v: _level(lots[v] ?? const [], short[v] ?? 0, rules[v], today),
    };
  }

  VariantStock _level(
    List<ViewLot> lots,
    int short,
    CatalogProduct? rule,
    String today,
  ) {
    var fresh = 0;
    var dayOld = 0;
    var wasteDue = 0;
    final oldIds = <String>{};
    final open = lots.where((l) => l.left > 0).toList();
    for (final l in open) {
      final age = daysBetween(l.producedOn, today);
      if (isDayOld(age, rule?.dayOldDiscountAfterDays)) {
        dayOld += l.left;
        oldIds.add(l.id);
      } else {
        fresh += l.left;
      }
      final end = rule?.dayOldWasteAfterDays;
      if (end != null && age >= end) wasteDue += l.left;
    }
    return VariantStock(
      fresh: fresh,
      dayOld: dayOld,
      wasteDue: wasteDue,
      short: short,
      lots: open,
      dayOldLotIds: oldIds,
    );
  }

  /// Lots past their last day, oldest first (M6.3).
  Future<List<WasteDue>> wasteList(DateTime now) async {
    final today = localDayOf(now);
    final stock = await view(now);
    final query = _db.select(_db.catalogVariants).join([
      innerJoin(
        _db.catalogProducts,
        _db.catalogProducts.id.equalsExp(_db.catalogVariants.productId),
      ),
    ]);
    final out = <WasteDue>[];
    for (final r in await query.get()) {
      final v = r.readTable(_db.catalogVariants);
      final p = r.readTable(_db.catalogProducts);
      final end = p.dayOldWasteAfterDays;
      if (end == null) continue;
      for (final l in stock[v.id]?.lots ?? const <ViewLot>[]) {
        if (daysBetween(l.producedOn, today) >= end) {
          out.add(WasteDue(lot: l, productName: p.name, variantName: v.name));
        }
      }
    }
    out.sort((a, b) => a.lot.producedOn.compareTo(b.lot.producedOn));
    return out;
  }
}

final stockRepositoryProvider = Provider<StockRepository>(
  (ref) => StockRepository(
    ref.watch(tillDatabaseProvider),
    ref.watch(restClientProvider).stock,
  ),
);

/// Whoever changes stock invalidates this.
final stockViewProvider = FutureProvider<Map<String, VariantStock>>(
  (ref) => ref.watch(stockRepositoryProvider).view(DateTime.now()),
);
