import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// This build's version, read once at start (M30). Device requests carry it
/// in X-App-Version so the back office shows what each tablet runs.
class AppVersion {
  AppVersion._();

  /// "1.1.0+2", or null before it is read or off Android.
  static String? header;

  /// The Android versionCode (the number after the +).
  static int code = 0;

  static const _channel = MethodChannel('bakery_pos/updater');

  static Future<void> load() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('version');
      final name = m?['versionName'] as String? ?? '';
      code = (m?['versionCode'] as num?)?.toInt() ?? 0;
      header = '$name+$code';
    } on Object {
      // Older builds and tests: no version, no header.
    }
  }
}
