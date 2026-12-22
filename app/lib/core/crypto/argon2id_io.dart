import 'dart:typed_data';

import 'package:argon2/argon2.dart';

/// Raw Argon2id (v=19) of [pin] with [salt].
Uint8List argon2idHash(
  String pin,
  Uint8List salt, {
  required int iterations,
  required int memory,
  required int lanes,
  int length = 32,
}) {
  final params = Argon2Parameters(
    Argon2Parameters.ARGON2_id,
    salt,
    version: Argon2Parameters.ARGON2_VERSION_13,
    iterations: iterations,
    memory: memory,
    lanes: lanes,
  );
  final generator = Argon2BytesGenerator()..init(params);
  final out = Uint8List(length);
  generator.generateBytesFromString(pin, out);
  return out;
}
