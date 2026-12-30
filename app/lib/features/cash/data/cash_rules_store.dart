import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/storage/local_database.dart';
import '../domain/cash_rules.dart';

/// Where the till keeps the owner's Caja sin PIN rules (session values):
/// fetched from the server when it syncs, or set in Light's Administrar.
const cashRulesKey = 'cash.settings';

Future<CashRules> readCashRules(AppDatabase db) async {
  final raw = await db.getSessionValue(cashRulesKey);
  if (raw == null || raw.isEmpty) return CashRules.defaults;
  try {
    return CashRules.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  } on Object {
    return CashRules.defaults;
  }
}

Future<void> writeCashRules(AppDatabase db, CashRules rules) =>
    db.setSessionValue(cashRulesKey, jsonEncode(rules.toJson()));

/// The rules this till works with; whoever changes them invalidates this.
final cashRulesProvider = FutureProvider<CashRules>(
  (ref) => readCashRules(ref.watch(tillDatabaseProvider)),
);

/// The owner's rules on the server (Administración › Caja).
class CashSettingsApi {
  CashSettingsApi(this._dio);
  final Dio _dio;

  static const _path = '/v1/cash/settings';

  /// For a till, on its device token.
  Future<CashRules> fetchForTill() async {
    final r = await _dio.get<Map<String, dynamic>>(_path);
    return CashRules.fromJson(r.data ?? const {});
  }

  /// For the back office: the rules and when they were saved.
  Future<(CashRules, String?)> fetchAdmin() async {
    final r = await _dio.get<Map<String, dynamic>>('$_path/admin');
    final data = r.data ?? const <String, dynamic>{};
    return (CashRules.fromJson(data), data['updatedAt'] as String?);
  }

  Future<void> save(CashRules rules) =>
      _dio.put<Map<String, dynamic>>(_path, data: rules.toJson());
}

final cashSettingsApiProvider = Provider<CashSettingsApi>(
  (ref) => CashSettingsApi(ref.watch(dioProvider)),
);

/// Brings the owner's rules to this till; kept, so it counts the limit
/// offline. A server without them leaves the till's as they were.
Future<void> pullCashRules(Ref ref) async {
  final rules = await ref.read(cashSettingsApiProvider).fetchForTill();
  final db = ref.read(tillDatabaseProvider);
  if (rules == await readCashRules(db)) return;
  await writeCashRules(db, rules);
  ref.invalidate(cashRulesProvider);
}
