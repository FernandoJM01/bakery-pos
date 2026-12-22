import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

const _fileName = 'bakery_pos_local.sqlite';

/// Keys the connection and refuses to continue unless SQLCipher is the
/// loaded engine: plain SQLite ignores `PRAGMA key`, which would silently
/// store the offline PIN verifiers unencrypted.
void applyEncryptionKey(Database rawDb, String hexKey) {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hexKey)) {
    throw ArgumentError('Database key must be 32 bytes as lowercase hex');
  }
  final cipher = rawDb.select('PRAGMA cipher_version;');
  if (cipher.isEmpty || '${cipher.first.values.first}'.isEmpty) {
    throw StateError(
      'SQLCipher is not available; refusing to open the database',
    );
  }
  rawDb.execute("PRAGMA key = \"x'$hexKey'\";");
}

LazyDatabase openEncryptedTillDatabase(Future<String> Function() getKey) {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, _fileName));
    final key = await getKey();
    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) => applyEncryptionKey(rawDb, key),
    );
  });
}

Future<void> deleteTillDatabaseFiles() async {
  final dbFolder = await getApplicationDocumentsDirectory();
  final base = p.join(dbFolder.path, _fileName);
  for (final path in [base, '$base-wal', '$base-shm', '$base-journal']) {
    final file = File(path);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }
}
