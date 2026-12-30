import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../domain/cash_rules.dart';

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
