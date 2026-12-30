import 'dart:async';
import 'dart:convert';

import 'package:bakery_pos/core/sync/pending_report.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/edition/edition.dart';
import '../../../core/api/generated/models/sync_push_request.dart';
import '../../../core/api/generated/models/sync_record.dart';
import '../../../core/api/generated/models/sync_result_status.dart';
import '../../../core/api/generated/sync/sync_api_client.dart';
import '../../../core/storage/local_database.dart';
import '../../orders/data/orders_repository.dart';
import '../../oven/data/oven_repository.dart';
import '../../cash/data/cash_rules_store.dart';
import '../../printing/data/receipt_settings_sync.dart';
import '../../stock/data/stock_repository.dart';

import 'package:bakery_pos/core/sync/server_reachability.dart';

import '../../till_catalog/data/till_catalog_repository.dart';

/// Delivers the outbox and refreshes the catalog (M2 brief 4.3).
///
/// Every cycle pushes pending records oldest first in batches of up to 100,
/// then pulls the catalog. A cycle runs every 15 seconds while the app is
/// open, at once when started (after login) and on [syncNow]. Failures back
/// off 15, 30, then 60 seconds and stay at 60 until a cycle succeeds.
class SyncWorker extends ChangeNotifier {
  SyncWorker({
    required this.db,
    required this.api,
    required this.catalog,
    this.stock,
    this.orders,
    this.oven,
    DateTime Function()? clock,
    this.onCatalogUpdated,
    this.onStockUpdated,
    this.onOrdersUpdated,
    this.onOvenUpdated,
    this.receipt,
    this.cashRules,
    this.cycleLimit = defaultCycleLimit,
    this.stepLimit = defaultStepLimit,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final SyncApiClient api;
  final TillCatalogRepository catalog;
  final DateTime Function() _clock;
  final VoidCallback? onCatalogUpdated;
  final StockRepository? stock;
  final VoidCallback? onStockUpdated;
  final OrdersRepository? orders;
  final VoidCallback? onOrdersUpdated;
  final OvenRepository? oven;
  final VoidCallback? onOvenUpdated;

  /// Fetches the ticket's design and logo (M28). Its failure doesn't fail
  /// the cycle: a server without it, or a hiccup, leaves the ticket as it
  /// was.
  final Future<void> Function()? receipt;

  /// Fetches the owner's Caja sin PIN rules (30 Dec 2026); a failure
  /// leaves the ones the till has.
  final Future<void> Function()? cashRules;

  static const interval = Duration(seconds: 15);
  static const _backoff = [
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];
  static const onlineWindow = Duration(seconds: 45);
  static const batchSize = 100;

  /// A cycle that has not finished by then is given up, so one stuck step
  /// can never leave the button and the 15-second loop waiting forever.
  static const defaultCycleLimit = Duration(seconds: 45);
  final Duration cycleLimit;

  Timer? _timer;
  Future<bool>? _running;
  int _failures = 0;
  DateTime? _lastSuccessAt;
  bool _disposed = false;

  /// When the next cycle is due after the last one.
  Duration get nextDelay =>
      _failures == 0 ? interval : _backoff[(_failures - 1).clamp(0, 2)];

  int get consecutiveFailures => _failures;

  /// Online means the last request to the server succeeded within 45 s.
  bool get isOnline =>
      _lastSuccessAt != null &&
      _clock().difference(_lastSuccessAt!) <= onlineWindow;

  /// Starts the loop with an immediate cycle.
  void start() {
    if (_timer != null || _disposed) return;
    _schedule(Duration.zero);
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Runs a cycle now (the "Sincronizar ahora" button, or a reconnect).
  Future<bool> syncNow() async {
    final ok = await runCycle();
    if (_timer != null) _schedule(nextDelay);
    return ok;
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, () async {
      await runCycle();
      if (_timer != null && !_disposed) _schedule(nextDelay);
    });
  }

  /// One push-then-pull cycle; returns whether the server was reached.
  /// Overlapping calls share the cycle already running.
  Future<bool> runCycle() => _running ??= _cycle()
      .timeout(
        cycleLimit,
        onTimeout: () {
          debugPrint('sync: gave up after ${cycleLimit.inSeconds} s at $_step');
          _failures++;
          ServerReachability.missed(_clock());
          if (!_disposed) notifyListeners();
          return false;
        },
      )
      .whenComplete(() {
        _running = null;
      });

  /// The step the running cycle is on, for the log when one fails.
  String _step = 'idle';

  Future<bool> _cycle() async {
    try {
      _step = 'push';
      PendingReport.count = await db.pendingOutboxCount();
      await _pushAll();
      PendingReport.count = await db.pendingOutboxCount();
      _step = 'catalog';
      final applied = await catalog.pull();
      if (applied > 0) onCatalogUpdated?.call();
      // The rest are independent: one that fails or hangs is logged and
      // skipped, and the others still run (a stuck stock step once kept a
      // new ticket logo from ever arriving). The ticket goes first: it is
      // the smallest.
      await _side('receipt', () async => receipt?.call());
      await _side('cash', () async => cashRules?.call());
      await _side('stock', () async {
        await stock?.pull();
        onStockUpdated?.call();
      });
      await _side('orders', () async {
        await orders?.pull();
        onOrdersUpdated?.call();
      });
      await _side('oven', () async {
        await oven?.pull();
        onOvenUpdated?.call();
      });
      _step = 'idle';
      _failures = 0;
      _lastSuccessAt = _clock();
      ServerReachability.reached(_lastSuccessAt!);
      return true;
    } catch (e) {
      // Network errors, 5xx and refusals all leave the outbox as it is.
      // DEVICE_REVOKED is handled by the device interceptor (M1 rule).
      // Only the step and the kind of error: never a request or its data.
      final status = e is DioException ? ' ${e.response?.statusCode}' : '';
      debugPrint('sync: $_step failed (${e.runtimeType}$status)');
      _failures++;
      // No answer at all: the PIN screen need not wait for the server.
      if (e is DioException && e.response == null) {
        ServerReachability.missed(_clock());
      }
      return false;
    } finally {
      if (!_disposed) notifyListeners();
    }
  }

  /// How long one of the independent steps may take before it is skipped.
  static const defaultStepLimit = Duration(seconds: 8);
  final Duration stepLimit;

  /// Steps still running from an earlier cycle: not started again until
  /// they end, so a stuck one never piles up.
  final _sideRunning = <String, Future<void>>{};

  Future<void> _side(String name, Future<void> Function() step) async {
    if (_sideRunning.containsKey(name)) {
      debugPrint('sync: $name still running from before, skipped');
      return;
    }
    _step = name;
    final sw = Stopwatch()..start();
    // A block body: `remove` returns this very future, and whenComplete
    // would wait on it.
    final run = step().whenComplete(() {
      _sideRunning.remove(name);
    });
    _sideRunning[name] = run;
    try {
      await run.timeout(stepLimit);
    } on TimeoutException {
      debugPrint('sync: $name took over ${stepLimit.inSeconds} s, skipped');
    } catch (e) {
      // Only the kind of error: never a request or its data.
      final status = e is DioException ? ' ${e.response?.statusCode}' : '';
      debugPrint('sync: $name failed (${e.runtimeType}$status)');
    }
    if (kDebugMode && sw.elapsedMilliseconds > 2000) {
      debugPrint('sync: $name took ${sw.elapsedMilliseconds} ms');
    }
  }

  Future<void> _pushAll() async {
    for (;;) {
      final batch = await db.pendingOutbox(limit: batchSize);
      if (batch.isEmpty) return;
      await db.batch((b) {
        for (final r in batch) {
          b.update(
            db.outboxEntries,
            OutboxEntriesCompanion(attempts: Value(r.attempts + 1)),
            where: (o) => o.id.equals(r.id),
          );
        }
      });
      final res = await api.pushRecords(
        body: SyncPushRequest(
          records: [
            for (final r in batch)
              SyncRecord(
                id: r.id,
                type: r.type,
                occurredAt: r.occurredAt.toUtc(),
                actorStaffId: r.actorStaffId,
                payload: jsonDecode(r.payload),
              ),
          ],
        ),
      );
      _lastSuccessAt = _clock();
      final delivered = <String>[];
      await db.transaction(() async {
        for (final result in res.results) {
          switch (result.status) {
            case SyncResultStatus.applied:
            case SyncResultStatus.duplicate:
              delivered.add(result.id);
            case SyncResultStatus.quarantined:
              await (db.update(
                db.outboxEntries,
              )..where((o) => o.id.equals(result.id))).write(
                OutboxEntriesCompanion(
                  status: const Value('QUARANTINED'),
                  lastErrorCode: Value(result.errorCode),
                ),
              );
            case SyncResultStatus.$unknown:
              break;
          }
        }
        await (db.delete(
          db.outboxEntries,
        )..where((o) => o.id.isIn(delivered))).go();
      });
      // A batch the server answered without settling anything would loop.
      if (res.results.isEmpty || batch.length < batchSize) return;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}

final syncWorkerProvider = Provider<SyncWorker>((ref) {
  final worker = SyncWorker(
    db: ref.watch(tillDatabaseProvider),
    api: ref.watch(restClientProvider).sync,
    catalog: ref.watch(tillCatalogRepositoryProvider),
    stock: ref.watch(stockRepositoryProvider),
    onCatalogUpdated: () => ref.invalidate(tillCatalogProvider),
    onStockUpdated: () => ref.invalidate(stockViewProvider),
    orders: ref.watch(ordersRepositoryProvider),
    onOrdersUpdated: () => ref.invalidate(todayTicketsProvider),
    oven: ref.watch(ovenRepositoryProvider),
    onOvenUpdated: () {
      ref.invalidate(ovenDishesProvider);
      ref.invalidate(ovenEnabledProvider);
      ref.invalidate(ovenRulesProvider);
    },
    receipt: () => pullReceiptSettings(ref),
    cashRules: () => pullCashRules(ref),
  );
  ref.onDispose(worker.dispose);
  return worker;
});

/// Whether the till home starts the worker. Widget tests of the shell turn
/// it off: a background cycle there would race the scenario being tested.
/// Light (M27) has no server, so the worker never starts and the outbox is
/// kept for a later upgrade.
final syncAutoStartProvider = Provider<bool>(
  (ref) => ref.watch(capabilitiesProvider).usesServer,
);

/// Waiting and quarantined counts from the outbox, live.
final outboxCountsProvider = StreamProvider<({int pending, int quarantined})>(
  (ref) => ref.watch(tillDatabaseProvider).watchOutboxCounts(),
);
