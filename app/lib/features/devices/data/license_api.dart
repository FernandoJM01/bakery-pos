import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';

/// The licence the vendor signed for this server: how many sales tills (and
/// production phones, if limited) it may have, and how many are in use.
class LicenseStatus {
  const LicenseStatus({
    required this.valid,
    required this.problem,
    required this.customer,
    required this.tills,
    required this.tillsUsed,
    required this.productionDevices,
    required this.productionUsed,
  });

  factory LicenseStatus.fromJson(Map<String, dynamic> j) => LicenseStatus(
    valid: j['valid'] == true,
    problem: j['problem'] as String?,
    customer: j['customer'] as String?,
    tills: (j['tills'] as num?)?.toInt(),
    tillsUsed: (j['tillsUsed'] as num?)?.toInt() ?? 0,
    productionDevices: (j['productionDevices'] as num?)?.toInt(),
    productionUsed: (j['productionUsed'] as num?)?.toInt() ?? 0,
  );

  final bool valid;
  final String? problem;
  final String? customer;

  /// Null: no limit.
  final int? tills;
  final int tillsUsed;
  final int? productionDevices;
  final int productionUsed;

  bool get tillsFull => tills != null && tillsUsed >= tills!;
}

final licenseProvider = FutureProvider.autoDispose<LicenseStatus>((ref) async {
  final r = await ref
      .watch(dioProvider)
      .get<Map<String, dynamic>>('/v1/devices/license');
  return LicenseStatus.fromJson(r.data ?? const {});
});

/// The server's answer when the licence has no free place.
bool isLicenseLimit(Object e) =>
    e is DioException &&
    e.response?.data is Map &&
    (e.response!.data as Map)['code'] == 'LICENSE_LIMIT';
