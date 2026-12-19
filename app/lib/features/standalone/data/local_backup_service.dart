import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/edition/edition.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/storage/secure_storage.dart';

/// When the last backup was saved (ISO-8601, UTC).
const lastBackupKey = 'backup.lastAt';

/// The Light tablet's branch and device, kept in the database too so a
/// restored backup brings them back (M27).
const standaloneBranchKey = 'standalone.branch';
const standaloneDeviceKey = 'standalone.device';

/// A backup password is at least this long.
const minBackupPassword = 6;

class BackupException implements Exception {
  const BackupException(this.code);

  /// `password` (wrong password or not a backup) or `version` (made by a
  /// newer app).
  final String code;
}

/// Backups of a Light tablet (M27): the whole database copied into a file
/// encrypted with a password the owner chooses (SQLCipher), and back.
class LocalBackupService {
  LocalBackupService(this._db, this._storage, {Directory? temp})
    : _temp = temp ?? Directory.systemTemp;

  final AppDatabase _db;
  final SecureStorageService _storage;
  final Directory _temp;

  File _tempFile() => File(
    '${_temp.path}/pos-backup-${DateTime.now().microsecondsSinceEpoch}.db',
  );

  Future<Uint8List> export(String password, {DateTime? now}) async {
    final file = _tempFile();
    try {
      await _db.customStatement('ATTACH DATABASE ? AS backup KEY ?', [
        file.path,
        password,
      ]);
      try {
        await _db.customSelect("SELECT sqlcipher_export('backup')").get();
        final version = await _userVersion('main');
        await _db.customStatement('PRAGMA backup.user_version = $version');
      } finally {
        await _db.customStatement('DETACH DATABASE backup');
      }
      final bytes = await file.readAsBytes();
      await _db.setSessionValue(
        lastBackupKey,
        (now ?? DateTime.now()).toUtc().toIso8601String(),
      );
      return bytes;
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  Future<DateTime?> lastBackupAt() async {
    final raw = await _db.getSessionValue(lastBackupKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  /// Replaces everything on this tablet with the backup, then points the
  /// tablet at the restored branch as a Light tablet.
  Future<void> restore(Uint8List bytes, String password) async {
    final file = _tempFile();
    await file.writeAsBytes(bytes, flush: true);
    try {
      try {
        await _db.customStatement('ATTACH DATABASE ? AS backup KEY ?', [
          file.path,
          password,
        ]);
      } catch (_) {
        // A wrong password reads as "file is not a database".
        throw const BackupException('password');
      }
      try {
        final List<String> tables;
        try {
          tables =
              (await _db
                      .customSelect(
                        "SELECT name FROM backup.sqlite_master WHERE type = 'table' "
                        "AND name NOT LIKE 'sqlite_%'",
                      )
                      .get())
                  .map((r) => r.read<String>('name'))
                  .toList();
        } catch (_) {
          throw const BackupException('password');
        }
        if (tables.isEmpty) throw const BackupException('password');
        if (await _userVersion('backup') > await _userVersion('main')) {
          throw const BackupException('version');
        }
        final mine =
            (await _db
                    .customSelect(
                      "SELECT name FROM main.sqlite_master WHERE type = 'table' "
                      "AND name NOT LIKE 'sqlite_%'",
                    )
                    .get())
                .map((r) => r.read<String>('name'))
                .toSet();
        await _db.transaction(() async {
          for (final t in mine) {
            await _db.customStatement('DELETE FROM main."$t"');
            if (!tables.contains(t)) continue;
            final cols = await _columns('main', t);
            final theirs = (await _columns('backup', t)).toSet();
            final shared = [
              for (final c in cols)
                if (theirs.contains(c)) '"$c"',
            ].join(', ');
            await _db.customStatement(
              'INSERT INTO main."$t" ($shared) SELECT $shared FROM backup."$t"',
            );
          }
        });
      } finally {
        await _db.customStatement('DETACH DATABASE backup');
      }
    } finally {
      if (await file.exists()) await file.delete();
    }
    await _rebindTablet();
  }

  Future<void> _rebindTablet() async {
    final branch = await _db.getSessionValue(standaloneBranchKey);
    final device = await _db.getSessionValue(standaloneDeviceKey);
    String? name;
    try {
      name = (jsonDecode(branch ?? '{}') as Map)['name'] as String?;
    } catch (_) {}
    await _storage.saveEnrolledDevice(
      deviceToken: 'standalone',
      deviceJson: device ?? '{}',
      branchJson: branch ?? '{}',
      branchName: name,
    );
    await _storage.saveEdition(Edition.standalone.name);
  }

  Future<int> _userVersion(String schema) async {
    final r = await _db.customSelect('PRAGMA $schema.user_version').getSingle();
    return r.data.values.first as int;
  }

  Future<List<String>> _columns(String schema, String table) async =>
      (await _db.customSelect('PRAGMA $schema.table_info("$table")').get())
          .map((r) => r.read<String>('name'))
          .toList();
}

final localBackupServiceProvider = Provider<LocalBackupService>(
  (ref) => LocalBackupService(
    ref.watch(tillDatabaseProvider),
    ref.watch(secureStorageProvider),
  ),
);
