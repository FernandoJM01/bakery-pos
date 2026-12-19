import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/storage/local_database.dart';
import '../domain/business_info.dart';

/// The ticket settings on the server (M28): the back office edits them,
/// the tills fetch them when they sync.
class ReceiptSettingsApi {
  ReceiptSettingsApi(this._dio);
  final Dio _dio;

  static const _path = '/v1/receipt/settings';

  /// The settings and when they were saved (null before the first save).
  Future<(BusinessInfo, String?)> fetchAdmin() async {
    final r = await _dio.get<Map<String, dynamic>>('$_path/admin');
    return (BusinessInfo.fromServer(r.data!), r.data!['updatedAt'] as String?);
  }

  /// Saves them; the logo is sent only when [logoChanged], so an unchanged
  /// one isn't uploaded again.
  Future<void> save(BusinessInfo b, {required bool logoChanged}) =>
      _dio.put<Map<String, dynamic>>(
        _path,
        data: {
          'design': b.design.wire,
          'tradeName': b.tradeName,
          'legalName': b.legalName,
          'rfc': b.rfc,
          'address': b.branchAddress,
          'phone': b.branchPhone,
          'footer': b.footer,
          'qrUrl': b.qrUrl,
          if (logoChanged) 'logo': b.logo?.toJson(),
        },
      );

  /// For a till: the settings if they changed since [since], else null.
  /// Settings never saved are null too: the till keeps what it has.
  Future<(BusinessInfo, String)?> fetchForTill(String? since) async {
    final r = await _dio.get<Map<String, dynamic>>(
      _path,
      queryParameters: {'since': ?since},
    );
    final at = r.data?['updatedAt'] as String?;
    if (r.statusCode == 204 || r.data == null || at == null) return null;
    return (BusinessInfo.fromServer(r.data!), at);
  }
}

final receiptSettingsApiProvider = Provider<ReceiptSettingsApi>(
  (ref) => ReceiptSettingsApi(ref.watch(dioProvider)),
);

/// When the ticket settings this till keeps were saved on the server.
const receiptUpdatedAtKey = 'receipt.updatedAt';

/// Brings the server's ticket settings to this till: kept with the
/// business details, so a till offline at start still prints them.
Future<void> pullReceiptSettings(Ref ref) async {
  final db = ref.read(tillDatabaseProvider);
  final since = await db.getSessionValue(receiptUpdatedAtKey);
  final got = await ref.read(receiptSettingsApiProvider).fetchForTill(since);
  if (got == null) return;
  final (info, at) = got;
  await db.setSessionValue(businessInfoKey, jsonEncode(info.toJson()));
  await db.setSessionValue(receiptUpdatedAtKey, at);
  ref.read(businessInfoProvider.notifier).set(info);
}
