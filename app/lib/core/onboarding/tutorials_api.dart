import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client_provider.dart';

/// Tutorial names (M31). Each shows once per person, wherever they sign in.
abstract final class Tutorials {
  static const webWelcome = 'web.welcome';
  static const webStock = 'web.stock';
  static const tillSale = 'till.sale';

  /// What's new for the till after an update («Novedades»): one key per
  /// release that has news. A new release with news gets a new key, so
  /// everyone sees it once more.
  static const tillNews = 'news.caja-1-1-15';

  /// The app version [tillNews] is about, as shown to people.
  static const tillNewsVersion = '1.1.15';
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

  /// Who has seen tutorial [key], by staff id, and when (owner, for
  /// Empleados).
  Future<Map<String, String>> staffSeen(String key) async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/tutorials/$key/staff');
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
