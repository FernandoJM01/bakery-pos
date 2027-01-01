import 'dart:convert';
import 'dart:typed_data';

import 'business_info.dart';

/// Characters on an 80 mm roll at the normal font.
const receiptColumns = 48;

/// The roll in this till's printer (1 Jan 2027): 80 mm, 48 characters and
/// 576 dots a line, or 58 mm, 32 characters and 384 dots. Saved per tablet,
/// with the printer, because each till can have a different one.
enum PaperWidth {
  mm80('80', 48, 576),
  mm58('58', 32, 384);

  const PaperWidth(this.wire, this.columns, this.dots);

  /// How it is saved on the tablet.
  final String wire;
  final int columns;
  final int dots;

  static PaperWidth parse(String? s) =>
      values.firstWhere((p) => p.wire == s, orElse: () => PaperWidth.mm80);
}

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
       ruleChar = null,
       cells = null,
       widths = null,
       narrowWidths = null,
       wrapAt = 1,
       leaders = false;

  /// [left] and [right] with dots between them, across the whole line.
  const PrintLine.leaders(this.left, String this.right, {this.bold = false})
    : center = false,
      large = false,
      tall = false,
      inverse = false,
      barcode = null,
      qr = null,
      image = null,
      ruleChar = null,
      cells = null,
      widths = null,
      narrowWidths = null,
      wrapAt = 1,
      leaders = true;

  /// Rows of fixed columns: [cells] with their [widths] on 80 mm paper and
  /// [narrowWidths] on 58 mm (a negative width is right-aligned). The cell
  /// at [wrapAt] wraps; the others sit on the first row.
  ///
  /// [left] holds the 80 mm rows, one per line, for the screens that show
  /// a document as text.
  PrintLine.table(
    List<String> this.cells,
    List<int> this.widths,
    List<int> this.narrowWidths, {
    this.wrapAt = 1,
    this.bold = false,
  }) : left = _tableRows(cells, widths, wrapAt).join('\n'),
       right = null,
       center = false,
       large = false,
       tall = false,
       inverse = false,
       barcode = null,
       qr = null,
       image = null,
       ruleChar = null,
       leaders = false;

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
      ruleChar = char,
      cells = null,
      widths = null,
      narrowWidths = null,
      wrapAt = 1,
      leaders = false;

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
      ruleChar = null,
      cells = null,
      widths = null,
      narrowWidths = null,
      wrapAt = 1,
      leaders = false;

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
      ruleChar = null,
      cells = null,
      widths = null,
      narrowWidths = null,
      wrapAt = 1,
      leaders = false;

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
      ruleChar = null,
      cells = null,
      widths = null,
      narrowWidths = null,
      wrapAt = 1,
      leaders = false;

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
  final List<String>? cells;
  final List<int>? widths;
  final List<int>? narrowWidths;
  final int wrapAt;

  /// Dots fill the gap between [left] and [right].
  final bool leaders;

  bool get isRule => ruleChar != null;

  /// The characters this line holds at its size on 80 mm paper.
  int get columns => columnsOn(receiptColumns);

  /// The characters this line holds at its size on a roll of [paper].
  int columnsOn(int paper) => large ? paper ~/ 2 : paper;

  /// The text rows it prints on 80 mm paper.
  List<String> get rows => rowsOn(receiptColumns);

  /// The text rows it prints on a roll of [paper] characters: wrapped, a
  /// rule drawn out, and a white-on-black line filled to the edge so the
  /// band is solid.
  List<String> rowsOn(int paper) {
    final columns = columnsOn(paper);
    if (isRule) return [ruleChar! * paper];
    if (cells != null) {
      return _table(paper >= receiptColumns ? widths! : narrowWidths!);
    }
    if (leaders && right != null) {
      final gap = columns - left.length - right!.length - 2;
      if (gap >= 1) return ['$left ${'.' * gap} $right'];
    }
    if (!inverse) return EscPos.row(left, right, columns);
    // A space either side, so the text doesn't touch the band's edge.
    return [
      for (final t in EscPos.row(left, right, columns - 2))
        right == null && center
            ? _centre(t, columns)
            : ' ${t.padRight(columns - 2)} ',
    ];
  }

  List<String> _table(List<int> widths) => _tableRows(cells!, widths, wrapAt);

  static List<String> _tableRows(
    List<String> cells,
    List<int> widths,
    int wrapAt,
  ) {
    final parts = EscPos.row(
      cells[wrapAt],
      null,
      widths[wrapAt].abs(),
    ).map((t) => t.trimRight()).toList();
    return [
      for (final (row, part) in parts.indexed)
        [
          for (final (i, w) in widths.indexed)
            () {
              final text = i == wrapAt ? part : (row == 0 ? cells[i] : '');
              return w < 0 ? text.padLeft(-w) : text.padRight(w);
            }(),
        ].join(' ').trimRight(),
    ];
  }

  static String _centre(String t, int columns) {
    final pad = (columns - t.length).clamp(0, columns);
    return (' ' * (pad ~/ 2) + t).padRight(columns);
  }
}

/// ESC/POS commands for the ticket printer, 80 or 58 mm (M4 brief 2).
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

  /// The logo at the same share of the line on [paper]: two thirds of its
  /// size on 58 mm, where the line has 384 dots instead of 576.
  static ReceiptLogo logoFor(ReceiptLogo logo, PaperWidth paper) =>
      paper == PaperWidth.mm80
      ? logo
      : logo.scaled(paper.dots / PaperWidth.mm80.dots);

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

  /// GS k, CODE128 set B: height 64 dots, module 2, text below; module 1
  /// when at 2 it would not fit in [dots] (a long folio on 58 mm paper).
  static List<int> barcode128(String data, {int dots = 576}) {
    final body = [0x7B, 0x42, ...encode(data)];
    // Start, data, check digit (11 modules each) and the 13-module stop.
    final modules = 11 * (data.length + 2) + 13;
    final module = modules * 2 <= dots ? 2 : 1;
    return [
      0x1D, 0x68, 64, // height
      0x1D, 0x77, module, // module width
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
    PaperWidth paper = PaperWidth.mm80,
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
          ..add(barcode128(l.barcode!, dots: paper.dots))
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
        b.add(raster(logoFor(l.image!, paper)));
        continue;
      }
      for (final t in l.rowsOn(paper.columns)) {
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
