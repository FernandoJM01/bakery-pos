import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  });

  final String tradeName;
  final String legalName;
  final String rfc;
  final String branchAddress;
  final String branchPhone;

  /// The last line of the ticket.
  final String footer;

  Map<String, String> toJson() => {
    'tradeName': tradeName,
    'legalName': legalName,
    'rfc': rfc,
    'branchAddress': branchAddress,
    'branchPhone': branchPhone,
    'footer': footer,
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
  );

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
  // name and phone are not known yet, so they stay off the ticket.
  static const demo = BusinessInfo(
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
