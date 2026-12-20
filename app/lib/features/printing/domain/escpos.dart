import 'dart:convert';
import 'dart:typed_data';

import 'business_info.dart';

/// Characters on an 80 mm roll at the normal font.
const receiptColumns = 48;

/// One line of a printed document.
class PrintLine {
  const PrintLine(
    this.left, {
    this.right,
    this.bold = false,
    this.center = false,
    this.large = false,
    this.tall = false,
    this.inverse = false,
  }) : barcode = null,
       qr = null,
       image = null,
       ruleChar = null;

  /// A full-width rule of [char]: dashes, or `=` for a double line.
  const PrintLine.rule([String char = '-'])
    : left = '',
      right = null,
      bold = false,
      center = false,
      large = false,
      tall = false,
      inverse = false,
      barcode = null,
      qr = null,
      image = null,
      ruleChar = char;

  /// A centred CODE128 barcode of [data] with the text under it.
  const PrintLine.barcode(String data)
    : left = '',
      right = null,
      bold = false,
      center = true,
      large = false,
      tall = false,
      inverse = false,
      barcode = data,
      qr = null,
      image = null,
      ruleChar = null;

  /// A centred QR code that leads to [data].
  const PrintLine.qr(String data)
    : left = '',
      right = null,
      bold = false,
      center = true,
      large = false,
      tall = false,
      inverse = false,
      barcode = null,
      qr = data,
      image = null,
      ruleChar = null;

  /// The logo, centred or at the left.
  const PrintLine.image(ReceiptLogo logo, {this.center = true})
    : left = '',
      right = null,
      bold = false,
      large = false,
      tall = false,
      inverse = false,
      barcode = null,
      qr = null,
      image = logo,
      ruleChar = null;

  final String left;
  final String? right;
  final bool bold;
  final bool center;
  final bool large;

  /// Double height at the normal width: a step under [large], for the
  /// total (M28: the owner found the large total too big).
  final bool tall;

  /// White on black, across the whole line.
  final bool inverse;
  final String? barcode;
  final String? qr;
  final ReceiptLogo? image;
  final String? ruleChar;

  bool get isRule => ruleChar != null;

  /// The characters this line holds at its size.
  int get columns => large ? receiptColumns ~/ 2 : receiptColumns;

  /// The text rows it prints: wrapped, a rule drawn out, and a white-on-black
  /// line filled to the edge so the band is solid.
  List<String> get rows {
    if (isRule) return [ruleChar! * receiptColumns];
    if (!inverse) return EscPos.row(left, right, columns);
    // A space either side, so the text doesn't touch the band's edge.
    return [
      for (final t in EscPos.row(left, right, columns - 2))
        right == null && center
            ? _centre(t, columns)
            : ' ${t.padRight(columns - 2)} ',
    ];
  }

  static String _centre(String t, int columns) {
    final pad = (columns - t.length).clamp(0, columns);
    return (' ' * (pad ~/ 2) + t).padRight(columns);
  }
}

/// ESC/POS commands for the 80 mm network printer (M4 brief 2).
class EscPos {
  EscPos._();

  static const init = [0x1B, 0x40];

  /// Code page WPC1252, for the Spanish letters.
  static const codePage = [0x1B, 0x74, 16];

  /// WPC1252 on most printers; some number it differently, so the till
  /// lets the owner pick (M27): 16 WPC1252, 2 PC850, 19 PC858.
  static const defaultCodePage = 16;

  /// Pulse on the cash drawer's pin 2.
  static const drawerKick = [0x1B, 0x70, 0, 25, 250];

  /// One blank line, then a partial cut 16 dots further on: about 6 mm
  /// under the last line. The cutter sits above the print head, so with no
  /// feed at all the last line came out right at the cut; four lines and
  /// 24 dots (about 18 mm) wasted paper.
  static const feedAndCut = [0x1B, 0x64, 1, 0x1D, 0x56, 66, 16];

  static List<int> _align(bool center) => [0x1B, 0x61, center ? 1 : 0];
  static List<int> _bold(bool on) => [0x1B, 0x45, on ? 1 : 0];
  static List<int> _size(bool large, {bool tall = false}) => [
    0x1D,
    0x21,
    large
        ? 0x11
        : tall
        ? 0x01
        : 0,
  ];
  static List<int> _inverse(bool on) => [0x1D, 0x42, on ? 1 : 0];

