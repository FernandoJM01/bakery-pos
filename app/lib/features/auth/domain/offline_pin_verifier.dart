import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import '../../../core/crypto/argon2id.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

final offlinePinVerifierProvider = Provider<OfflinePinVerifier>((ref) {
  return const OfflinePinVerifier();
});

class OfflinePinVerifier {
  const OfflinePinVerifier();

  /// Verifies [pin] against the PHC format Argon2id [verifier].
  /// Runs off the UI thread via [Isolate.run] to prevent screen freezes.
  /// Strictly requires: argon2id, v=19, m=65536, t=3, p=1.
  Future<bool> verify(String pin, String verifier) {
    // The browser demo has no isolates and no Argon2 (it signs in online
    // against its fake server): the check simply fails there.
    if (kIsWeb) return Future(() => _verifySync(pin, verifier));
    return Isolate.run(() => _verifySync(pin, verifier));
  }

  static bool _verifySync(String pin, String verifier) {
    try {
      final parts = verifier.split(r'$');
      if (parts.length != 6) return false;
      if (parts[1] != 'argon2id') return false;
      if (parts[2] != 'v=19') return false;

      int? memory;
      int? iterations;
      int? parallelism;

      for (final param in parts[3].split(',')) {
        final kv = param.split('=');
        if (kv.length != 2) return false;
        final val = int.tryParse(kv[1]);
        if (val == null) return false;
        if (kv[0] == 'm') {
          memory = val;
        } else if (kv[0] == 't') {
          iterations = val;
        } else if (kv[0] == 'p') {
          parallelism = val;
        } else {
          return false;
        }
      }

      // Enforce strict contract parameters: m=65536, t=3, p=1
      if (memory != 65536 || iterations != 3 || parallelism != 1) {
        return false;
      }

      final salt = _decodeBase64(parts[4]);
      final expectedHash = _decodeBase64(parts[5]);

      final out = argon2idHash(
        pin,
        salt,
        iterations: iterations!,
        memory: memory!,
        lanes: parallelism!,
        length: expectedHash.length,
      );

      if (out.length != expectedHash.length) return false;
      var diff = 0;
      for (var i = 0; i < out.length; i++) {
        diff |= out[i] ^ expectedHash[i];
      }
      return diff == 0;
    } catch (_) {
      return false;
    }
  }

  /// Encodes a PIN into a standard PHC Argon2id string.
  /// Useful for testing, fixtures, and local PIN generation.
  static String generatePhcVerifier(
    String pin, {
    required Uint8List salt,
    int iterations = 3,
    int memory = 65536,
    int parallelism = 1,
  }) {
    final hash = argon2idHash(
      pin,
      salt,
      iterations: iterations,
      memory: memory,
      lanes: parallelism,
    );

    final saltB64 = base64Url.encode(salt).replaceAll('=', '');
    final hashB64 = base64Url.encode(hash).replaceAll('=', '');
    return '\$argon2id\$v=19\$m=$memory,t=$iterations,p=$parallelism\$$saltB64\$$hashB64';
  }

  static Uint8List _decodeBase64(String input) {
    var normalized = input.replaceAll('-', '+').replaceAll('_', '/');
    final rem = normalized.length % 4;
    if (rem == 2) normalized += '==';
    if (rem == 3) normalized += '=';
    return base64Decode(normalized);
  }
}
