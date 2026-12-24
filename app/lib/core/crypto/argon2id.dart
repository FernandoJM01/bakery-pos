/// Argon2id for PIN verifiers. On the tablet this is the pure-Dart argon2
/// package; in the browser demo it is not available (the package needs
/// 64-bit integers, and the demo signs in online against its fake server).
library;

export 'argon2id_io.dart' if (dart.library.js_interop) 'argon2id_web.dart';
