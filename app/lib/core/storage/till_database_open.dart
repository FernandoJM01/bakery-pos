/// Opens the till's local database: an encrypted SQLCipher file on the
/// tablet, an in-memory SQLite (WebAssembly) in the browser demo.
library;

export 'till_database_open_io.dart'
    if (dart.library.js_interop) 'till_database_open_web.dart';
