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

  // Demo data, not a real business (Fernando, 11 Dec 2026).
  static const demo = BusinessInfo(
    tradeName: 'Panadería Demo',
    legalName: 'Panadería Demo S.A. de C.V.',
    rfc: 'PDE240101AB1',
    branchAddress: 'Av. Principal 123, Col. Centro, C.P. 00000',
    branchPhone: '55 0000 0000',
    footer: 'Conserve su ticket para cualquier aclaración',
  );
}

final businessInfoProvider = Provider<BusinessInfo>((_) => BusinessInfo.demo);
