import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client_provider.dart';

/// Tutorial names (M31). Each shows once per person, wherever they sign in.
abstract final class Tutorials {
  static const webWelcome = 'web.welcome';
  static const webStock = 'web.stock';
  static const tillSale = 'till.sale';
  static const setupPrinter = 'setup.printer';
  static const setupKiosk = 'setup.kiosk';
}

class SetupStep {
  const SetupStep({required this.key, required this.done, this.missing = 0});

  factory SetupStep.fromJson(Map<String, dynamic> j) => SetupStep(
    key: j['key'] as String,
    done: j['done'] == true,
    missing: (j['missing'] as num?)?.toInt() ?? 0,
  );

  final String key;
  final bool done;
  final int missing;
}

class SetupStatus {
  const SetupStatus({required this.steps, this.trained = 0, this.staff = 0});

  factory SetupStatus.fromJson(Map<String, dynamic> j) => SetupStatus(
    steps: [
      for (final s in (j['steps'] as List? ?? const []))
        SetupStep.fromJson(s as Map<String, dynamic>),
    ],
    trained: (j['trained'] as num?)?.toInt() ?? 0,
    staff: (j['staff'] as num?)?.toInt() ?? 0,
  );

  final List<SetupStep> steps;

  /// People who have done their tablet tour, of [staff] who use the tablet.
  final int trained;
  final int staff;

  int get done => steps.where((s) => s.done).length;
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

  Future<SetupStatus> setup() async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/setup-status');
    return SetupStatus.fromJson(r.data ?? const {});
  }

  static Map<String, String> _seenOf(Map<String, dynamic>? data) => {
    for (final e in ((data?['seen'] as Map?) ?? const {}).entries)
      '${e.key}': '${e.value}',
  };
}

final tutorialsApiProvider = Provider<TutorialsApi>(
  (ref) => TutorialsApi(ref.watch(dioProvider)),
);
