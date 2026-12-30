import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_database.dart';
import '../domain/cash_rules.dart';
import 'cash_settings_api.dart';

export 'cash_settings_api.dart';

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

/// Brings the owner's rules to this till; kept, so it counts the limit
/// offline. A server without them leaves the till's as they were.
Future<void> pullCashRules(Ref ref) async {
  final rules = await ref.read(cashSettingsApiProvider).fetchForTill();
  final db = ref.read(tillDatabaseProvider);
  if (rules == await readCashRules(db)) return;
  await writeCashRules(db, rules);
  ref.invalidate(cashRulesProvider);
}
