import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client_provider.dart';

/// Tutorial names (M31). Each shows once per person, wherever they sign in.
abstract final class Tutorials {
  static const webWelcome = 'web.welcome';
  static const webStock = 'web.stock';
  static const tillSale = 'till.sale';
}

/// What the server keeps about tutorials (M31).
class TutorialsApi {
  TutorialsApi(this._dio);

  final Dio _dio;

  Future<Map<String, String>> seen() async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/me/tutorials');
    return _seenOf(r.data);
  }

  Future<Map<String, String>> mark(String key, {bool seen = true}) async {
    final r = await _dio.put<Map<String, dynamic>>(
      '/v1/me/tutorials/$key',
      data: {'seen': seen},
    );
    return _seenOf(r.data);
  }

  static Map<String, String> _seenOf(Map<String, dynamic>? data) => {
    for (final e in ((data?['seen'] as Map?) ?? const {}).entries)
      '${e.key}': '${e.value}',
  };
}

final tutorialsApiProvider = Provider<TutorialsApi>(
  (ref) => TutorialsApi(ref.watch(dioProvider)),
);
