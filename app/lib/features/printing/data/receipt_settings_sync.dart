import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_database.dart';
import '../domain/business_info.dart';
import 'receipt_settings_api.dart';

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
