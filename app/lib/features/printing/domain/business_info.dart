import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The ticket designs the owner can choose (M28). The wire names match the
/// server's.
enum ReceiptDesign {
  classic('classic'),
  classicSaver('classic_saver'),
  modern('modern'),
  artisan('artisan');

  const ReceiptDesign(this.wire);
  final String wire;

  static ReceiptDesign parse(String? s) => values.firstWhere(
    (d) => d.wire == s,
    orElse: () => ReceiptDesign.classic,
  );
}

/// The logo as the printer takes it: 1 bit per dot, black is 1, each row
/// padded to whole bytes.
class ReceiptLogo {
  const ReceiptLogo({
    required this.width,
    required this.height,
    required this.data,
  });

  final int width;
  final int height;
  final Uint8List data;

  int get bytesPerRow => (width + 7) ~/ 8;

  bool dot(int x, int y) =>
      data[y * bytesPerRow + (x >> 3)] & (0x80 >> (x & 7)) != 0;

  /// The logo [factor] times its size (below 1). A dot is black when any
  /// dot it covers was, so thin lines and small letters don't vanish.
  ReceiptLogo scaled(double factor) {
    final w = (width * factor).round().clamp(1, width);
    final h = (height * factor).round().clamp(1, height);
    final bpr = (w + 7) ~/ 8;
    final out = Uint8List(bpr * h);
    for (var y = 0; y < h; y++) {
      final y0 = y * height ~/ h;
      final y1 = ((y + 1) * height ~/ h).clamp(y0 + 1, height);
      for (var x = 0; x < w; x++) {
        final x0 = x * width ~/ w;
        final x1 = ((x + 1) * width ~/ w).clamp(x0 + 1, width);
        var on = false;
        for (var sy = y0; sy < y1 && !on; sy++) {
          for (var sx = x0; sx < x1 && !on; sx++) {
            on = dot(sx, sy);
          }
        }
        if (on) out[y * bpr + (x >> 3)] |= 0x80 >> (x & 7);
      }
    }
    return ReceiptLogo(width: w, height: h, data: out);
  }

  Map<String, Object> toJson() => {
    'width': width,
    'height': height,
    'data': base64Encode(data),
  };

  static ReceiptLogo? fromJson(Object? j) {
    if (j is! Map) return null;
    try {
      final logo = ReceiptLogo(
        width: j['width'] as int,
        height: j['height'] as int,
        data: base64Decode(j['data'] as String),
      );
      return logo.data.length == logo.bytesPerRow * logo.height ? logo : null;
    } catch (_) {
      return null;
    }
  }
}

/// Who the ticket is from: the business and the branch it was sold in.
///
/// These are demo values until the back office gets a "Datos del negocio"
/// screen; the receipt and the printed ticket read only this.
class BusinessInfo {
  const BusinessInfo({
    required this.tradeName,
    required this.legalName,
    required this.rfc,
    required this.branchAddress,
    required this.branchPhone,
    required this.footer,
    this.design = ReceiptDesign.classic,
    this.qrUrl = '',
    this.logo,
  });

  final String tradeName;
  final String legalName;
  final String rfc;
  final String branchAddress;
  final String branchPhone;

  /// The last line of the ticket.
  final String footer;

  /// How the ticket is laid out (M28).
  final ReceiptDesign design;

  /// Where the ticket's QR code leads; none is printed when empty.
  final String qrUrl;

  final ReceiptLogo? logo;

  bool get showQr => qrUrl.isNotEmpty;

  BusinessInfo copyWith({
    String? tradeName,
    String? legalName,
    String? rfc,
    String? branchAddress,
    String? branchPhone,
    String? footer,
    ReceiptDesign? design,
    String? qrUrl,
    ReceiptLogo? Function()? logo,
  }) => BusinessInfo(
    tradeName: tradeName ?? this.tradeName,
    legalName: legalName ?? this.legalName,
    rfc: rfc ?? this.rfc,
    branchAddress: branchAddress ?? this.branchAddress,
    branchPhone: branchPhone ?? this.branchPhone,
    footer: footer ?? this.footer,
    design: design ?? this.design,
    qrUrl: qrUrl ?? this.qrUrl,
    logo: logo == null ? this.logo : logo(),
  );

  Map<String, Object> toJson() => {
    'tradeName': tradeName,
    'legalName': legalName,
    'rfc': rfc,
    'branchAddress': branchAddress,
    'branchPhone': branchPhone,
    'footer': footer,
    'design': design.wire,
    'qrUrl': qrUrl,
    'logo': ?logo?.toJson(),
  };

  /// Missing fields fall back to empty; a missing trade name or footer to
  /// the demo's.
  static BusinessInfo fromJson(Map<String, dynamic> j) => BusinessInfo(
    tradeName: (j['tradeName'] as String?)?.trim().isNotEmpty == true
        ? j['tradeName'] as String
        : demo.tradeName,
    legalName: j['legalName'] as String? ?? '',
    rfc: j['rfc'] as String? ?? '',
    branchAddress: j['branchAddress'] as String? ?? '',
    branchPhone: j['branchPhone'] as String? ?? '',
    footer: (j['footer'] as String?)?.trim().isNotEmpty == true
        ? j['footer'] as String
        : demo.footer,
    design: ReceiptDesign.parse(j['design'] as String?),
    qrUrl: j['qrUrl'] as String? ?? '',
    logo: ReceiptLogo.fromJson(j['logo']),
  );

  /// The server's ticket settings (M28) as the till prints them; the
  /// server's `address` is the one the ticket shows.
  static BusinessInfo fromServer(Map<String, dynamic> j) => fromJson({
    ...j,
    'branchAddress': j['address'],
    'branchPhone': j['phone'],
  });

  static BusinessInfo? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Lines left empty are not printed (no RFC or phone yet).
  bool get showLegalName => legalName.isNotEmpty && legalName != tradeName;
  bool get showRfc => rfc.isNotEmpty;
  bool get showPhone => branchPhone.isNotEmpty;

  // The bakery's details for the demo (Fernando, 11 Dec 2026). RFC, legal
  // name and phone are not known yet, so they stay off the ticket. The
  // fake-API build (the browser demo shown to anyone) uses a made-up
  // bakery instead, so the client's details are not in it.
  static const demo = bool.fromEnvironment('USE_FAKE_API')
      ? BusinessInfo(
          tradeName: 'Panadería La Espiga',
          legalName: '',
          rfc: '',
          branchAddress: 'Av. Juárez 100, Centro',
          branchPhone: '',
          footer: 'Conserve su ticket para cualquier aclaración',
        )
      : BusinessInfo(
          tradeName: 'Panadería Los Hermanos',
          legalName: '',
          rfc: '',
          branchAddress:
              'Av. Alfredo del Mazo y Norte 4, Niños Héroes I, C.P. 56610, '
              'Valle de Chalco, Estado de México',
          branchPhone: '',
          footer: 'Conserve su ticket para cualquier aclaración',
        );
}

/// Where the till keeps its business details (session value, JSON).
const businessInfoKey = 'business.info';

/// The details the ticket prints. Set at Light setup or in Datos del
/// negocio (M27) and loaded when the till starts; the demo until then.
final businessInfoProvider =
    NotifierProvider<BusinessInfoNotifier, BusinessInfo>(
      BusinessInfoNotifier.new,
    );

class BusinessInfoNotifier extends Notifier<BusinessInfo> {
  @override
  BusinessInfo build() => BusinessInfo.demo;

  void set(BusinessInfo info) => state = info;
}
