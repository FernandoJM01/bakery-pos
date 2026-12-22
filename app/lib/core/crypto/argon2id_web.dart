import 'dart:typed_data';

/// Not available in the browser demo; callers treat the error as "PIN not
/// verified offline".
Uint8List argon2idHash(
  String pin,
  Uint8List salt, {
  required int iterations,
  required int memory,
  required int lanes,
  int length = 32,
}) {
  throw UnsupportedError('Offline PINs are not available in the browser');
}
