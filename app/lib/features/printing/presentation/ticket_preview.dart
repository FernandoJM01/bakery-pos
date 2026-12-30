import 'package:flutter/material.dart';

import '../../sale/domain/sale_receipt.dart';
import '../../sale/domain/ticket.dart';
import '../domain/escpos.dart';

/// The paper as the 80 mm printer draws it (M28): 576 dots a line, 48
/// characters of 12 × 24 dots, double size, white on black, the logo dot
/// for dot. The QR and the barcode are drawn as look-alikes.
class TicketPreview extends StatelessWidget {
  const TicketPreview({super.key, required this.lines, this.width = 320});

  final List<PrintLine> lines;
  final double width;

  static const _dots = 576.0;

  @override
  Widget build(BuildContext context) {
    final painter = _TicketPainter(
      lines,
      width / _dots,
      Theme.of(context).textTheme.bodyMedium?.fontFamily,
    );
    return Container(
      key: const Key('ticket-preview'),
      width: width + 28,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(size: Size(width, painter.height), painter: painter),
    );
  }
}

class _TicketPainter extends CustomPainter {
  _TicketPainter(this.lines, this.k, this.font);

  final List<PrintLine> lines;
  final String? font;

  /// Screen pixels per printer dot.
  final double k;

  static const _ink = Color(0xFF111111);
  static const _qrDots = 25 * 6;
  static const _barcodeDots = 64 + 30;

  double _lineHeight(PrintLine l) {
    if (l.image != null) return l.image!.height * k;
    if (l.qr != null) return (_qrDots + 24) * k;
    if (l.barcode != null) return (_barcodeDots + 24) * k;
    return l.rows.length * (l.large || l.tall ? 48 : 24) * k;
  }