  /// GS v 0, in bands of up to 128 rows: some printers' buffers take no
  /// more at once.
  static List<int> raster(ReceiptLogo logo) {
    final out = <int>[];
    final w = logo.bytesPerRow;
    for (var y = 0; y < logo.height; y += 128) {
      final h = (logo.height - y).clamp(0, 128);
      out
        ..addAll([0x1D, 0x76, 0x30, 0, w & 0xFF, w >> 8, h & 0xFF, h >> 8])
        ..addAll(logo.data.sublist(y * w, (y + h) * w));
    }
    return out;
  }

  /// GS ( k: a model 2 QR code, 6 dots a module, error level M.
  static List<int> qr(String data) {
    final bytes = encode(data);
    final n = bytes.length + 3;
    List<int> fn(List<int> p) => [
      0x1D, 0x28, 0x6B, p.length & 0xFF, p.length >> 8, ...p, //
    ];
    return [
      ...fn([0x31, 0x41, 0x32, 0x00]),
      ...fn([0x31, 0x43, 6]),
      ...fn([0x31, 0x45, 0x31]),
      0x1D,
      0x28,
      0x6B,
      n & 0xFF,
      n >> 8,
      0x31,
      0x50,
      0x30,
      ...bytes,
      ...fn([0x31, 0x51, 0x30]),
    ];
  }

  /// GS k, CODE128 set B: height 64 dots, module 2, text below.
  static List<int> barcode128(String data) {
    final body = [0x7B, 0x42, ...encode(data)];
    return [
      0x1D, 0x68, 64, // height
      0x1D, 0x77, 2, // module width
      0x1D, 0x48, 2, // text below
      0x1D, 0x6B, 73, body.length, ...body,
    ];
  }

  /// Latin-1 covers Spanish; anything else prints as `?`.
  static List<int> encode(String s) => latin1.encode(
    String.fromCharCodes(s.runes.map((c) => c < 256 ? c : 0x3F)),
  );

  /// [left] and [right] on one row of [columns], [right] flush right. A
  /// [left] too long for the row wraps onto its own lines first.
  static List<String> row(String left, String? right, int columns) {
    if (right == null) return _wrap(left, columns);
    final room = columns - right.length - 1;
    if (room < 1) return [..._wrap(left, columns), right.padLeft(columns)];
    final lines = _wrap(left, room);
    final last = lines.removeLast();
    return [...lines, '${last.padRight(room)} $right'];
  }

  static List<String> _wrap(String text, int columns) {
    final out = <String>[];
    var rest = text;
    while (rest.length > columns) {
      var cut = rest.lastIndexOf(' ', columns);
      if (cut <= 0) cut = columns;
      out.add(rest.substring(0, cut));
      rest = rest.substring(cut).trimLeft();
    }
    out.add(rest);
    return out;
  }

  /// The bytes of a document; [openDrawer] kicks the drawer before printing.
  static Uint8List document(
    List<PrintLine> lines, {
    bool openDrawer = false,
    int codePageNumber = defaultCodePage,
  }) {
    final b = BytesBuilder()
      ..add(init)
      ..add([0x1B, 0x74, codePageNumber]);
    if (openDrawer) b.add(drawerKick);
    for (final l in lines) {
      b
        ..add(_align(l.center))
        ..add(_bold(l.bold))
        ..add(_size(l.large, tall: l.tall))
        ..add(_inverse(l.inverse));
      if (l.barcode != null) {
        b
          ..add(barcode128(l.barcode!))
          ..addByte(0x0A);
        continue;
      }
      if (l.qr != null) {
        b
          ..add(qr(l.qr!))
          ..addByte(0x0A);
        continue;
      }
      if (l.image != null) {
        b.add(raster(l.image!));
        continue;
      }
      for (final t in l.rows) {
        b
          ..add(encode(t))
          ..addByte(0x0A);
      }
    }
    b
      ..add(_inverse(false))
      ..add(_size(false))
      ..add(_bold(false))
      ..add(_align(false))
      ..add(feedAndCut);
    return b.toBytes();
  }
}
