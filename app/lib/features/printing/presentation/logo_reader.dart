import 'dart:typed_data';
import 'dart:ui' as ui;

import '../domain/business_info.dart';
import '../domain/logo_bits.dart';

/// Pictures bigger than this are turned away before decoding.
const logoMaxFileBytes = 8 * 1024 * 1024;

/// Decodes a PNG or JPG and makes the printer's logo of [width] dots; null
/// when it can't be read or has nothing dark in it.
Future<ReceiptLogo?> readLogo(Uint8List file, {required int width}) async {
  if (file.length > logoMaxFileBytes) return null;
  try {
    final codec = await ui.instantiateImageCodec(file);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final w = image.width, h = image.height;
    image.dispose();
    codec.dispose();
    if (data == null) return null;
    return logoFromRgba(data.buffer.asUint8List(), w, h, width: width);
  } catch (_) {
    return null;
  }
}