  double get height => lines.fold(0.0, (a, l) => a + _lineHeight(l));

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = _ink;
    var y = 0.0;
    for (final l in lines) {
      final h = _lineHeight(l);
      if (l.image != null) {
        _logo(canvas, l, y);
      } else if (l.qr != null) {
        _qr(canvas, l.qr!, y, ink);
      } else if (l.barcode != null) {
        _barcode(canvas, l.barcode!, y, ink);
      } else {
        _text(canvas, l, y, ink);
      }
      y += h;
    }
  }

  void _logo(Canvas canvas, PrintLine l, double y) {
    final logo = l.image!;
    final left = l.center ? (576 - logo.width) / 2 : 0.0;
    // A little taller than a dot, so the rows meet without grey seams.
    final ink = Paint()
      ..color = _ink
      ..isAntiAlias = false;
    for (var py = 0; py < logo.height; py++) {
      var run = -1;
      for (var px = 0; px <= logo.width; px++) {
        final on = px < logo.width && logo.dot(px, py);
        if (on && run < 0) run = px;
        if (!on && run >= 0) {
          canvas.drawRect(
            Rect.fromLTWH(
              (left + run) * k,
              y + py * k,
              (px - run) * k,
              k + 0.5,
            ),
            ink,
          );
          run = -1;
        }
      }
    }
  }

  void _qr(Canvas canvas, String data, double y, Paint ink) {
    const n = 25;
    final m = 6 * k;
    final left = (576 - _qrDots) / 2 * k;
    var seed = data.codeUnits.fold(7, (a, c) => (a * 31 + c) & 0x7fffffff);
    bool finder(int i, int j) {
      for (final (a, b) in [(0, 0), (0, n - 7), (n - 7, 0)]) {
        if (i >= a && i < a + 7 && j >= b && j < b + 7) {
          final d = [
            (i - a - 3).abs(),
            (j - b - 3).abs(),
          ].reduce((p, q) => p > q ? p : q);
          return d != 2;
        }
      }
      return false;
    }

    bool inFinder(int i, int j) =>
        (i < 8 && j < 8) || (i < 8 && j >= n - 8) || (i >= n - 8 && j < 8);
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        bool on;
        if (inFinder(i, j)) {
          on = finder(i, j);
        } else {
          seed = (seed * 1103515245 + 12345) & 0x7fffffff;
          on = (seed >> 16) & 1 == 1;
        }
        if (on) {
          canvas.drawRect(
            Rect.fromLTWH(left + j * m, y + 12 * k + i * m, m, m),
            ink,
          );
        }
      }
    }
  }

  void _barcode(Canvas canvas, String data, double y, Paint ink) {
    final widths = <int>[2, 1, 1, 2];
    for (final c in data.codeUnits) {
      widths.addAll([1 + c % 3, 1 + (c >> 2) % 2, 1 + (c >> 1) % 3, 1]);
    }
    widths.addAll([2, 3, 1, 1, 2]);
    final total = widths.fold(0, (a, b) => a + b);
    final unit = 576 * 0.7 * k / total;
    var x = 576 * 0.15 * k;
    for (final (i, w) in widths.indexed) {
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, y + 12 * k, w * unit, 64 * k), ink);
      }
      x += w * unit;
    }
    _row(canvas, data, y + (12 + 66) * k, center: true, large: false);
  }

  void _text(Canvas canvas, PrintLine l, double y, Paint ink) {
    final rowH = (l.large || l.tall ? 48 : 24) * k;
    for (final (i, t) in l.rows.indexed) {
      final top = y + i * rowH;
      if (l.inverse) {
        canvas.drawRect(Rect.fromLTWH(0, top, 576 * k, rowH), ink);
      }
      // Double height at the normal width: the row drawn normal, stretched.
      if (l.tall) {
        canvas
          ..save()
          ..translate(0, top)
          ..scale(1, 2);
      }
      _row(
        canvas,
        t,
        l.tall ? 0 : top,
        center: l.center && !l.isRule && !l.inverse,
        large: l.large,
        bold: l.bold,
        color: l.inverse ? Colors.white : _ink,
      );
      if (l.tall) canvas.restore();
    }
  }

  /// One row in fixed cells: each character in its own 12-dot cell (24 when
  /// large), centred the way the printer centres the row.
  void _row(
    Canvas canvas,
    String text,
    double top, {
    required bool center,
    required bool large,
    bool bold = false,
    Color color = _ink,
  }) {
    final cell = (large ? 24 : 12) * k;
    final t = center ? text.trim() : text;
    var x = center ? (576 * k - t.length * cell) / 2 : 0.0;
    final style = TextStyle(
      fontFamily: font,
      color: color,
      fontSize: (large ? 40 : 20) * k,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      height: 1,
    );
    for (final ch in t.characters) {
      if (ch != ' ') {
        final tp = TextPainter(
          text: TextSpan(text: ch, style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            x + (cell - tp.width) / 2,
            top + ((large ? 48 : 24) * k - tp.height) / 2,
          ),
        );
      }
      x += cell;
    }
  }

  @override
  bool shouldRepaint(_TicketPainter old) =>
      old.lines != lines || old.k != k || old.font != font;
}

/// A made-up sale for the preview: the bakery's usual bread, one of it from
/// the day before.
SaleReceipt sampleReceipt() {
  SaleItem item(String id, String name, int cents, {int? full}) => SaleItem(
    variantId: id,
    productName: name,
    variantName: '',
    unitPriceCents: cents,
    fullPriceCents: full ?? cents,
    dayOld: full != null,
    ivaRateId: 'iva0',
    ivaBp: 0,
  );
  final ticket = Ticket(
    lines: [
      TicketLine(item: item('a', 'Concha vainilla', 950), quantity: 2),
      TicketLine(item: item('b', 'Concha chocolate', 950), quantity: 1),
      TicketLine(item: item('c', 'Bolillo', 250, full: 300), quantity: 6),
      TicketLine(item: item('d', 'Oreja', 1400), quantity: 1),
    ],
  );
  final totals = ticket.totals;
  return SaleReceipt(
    saleId: 'preview',
    folio: 'CENTRO-08-000142',
    occurredAt: DateTime(2026, 12, 19, 8, 12),
    cashierName: 'Ana',
    ticket: ticket,
    totals: totals,
    tenderedCents: 10000,
    changeCents: 10000 - totals.totalCents,
  );
}
