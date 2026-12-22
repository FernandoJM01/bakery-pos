import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

/// Browser demo only: the till's tables live in memory, so every visit
/// starts from the same demo data and nothing is kept on the visitor's
/// device. `sqlite3.wasm` is copied next to index.html by
/// `tool/build_web_demo.sh`.
LazyDatabase openEncryptedTillDatabase(Future<String> Function() getKey) {
  return LazyDatabase(() async {
    final sqlite3 = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'));
    sqlite3.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
    return WasmDatabase.inMemory(sqlite3);
  });
}

/// Nothing is written to disk in the browser.
Future<void> deleteTillDatabaseFiles() async {}
