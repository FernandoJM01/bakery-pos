import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../cash/domain/no_pin_item.dart';

/// Movements made without a PIN, for the back office (Caja sin PIN, 30
/// Dec 2026): `GET /v1/cash/no-pin` and the owner's review.
class NoPinApi {
  NoPinApi(this._dio);
  final Dio _dio;

  Future<({List<NoPinItem> items, int pendingCount})> list({
    String? branchId,
    bool all = false,
  }) async {
    final r = await _dio.get<Map<String, dynamic>>(
      '/v1/cash/no-pin',
      queryParameters: {'branchId': ?branchId, if (all) 'status': 'all'},
    );
    final data = r.data ?? const <String, dynamic>{};
    return (
      items: [
        for (final j in (data['items'] as List? ?? const []))
          NoPinItem.fromJson(Map<String, dynamic>.from(j as Map)),
      ],
      pendingCount: data['pendingCount'] as int? ?? 0,
    );
  }

  Future<NoPinItem> review(String id, String outcome, String? note) async {
    final r = await _dio.post<Map<String, dynamic>>(
      '/v1/cash/no-pin/$id/review',
      data: {'outcome': outcome, 'note': ?note},
    );
    return NoPinItem.fromJson(r.data!);
  }
}

final noPinApiProvider = Provider<NoPinApi>(
  (ref) => NoPinApi(ref.watch(dioProvider)),
);

/// Urgente and Por revisar in every branch the person sees: the badge on
/// Turnos. Whoever reviews one invalidates this.
final noPinPendingCountProvider = FutureProvider.autoDispose<int>(
  (ref) async => (await ref.watch(noPinApiProvider).list()).pendingCount,
);
