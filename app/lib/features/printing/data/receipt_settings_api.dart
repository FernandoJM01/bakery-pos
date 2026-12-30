import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../domain/business_info.dart';

/// One branch's ticket (M28): its address and phone, and what it prints
/// differently from the company. A null name or footer is the company's;
/// with [ownStyle] the design, QR and logo are the branch's own.
class BranchTicket {
  const BranchTicket({
    required this.branchId,
    required this.name,
    required this.address,
    required this.phone,
    required this.tradeName,
    required this.footer,
    required this.ownStyle,
    required this.design,
    required this.qrUrl,
    required this.logo,
    required this.company,
  });

  final String branchId;
  final String name;
  final String address;
  final String phone;
  final String? tradeName;
  final String? footer;
  final bool ownStyle;
  final ReceiptDesign design;
  final String qrUrl;
  final ReceiptLogo? logo;

  /// The company's ticket, which the branch takes the rest from.
  final BusinessInfo company;

  static BranchTicket fromJson(Map<String, dynamic> j) => BranchTicket(
    branchId: j['branchId'] as String,
    name: j['name'] as String? ?? '',
    address: j['address'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    tradeName: j['tradeName'] as String?,
    footer: j['footer'] as String?,
    ownStyle: j['ownStyle'] == true,
    design: ReceiptDesign.parse(j['design'] as String?),
    qrUrl: j['qrUrl'] as String? ?? '',
    logo: ReceiptLogo.fromJson(j['logo']),
    company: BusinessInfo.fromServer(
      Map<String, dynamic>.from(j['company'] as Map),
    ),
  );
}

/// The ticket settings on the server (M28): the back office edits them,
/// the tills fetch them when they sync.
class ReceiptSettingsApi {
  ReceiptSettingsApi(this._dio);
  final Dio _dio;

  static const _path = '/v1/receipt/settings';

  /// The settings and when they were saved (null before the first save).
  Future<(BusinessInfo, String?)> fetchAdmin() async {
    final r = await _dio.get<Map<String, dynamic>>('$_path/admin');
    return (BusinessInfo.fromServer(r.data!), r.data!['updatedAt'] as String?);
  }

  /// Saves them; the logo is sent only when [logoChanged], so an unchanged
  /// one isn't uploaded again.
  Future<void> save(BusinessInfo b, {required bool logoChanged}) =>
      _dio.put<Map<String, dynamic>>(
        _path,
        data: {
          'design': b.design.wire,
          'tradeName': b.tradeName,
          'legalName': b.legalName,
          'rfc': b.rfc,
          'address': b.branchAddress,
          'phone': b.branchPhone,
          'footer': b.footer,
          'qrUrl': b.qrUrl,
          if (logoChanged) 'logo': b.logo?.toJson(),
        },
      );

  /// For a till: the settings if they changed since [since], else null.
  /// Settings never saved are null too: the till keeps what it has.
  Future<(BusinessInfo, String)?> fetchForTill(String? since) async {
    final r = await _dio.get<Map<String, dynamic>>(
      _path,
      queryParameters: {'since': ?since},
    );
    final at = r.data?['updatedAt'] as String?;
    if (r.statusCode == 204 || r.data == null || at == null) return null;
    return (BusinessInfo.fromServer(r.data!), at);
  }

  /// The branches this person may set the ticket of (all for the owner).
  Future<List<(String, String)>> branches() async {
    final r = await _dio.get<List<dynamic>>('/v1/branches');
    return [
      for (final b in r.data ?? const [])
        if ((b as Map)['isActive'] != false)
          (b['id'] as String, b['name'] as String? ?? ''),
    ];
  }

  Future<BranchTicket> fetchBranch(String branchId) async {
    final r = await _dio.get<Map<String, dynamic>>(
      '/v1/receipt/branches/$branchId',
    );
    return BranchTicket.fromJson(r.data!);
  }

  /// Saves a branch's ticket; its logo is sent only when [logoChanged].
  Future<void> saveBranch(
    String branchId, {
    required String address,
    required String phone,
    required String? tradeName,
    required String? footer,
    required bool ownStyle,
    required BusinessInfo style,
    required bool logoChanged,
  }) => _dio.put<Map<String, dynamic>>(
    '/v1/receipt/branches/$branchId',
    data: {
      'address': address,
      'phone': phone,
      'tradeName': tradeName,
      'footer': footer,
      'ownStyle': ownStyle,
      'design': style.design.wire,
      'qrUrl': style.qrUrl,
      if (logoChanged) 'logo': style.logo?.toJson(),
    },
  );
}

final receiptSettingsApiProvider = Provider<ReceiptSettingsApi>(
  (ref) => ReceiptSettingsApi(ref.watch(dioProvider)),
);
