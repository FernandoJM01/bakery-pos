import 'dart:convert';
import 'dart:io';

import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/update/app_updater.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The server as the updater sees it: one optional newer version.
class _Server implements HttpClientAdapter {
  Map<String, dynamic>? update;
  final reports = <Map<String, dynamic>>[];
  int downloads = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    ResponseBody json(Object v) => ResponseBody.fromString(
      jsonEncode(v),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
    if (o.path == '/v1/app-update') return json({'update': update});
    if (o.path.endsWith('/apk')) {
      downloads++;
      return ResponseBody.fromBytes(utf8.encode('APK'), 200);
    }
    if (o.path == '/v1/app-update/report') {
      reports.add(Map<String, dynamic>.from(o.data as Map));
      return json({'ok': true});
    }
    return json({});
  }

  @override
  void close({bool force = false}) {}
}

class _Native implements UpdaterNative {
  _Native(this.dir);
  final String dir;
  String? error;
  final installs = <String>[];
  bool failInstall = false;

  @override
  Future<String> folder() async => dir;

  @override
  Future<void> install(String path) async {
    if (failInstall) throw PlatformException(code: 'updater', message: 'no');
    installs.add(path);
  }

  @override
  Future<String?> takeError() async {
    final e = error;
    error = null;
    return e;
  }

  // The fake "APK" is the bytes APK; its hash is "good".
  @override
  Future<bool> verify(String path, String sha256) async =>
      File(path).existsSync() && sha256 == 'good';
}

void main() {
  late AppDatabase db;
  late _Server server;
  late _Native native;
  late Directory dir;
  var code = 1;
  var selling = false;
  var hour = 12;

  AppUpdater updater() => AppUpdater(
    dio: Dio(BaseOptions(baseUrl: 'http://x'))..httpClientAdapter = server,
    db: db,
    native: native,
    currentCode: () => code,
    isSelling: () => selling,
    clock: () => DateTime(2026, 12, hour < 5 ? 23 : 22, hour),
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = _Server();
    dir = Directory.systemTemp.createTempSync('upd');
    native = _Native(dir.path);
    code = 1;
    selling = false;
    hour = 12;
  });

  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  const v2 = {'id': 'r2', 'versionCode': 2, 'sha256': 'good'};

  test('M30: nothing newer, nothing happens', () async {
    await updater().run();
    expect(server.reports, isEmpty);
    expect(native.installs, isEmpty);
  });

  test(
    'M30: a newer version is downloaded and installed when nobody sells',
    () async {
      server.update = Map.of(v2);
      await updater().run();
      expect(server.reports.map((r) => r['status']), [
        'downloading',
        'installing',
      ]);
      expect(native.installs, ['${dir.path}/2.apk']);
      expect(await db.getSessionValue(updateTargetKey), '2');

      // Android restarts the app on version 2: the server hears it worked.
      code = 2;
      server.update = null;
      await updater().run();
      expect(server.reports.last, {'status': 'installed', 'versionCode': 2});
      expect(await db.getSessionValue(updateTargetKey), '');
    },
  );

  test('M30: during a sale it waits, and says so once', () async {
    server.update = Map.of(v2);
    selling = true;
    final u = AppUpdater(
      dio: Dio(BaseOptions(baseUrl: 'http://x'))..httpClientAdapter = server,
      db: db,
      native: native,
      currentCode: () => code,
      isSelling: () => selling,
      clock: () => DateTime(2026, 12, hour < 5 ? 23 : 22, hour),
      checkEvery: Duration.zero,
    );
    await u.run();
    await u.run();
    expect(server.reports.map((r) => r['status']), ['downloading', 'waiting']);
    expect(server.downloads, 1);
    expect(native.installs, isEmpty);

    // At 3:00 it installs even with a cashier signed in.
    hour = 3;
    await u.run();
    expect(native.installs, hasLength(1));
  });

  test(
    'M30: "check now" skips the wait and installs while signed in',
    () async {
      final u = updater();
      expect(await u.run(), UpdateOutcome.upToDate);

      // Uploaded a minute later: the timer would wait, the button does not.
      server.update = Map.of(v2);
      selling = true;
      expect(await u.run(), UpdateOutcome.skipped);
      expect(await u.run(force: true), UpdateOutcome.installing);
      expect(native.installs, ['${dir.path}/2.apk']);
    },
  );

  test('M30: a failed install is reported with its reason', () async {
    server.update = Map.of(v2);
    native.failInstall = true;
    await updater().run();
    expect(server.reports.last['status'], 'failed');
    expect(server.reports.last['message'], 'no');

    // A failure Android reports after the fact arrives on the next run.
    native.failInstall = false;
    await db.setSessionValue(updateTargetKey, '2');
    native.error = 'INSTALL_FAILED_UPDATE_INCOMPATIBLE';
    server.update = null;
    await updater().run();
    expect(server.reports.last, {
      'status': 'failed',
      'versionCode': 2,
      'message': 'INSTALL_FAILED_UPDATE_INCOMPATIBLE',
    });
  });

  test('M30: a corrupted download is thrown away, not installed', () async {
    server.update = {...v2, 'sha256': 'other'};
    await updater().run();
    expect(server.reports.last['message'], 'download corrupted');
    expect(native.installs, isEmpty);
    expect(File('${dir.path}/2.apk').existsSync(), isFalse);
  });
}
