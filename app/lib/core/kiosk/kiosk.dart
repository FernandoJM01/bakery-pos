import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where kiosk mode stands on this tablet (M28).
class KioskStatus {
  const KioskStatus({
    required this.owner,
    required this.enabled,
    required this.locked,
  });

  /// The app is the tablet's device owner: full kiosk mode is possible.
  final bool owner;

  /// Kiosk mode is on.
  final bool enabled;

  /// The screen is locked to the app right now.
  final bool locked;

  static KioskStatus fromMap(Object? raw) {
    final m = (raw as Map?) ?? const {};
    return KioskStatus(
      owner: m['owner'] == true,
      enabled: m['enabled'] == true,
      locked: m['locked'] == true,
    );
  }
}

/// Kiosk mode (M28), carried out by the Android side (Kiosk.kt). Only
/// Android tablets have it; elsewhere [supported] is false.
class Kiosk {
  const Kiosk({this.channel = const MethodChannel('bakery_pos/kiosk')});

  final MethodChannel channel;

  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<KioskStatus> _call(String method) async =>
      KioskStatus.fromMap(await channel.invokeMethod<Object>(method));

  Future<KioskStatus> status() => _call('status');

  /// On with device owner; without it, Android's screen pinning.
  Future<KioskStatus> enable() => _call('enable');

  /// Frees the tablet and opens Android's Settings; back in the app it
  /// locks again.
  Future<KioskStatus> maintenance() => _call('maintenance');

  Future<KioskStatus> disable() => _call('disable');

  /// Kiosk mode off and the app no longer the tablet's device owner.
  Future<KioskStatus> release() => _call('release');
}

final kioskProvider = Provider<Kiosk>((ref) => const Kiosk());
