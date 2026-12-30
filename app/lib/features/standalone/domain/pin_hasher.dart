import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:argon2/argon2.dart';

/// Makes a PIN verifier on the tablet in the server's format (Argon2id,
/// v=19, m=65536, t=3, p=1, PHC string), so OfflinePinVerifier accepts it
/// and a later upgrade can keep it (M27).
class PinHasher {
  const PinHasher();

  Future<String> hash(String pin) {
    final salt = Uint8List.fromList(
      List.generate(16, (_) => Random.secure().nextInt(256)),
    );
    return Isolate.run(() => hashWithSalt(pin, salt));
  }

  static String hashWithSalt(String pin, Uint8List salt) {
    final params = Argon2Parameters(
      Argon2Parameters.ARGON2_id,
      salt,
      version: Argon2Parameters.ARGON2_VERSION_13,
      iterations: 3,
      memory: 65536,
      lanes: 1,
    );
    final generator = Argon2BytesGenerator()..init(params);
    final out = Uint8List(32);
    generator.generateBytesFromString(pin, out);
    String b64(List<int> b) => base64Encode(b).replaceAll('=', '');
    return '\$argon2id\$v=19\$m=65536,t=3,p=1\$${b64(salt)}\$${b64(out)}';
  }
}

/// A PIN is 4 to 6 digits.
bool validPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);
