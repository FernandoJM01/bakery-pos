import 'dart:math' as math;
import 'dart:typed_data';

import 'business_info.dart';

/// The tallest logo a ticket takes, in dots.
const logoMaxHeight = 400;

/// Turns an RGBA picture into the printer's black and white (M28).
///
/// The paper colour is read from the picture's edges, so a logo on cream or
/// grey paper works like one on white. Margins of that colour are trimmed,
/// the picture is scaled to [width] dots (or less, to stay within
/// [logoMaxHeight]) by averaging, and each dot is black when it is clearly
/// darker than the paper: three quarters of the way from the paper to the
/// darkest ink, so mid tones such as gold print instead of vanishing.
/// Transparent parts count as white. Null when the picture has nothing dark
/// in it.
ReceiptLogo? logoFromRgba(
  Uint8List rgba,
  int srcW,
  int srcH, {
  required int width,
}) {
  double lum(int x, int y) {
    final i = (y * srcW + x) * 4;
    final a = rgba[i + 3] / 255;
    final l = 0.299 * rgba[i] + 0.587 * rgba[i + 1] + 0.114 * rgba[i + 2];
    return l * a + 255 * (1 - a);
  }

  // The paper: the median of the outermost pixels.
  final edge = <double>[
    for (var x = 0; x < srcW; x++) ...[lum(x, 0), lum(x, srcH - 1)],
    for (var y = 1; y < srcH - 1; y++) ...[lum(0, y), lum(srcW - 1, y)],
  ]..sort();
  final paper = edge.isEmpty ? 255.0 : edge[edge.length ~/ 2];
  final trim = paper - 25;

  // The darkest ink, ignoring the odd stray pixel.
  final hist = List<int>.filled(256, 0);
  for (var y = 0; y < srcH; y++) {
    for (var x = 0; x < srcW; x++) {
      hist[lum(x, y).round().clamp(0, 255)]++;
    }
  }
  var ink = 0.0, seen = 0;
  final few = math.max(1, srcW * srcH ~/ 1000);
  for (var v = 0; v < 256; v++) {
    seen += hist[v];
    if (seen >= few) {
      ink = v.toDouble();
      break;
    }
  }
  if (ink >= trim) return null;
  final threshold = paper - (paper - ink) * 0.25;

  // The part with ink in it.
  var x0 = srcW, y0 = srcH, x1 = -1, y1 = -1;
  for (var y = 0; y < srcH; y++) {
    for (var x = 0; x < srcW; x++) {
      if (lum(x, y) < trim) {
        x0 = math.min(x0, x);
        x1 = math.max(x1, x);
        y0 = math.min(y0, y);
        y1 = math.max(y1, y);
      }
    }
  }
  if (x1 < 0) return null;
  final cw = x1 - x0 + 1, ch = y1 - y0 + 1;

  var w = width;
  var h = (ch * w / cw).round();
  if (h > logoMaxHeight) {
    h = logoMaxHeight;
    w = (cw * h / ch).round();
  }
  w = math.max(w, 8);
  h = math.max(h, 1);

  final bytesPerRow = (w + 7) ~/ 8;
  final out = Uint8List(bytesPerRow * h);
  for (var ty = 0; ty < h; ty++) {
    final sy0 = y0 + ty * ch ~/ h;
    final sy1 = math.max(sy0 + 1, y0 + (ty + 1) * ch ~/ h);
    for (var tx = 0; tx < w; tx++) {
      final sx0 = x0 + tx * cw ~/ w;
      final sx1 = math.max(sx0 + 1, x0 + (tx + 1) * cw ~/ w);
      var sum = 0.0;
      for (var sy = sy0; sy < sy1; sy++) {
        for (var sx = sx0; sx < sx1; sx++) {
          sum += lum(sx, sy);
        }
      }
      if (sum / ((sy1 - sy0) * (sx1 - sx0)) < threshold) {
        out[ty * bytesPerRow + (tx >> 3)] |= 0x80 >> (tx & 7);
      }
    }
  }
  return ReceiptLogo(width: w, height: h, data: out);
}
