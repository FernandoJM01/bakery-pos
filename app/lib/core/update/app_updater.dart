import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/auth/data/till_auth_service.dart';
import '../api/api_client_provider.dart';
import '../storage/local_database.dart';
import 'app_version.dart';

export 'app_version.dart';

/// What the native side does for the updater; a fake in tests.
abstract class UpdaterNative {
  Future<String?> takeError();
  Future<bool> verify(String path, String sha256);
  Future<void> install(String path);
  Future<String> folder();
}

class _ChannelNative implements UpdaterNative {
  static const _c = MethodChannel('bakery_pos/updater');

  @override
  Future<String?> takeError() => _c.invokeMethod<String>('takeError');

  @override
  Future<bool> verify(String path, String sha256) async =>
      await _c.invokeMethod<bool>('verify', {'path': path, 'sha256': sha256}) ??
      false;

  @override
  Future<void> install(String path) =>
      _c.invokeMethod<void>('install', {'path': path});

  @override
  Future<String> folder() async =>
      '${(await getApplicationSupportDirectory()).path}/updates';
}

/// Keys in the till's own key-value table.
const updateTargetKey = 'update.target';
const updateWaitingKey = 'update.waiting';

/// Till app updates (M30). After each sync the till asks the server whether
/// there is a newer version. If so it downloads it, checks it is exactly
/// the file the server offered, and installs it when nobody is selling: no
/// cashier signed in, or between 1:00 and 5:00. The tablet, being its own
/// device owner, installs it with nobody at the screen and opens the app
/// again; the back office sees each step.
class AppUpdater {
  AppUpdater({
    required this.dio,
    required this.db,
    required this.native,
    required this.currentCode,
    required this.isSelling,
    DateTime Function()? clock,
    this.checkEvery = const Duration(minutes: 5),
  }) : _clock = clock ?? DateTime.now;

  final Dio dio;
  final AppDatabase db;
  final UpdaterNative native;
  final int Function() currentCode;
  final bool Function() isSelling;
  final DateTime Function() _clock;
  final Duration checkEvery;
  DateTime? _lastCheck;

  Future<void> _report(String status, int versionCode, [String? message]) =>
      dio.post<void>(
        '/v1/app-update/report',
        data: {
          'status': status,
          'versionCode': versionCode,
          'message': ?message,
        },
      );

  bool _quietHours() {
    final h = _clock().hour;
    return h >= 1 && h < 5;
  }

  Future<void> run() async {
    final current = currentCode();
    if (current <= 0) return;

    // How the last install went.
    final target = int.tryParse(
      await db.getSessionValue(updateTargetKey) ?? '',
    );
    if (target != null) {
      final error = await native.takeError();
      if (current >= target) {
        await _report('installed', current);
        await db.setSessionValue(updateTargetKey, '');
      } else if (error != null) {
        await _report('failed', target, error);
        await db.setSessionValue(updateTargetKey, '');
      }
    }

    final now = _clock();
    if (_lastCheck != null && now.difference(_lastCheck!) < checkEvery) return;
    _lastCheck = now;

    final res = await dio.get<Map<String, dynamic>>(
      '/v1/app-update',
      queryParameters: {'versionCode': current},
    );
    final u = res.data?['update'] as Map<String, dynamic>?;
    if (u == null) return;
    final id = u['id'] as String;
    final code = (u['versionCode'] as num).toInt();
    final sha = u['sha256'] as String;

    final dir = await native.folder();
    await Directory(dir).create(recursive: true);
    final path = '$dir/$code.apk';
    if (!await native.verify(path, sha)) {
      await _report('downloading', code);
      await dio.download('/v1/app-update/$id/apk', '$path.part');
      await File('$path.part').rename(path);
      if (!await native.verify(path, sha)) {
        await File(path).delete();
        await _report('failed', code, 'download corrupted');
        return;
      }
    }

    if (isSelling() && !_quietHours()) {
      if (await db.getSessionValue(updateWaitingKey) != '$code') {
        await _report('waiting', code);
        await db.setSessionValue(updateWaitingKey, '$code');
      }
      return;
    }

    await _report('installing', code);
    await db.setSessionValue(updateTargetKey, '$code');
    try {
      await native.install(path);
    } on PlatformException catch (e) {
      await db.setSessionValue(updateTargetKey, '');
      await _report('failed', code, e.message ?? e.code);
    }
  }
}

final updaterNativeProvider = Provider<UpdaterNative>((_) => _ChannelNative());

final appUpdaterProvider = Provider<AppUpdater>(
  (ref) => AppUpdater(
    dio: ref.watch(dioProvider),
    db: ref.watch(tillDatabaseProvider),
    native: ref.watch(updaterNativeProvider),
    currentCode: () => AppVersion.code,
    isSelling: () => ref.read(tillSessionProvider) != null,
  ),
);

/// Runs the updater on its own clock (M30), signed in or not: the sync only
/// runs while someone is signed in, and an update installs precisely when
/// nobody is. A first check shortly after start, then every [every], and
/// again whenever the app comes back to the screen (the tablet woke up).
class AppUpdateScheduler with WidgetsBindingObserver {
  AppUpdateScheduler(
    this._run, {
    this.firstAfter = const Duration(seconds: 30),
    this.every = const Duration(minutes: 5),
  });

  final Future<void> Function() _run;
  final Duration firstAfter;
  final Duration every;
  Timer? _first;
  Timer? _timer;
  Future<void>? _running;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _first = Timer(firstAfter, tick);
    _timer = Timer.periodic(every, (_) => tick());
  }

  void stop() {
    WidgetsBinding.instance.removeObserver(this);
    _first?.cancel();
    _timer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) tick();
  }

  /// One run at a time; errors (no network, not enrolled yet) wait for the
  /// next tick.
  Future<void> tick() => _running ??= _run()
      .catchError((Object e) => debugPrint('update: ${e.runtimeType}'))
      .whenComplete(() => _running = null);
}
