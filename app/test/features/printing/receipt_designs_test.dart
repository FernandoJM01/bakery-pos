import 'dart:convert';
import 'dart:typed_data';

import 'package:bakery_pos/features/printing/domain/documents.dart';
import 'package:bakery_pos/features/printing/domain/escpos.dart';
import 'package:bakery_pos/features/printing/domain/logo_bits.dart';
import 'package:bakery_pos/features/printing/presentation/ticket_preview.dart';
import 'package:bakery_pos/l10n/app_localizations_es.dart';
import 'package:flutter_test/flutter_test.dart';

import 'escpos_test.dart' as escpos;

/// A 16 × 2 logo: the first row black, the second white.
final _logo = ReceiptLogo(
  width: 16,
  height: 2,
  data: Uint8List.fromList([0xFF, 0xFF, 0, 0]),
);

List<PrintLine> _doc(ReceiptDesign d, {String qr = '', ReceiptLogo? logo}) =>
    receiptDocument(
      AppLocalizationsEs(),
      sampleReceipt(),
      'Sucursal Centro',
      business: BusinessInfo.demo.copyWith(
        design: d,
        qrUrl: qr,
        logo: () => logo,
      ),
    );

String _text(List<PrintLine> doc) =>
    [for (final l in doc) ...l.rows].join('\n');

