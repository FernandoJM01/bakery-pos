import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/api/generated/models/device_enrollment.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../download/presentation/download_screen.dart';
import '../../backoffice/common/admin_ui.dart';

/// The till app's device-owner component and its signing certificate
/// (SHA-256, base64url), as Android checks them when it provisions by QR.
const kioskAdminComponent =
    'mx.bakerypos.bakery_pos/mx.bakerypos.bakery_pos.KioskAdminReceiver';
const tillSigningCertSha256 = 'J_GH1cwwANU_XjcYLPM3Jcrl3bVMEmZq67UrEt3v1aA';

/// Android's provisioning QR: download the app from [server], make it the
/// device owner, join [wifiSsid] if given, and hand the app [server] and
/// the enrollment [code] so it enrolls and locks itself.
String kioskQrPayload({
  required String server,
  required String code,
  String? wifiSsid,
  String? wifiPassword,
}) {
  final ssid = wifiSsid?.trim() ?? '';
  return jsonEncode({
    'android.app.extra.PROVISIONING_DEVICE_ADMIN_COMPONENT_NAME':
        kioskAdminComponent,
    'android.app.extra.PROVISIONING_DEVICE_ADMIN_PACKAGE_DOWNLOAD_LOCATION':
        '$server$latestApkPath',
    'android.app.extra.PROVISIONING_DEVICE_ADMIN_SIGNATURE_CHECKSUM':
        tillSigningCertSha256,
    'android.app.extra.PROVISIONING_LEAVE_ALL_SYSTEM_APPS_ENABLED': true,
    'android.app.extra.PROVISIONING_SKIP_ENCRYPTION': true,
    if (ssid.isNotEmpty) ...{
      'android.app.extra.PROVISIONING_WIFI_SSID': ssid,
      'android.app.extra.PROVISIONING_WIFI_SECURITY_TYPE':
          (wifiPassword ?? '').isEmpty ? 'NONE' : 'WPA',
      if ((wifiPassword ?? '').isNotEmpty)
        'android.app.extra.PROVISIONING_WIFI_PASSWORD': wifiPassword,
    },
    'android.app.extra.PROVISIONING_ADMIN_EXTRAS_BUNDLE': {
      'serverUrl': server,
      'enrollmentCode': code,
    },
  });
}

/// Shows the kiosk QR for a new till. The Wi-Fi details only go into the QR;
/// nothing here is saved.
class KioskQrDialog extends StatefulWidget {
  const KioskQrDialog({super.key, required this.enrollment, this.origin});

  final DeviceEnrollment enrollment;

  /// The server's address; the browser's own by default.
  final String? origin;

  @override
  State<KioskQrDialog> createState() => _KioskQrDialogState();
}

class _KioskQrDialogState extends State<KioskQrDialog> {
  late final TextEditingController _server;
  final _ssid = TextEditingController();
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    final u = Uri.base;
    _server = TextEditingController(
      text:
          widget.origin ??
          (u.scheme == 'http' || u.scheme == 'https' ? u.origin : ''),
    );
  }

  @override
  void dispose() {
    _server.dispose();
    _ssid.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final e = widget.enrollment;
    final payload = kioskQrPayload(
      server: _server.text.trim().replaceAll(RegExp(r'/+$'), ''),
      code: e.enrollmentCode,
      wifiSsid: _ssid.text,
      wifiPassword: _password.text,
    );
    final steps = [
      l10n.kioskQrStep1,
      l10n.kioskQrStep2,
      l10n.kioskQrStep3,
      l10n.kioskQrStep4,
    ];
    return AlertDialog(
      title: Text(l10n.kioskQrTitle(e.device.name)),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 260,
                child: Column(
                  children: [
                    QrImageView(
                      key: const Key('kiosk-qr'),
                      data: payload,
                      size: 260,
                      backgroundColor: Colors.white,
                    ),
                    Text(
                      l10n.kioskQrExpires(formatAdminTime(e.expiresAt)),
                      style: const TextStyle(color: BoColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.paddingLarge),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, step) in steps.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: (i + 1).toString(),
                                style: const TextStyle(
                                  color: BoColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const TextSpan(text: '   '),
                              TextSpan(text: step),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: AppDimensions.paddingSmall),
                    Text(
                      l10n.kioskQrWarning,
                      style: const TextStyle(color: BoColors.warning),
                    ),
                    const SizedBox(height: AppDimensions.paddingMedium),
                    TextField(
                      key: const Key('kiosk-wifi-ssid'),
                      controller: _ssid,
                      decoration: InputDecoration(labelText: l10n.kioskQrWifi),
                      onChanged: (_) => setState(() {}),
                    ),
                    TextField(
                      key: const Key('kiosk-wifi-password'),
                      controller: _password,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.kioskQrWifiPassword,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    TextField(
                      key: const Key('kiosk-server'),
                      controller: _server,
                      decoration: InputDecoration(
                        labelText: l10n.kioskQrServer,
                        helperText: l10n.kioskQrServerHint,
                        helperMaxLines: 3,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          key: const Key('kiosk-qr-done'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.deviceCodeDone),
        ),
      ],
    );
  }
}
