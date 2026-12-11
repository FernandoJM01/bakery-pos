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

final businessInfoProvider = Provider<BusinessInfo>((_) => BusinessInfo.demo);