void main() {
  group('58 mm paper (1 Jan 2027)', () {
    test('every design fits 32 characters a line', () {
      for (final d in ReceiptDesign.values) {
        _fitsOn58(_doc(d, qr: 'https://example.com', logo: _logo));
      }
    });

    test('the classic keeps Cant · Producto · P/U · Importe in 32', () {
      final text = [
        for (final l in _doc(ReceiptDesign.classic)) ...l.rowsOn(32),
      ].join('\n');
      expect(text, contains('CANT PRODUCTO      P/U   IMPORTE'));
      expect(text, contains(r'2    Concha      $9.50    $19.00'));
      // On 80 mm nothing changes.
      expect(
        _text(_doc(ReceiptDesign.classic)),
        contains('CANT PRODUCTO                     P/U    IMPORTE'),
      );
    });

    test('rules, leaders and the black band fill 32', () {
      final doc = _doc(ReceiptDesign.modern);
      expect(doc.firstWhere((l) => l.isRule).rowsOn(32).single, hasLength(32));
      final cash = doc.firstWhere((l) => l.leaders);
      expect(cash.rowsOn(32).single, hasLength(32));
      expect(cash.rowsOn(48).single, hasLength(48));
      final band = _doc(ReceiptDesign.classic)
          .singleWhere((l) => l.left == 'TOTAL');
      expect(band.rowsOn(32).single, hasLength(32));
    });

    test('the logo prints at two thirds and a dot stays black', () {
      final wide = ReceiptLogo(
        width: 576,
        height: 3,
        data: Uint8List(72 * 3)..[72] = 0x80,
      );
      final small = EscPos.logoFor(wide, PaperWidth.mm58);
      expect(small.width, 384);
      expect(small.height, 2);
      expect(small.dot(0, 0) || small.dot(0, 1), isTrue);
      expect(identical(EscPos.logoFor(wide, PaperWidth.mm80), wide), isTrue);
    });

    test('a long folio barcode drops to module 1 when 2 would not fit', () {
      const folio = 'C-0001-0000012345';
      expect(
        escpos.contains(EscPos.barcode128(folio), [0x1D, 0x77, 2]),
        isTrue,
      );
      expect(
        escpos.contains(EscPos.barcode128(folio, dots: 384), [0x1D, 0x77, 1]),
        isTrue,
      );
    });
  });

  test('M28: the classic has Cant · Producto · P/U · Importe, no "x", and '
      'the total on a black band', () {
    final doc = _doc(ReceiptDesign.classic);
    final text = _text(doc);
    expect(text, contains('CANT PRODUCTO                     P/U    IMPORTE'));
    expect(text, contains(r'2    Concha vainilla            $9.50     $19.00'));
    expect(text, isNot(contains(' x ')));
    expect(text, contains(r'Día anterior, antes $3.00'));
    final total = doc.singleWhere((l) => l.left == 'TOTAL');
    // Double height at the normal width: a step under the large size.
    expect(total.inverse && total.tall && !total.large && total.bold, isTrue);
    // The band is solid to the edge: 48 characters.
    expect(total.rows.single, hasLength(48));
    expect(doc.where((l) => l.isRule && l.ruleChar == '='), isEmpty);
    final bytes = EscPos.document(doc);
    expect(escpos.contains(bytes, [0x1D, 0x42, 1]), isTrue);
  });

  test('M28: the ink saver is the classic with the total between double '
      'lines and no black', () {
    final doc = _doc(ReceiptDesign.classicSaver);
    expect(doc.any((l) => l.inverse), isFalse);
    final i = doc.indexWhere((l) => l.left == 'TOTAL');
    expect(doc[i - 1].ruleChar, '=');
    expect(doc[i + 1].ruleChar, '=');
    expect(doc[i - 1].rows.single, '=' * 48);
    expect(_text(doc), contains('CANT PRODUCTO'));
    expect(escpos.contains(EscPos.document(doc), [0x1D, 0x42, 1]), isFalse);
  });

  test('M28: modern puts the logo at the left, the unit price under each '
      'line and dotted leaders; artisan shows what the customer saved', () {
    final modern = _doc(ReceiptDesign.modern, logo: _logo);
    expect(modern.first.image, same(_logo));
    expect(modern.first.center, isFalse);
    final text = _text(modern);
    expect(text, contains(r'     $9.50 c/u'));
    expect(text, contains('Efectivo ....'));
    expect(text, contains('Folio    CENTRO-08-000142'));

    final artisan = _doc(ReceiptDesign.artisan);
    // Six bolillos from the day before, 50 cents each below their price.
    final saved = artisan.singleWhere((l) => l.inverse);
    expect(saved.left, r'Hoy ahorró $3.00');
    expect(_text(artisan), contains('Gracias por preferirnos'));
  });

  test('M28: every design prints the folio barcode, and the logo and QR '
      'only when set', () {
    for (final d in ReceiptDesign.values) {
      final bare = _doc(d);
      expect(bare.where((l) => l.barcode == 'CENTRO-08-000142'), hasLength(1));
      expect(bare.any((l) => l.image != null || l.qr != null), isFalse);
      final full = _doc(d, qr: 'https://wa.me/525512345678', logo: _logo);
      expect(full.where((l) => l.image != null), hasLength(1), reason: d.name);
      expect(full.where((l) => l.qr != null), hasLength(1), reason: d.name);
    }
  });

  test('M28: the logo is sent as a raster image and the QR as GS ( k', () {
    final bytes = EscPos.document(
      _doc(ReceiptDesign.classic, qr: 'https://x.mx', logo: _logo),
    );
    // GS v 0, 2 bytes a row, 2 rows, then the dots.
    expect(
      escpos.contains(bytes, [0x1D, 0x76, 0x30, 0, 2, 0, 2, 0, 0xFF, 0xFF]),
      isTrue,
    );
    final data = 'https://x.mx'.codeUnits;
    expect(
      escpos.contains(bytes, [
        0x1D, 0x28, 0x6B, data.length + 3, 0, 0x31, 0x50, 0x30, ...data, //
      ]),
      isTrue,
    );
    // A tall logo goes in bands of 128 rows.
    final tall = ReceiptLogo(width: 8, height: 300, data: Uint8List(300));
    final raster = EscPos.raster(tall);
    expect(raster.length, 300 + 3 * 8);
    expect(raster.sublist(6, 8), [128, 0]);
  });

  test('M28: a picture becomes the printer logo: margins trimmed, scaled, '
      'dark dots black', () {
    // 40 × 20, white, with a black 20 × 10 block in the middle.
    const w = 40, h = 20;
    final rgba = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        final black = x >= 10 && x < 30 && y >= 5 && y < 15;
        rgba.setAll(i, black ? [0, 0, 0, 255] : [255, 255, 255, 255]);
      }
    }
    final logo = logoFromRgba(rgba, w, h, width: 64)!;
    // The block alone, scaled to 64 wide: all black.
    expect((logo.width, logo.height), (64, 32));
    expect(logo.data.every((b) => b == 0xFF), isTrue);
    // A white picture has no logo.
    expect(
      logoFromRgba(Uint8List(16)..fillRange(0, 16, 255), 2, 2, width: 8),
      isNull,
    );
  });

  test('M28: a gold logo on cream paper prints its gold and drops the '
      'paper', () {
    // Cream paper, a gold frame (a mid tone) and a dark brown mark inside.
    const w = 40, h = 40;
    final rgba = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final frame = x < 4 || x >= w - 4 || y < 4 || y >= h - 4;
        final mark = x >= 16 && x < 24 && y >= 16 && y < 24;
        final inPaper = x < 2 || x >= w - 2 || y < 2 || y >= h - 2;
        final c = inPaper
            ? const [245, 238, 222]
            : mark
            ? const [70, 35, 20]
            : frame
            ? const [196, 154, 72]
            : const [245, 238, 222];
        rgba.setAll((y * w + x) * 4, [...c, 255]);
      }
    }
    final logo = logoFromRgba(rgba, w, h, width: 36)!;
    // Trimmed to the frame: the cream margin is gone.
    expect((logo.width, logo.height), (36, 36));
    // The gold frame and the brown mark print; the cream inside does not.
    expect(logo.dot(0, 0), isTrue);
    expect(logo.dot(35, 18), isTrue);
    expect(logo.dot(18, 18), isTrue);
    expect(logo.dot(8, 8), isFalse);
  });

  test('M28: the design, QR and logo are kept with the business details and '
      'read from the server', () {
    final info = BusinessInfo.demo.copyWith(
      design: ReceiptDesign.classicSaver,
      qrUrl: 'https://wa.me/1',
      logo: () => _logo,
    );
    final back = BusinessInfo.decode(jsonEncode(info.toJson()))!;
    expect(back.design, ReceiptDesign.classicSaver);
    expect(back.qrUrl, 'https://wa.me/1');
    expect(back.logo!.data, _logo.data);
    // Old saved details, from before M28, print the classic.
    expect(
      BusinessInfo.fromJson({'tradeName': 'Panadería'}).design,
      ReceiptDesign.classic,
    );
    final server = BusinessInfo.fromServer({
      'design': 'modern',
      'tradeName': 'Los Hermanos',
      'address': 'Calle 1',
      'phone': '55 1234',
      'footer': '',
      'logo': null,
    });
    expect(server.design, ReceiptDesign.modern);
    expect(server.branchAddress, 'Calle 1');
    expect(server.branchPhone, '55 1234');
    expect(server.footer, BusinessInfo.demo.footer);
  });
}

void _fitsOn58(List<PrintLine> doc) {
  for (final l in doc) {
    for (final row in l.rowsOn(PaperWidth.mm58.columns)) {
      expect(row.length, lessThanOrEqualTo(l.columnsOn(32)), reason: row);
    }
  }
}
