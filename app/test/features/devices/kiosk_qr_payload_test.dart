import 'dart:convert';

import 'package:bakery_pos/features/devices/presentation/kiosk_qr_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("the kiosk QR follows Android's provisioning format", () {
    final p = jsonDecode(
      kioskQrPayload(
        server: 'http://192.168.1.50:8090',
        code: 'K7M2XQ9P',
        wifiSsid: 'Panaderia',
        wifiPassword: 'secreto',
      ),
    ) as Map<String, dynamic>;
    expect(
      p['android.app.extra.PROVISIONING_DEVICE_ADMIN_COMPONENT_NAME'],
      'mx.bakerypos.bakery_pos/mx.bakerypos.bakery_pos.KioskAdminReceiver',
    );
    expect(
      p['android.app.extra.PROVISIONING_DEVICE_ADMIN_PACKAGE_DOWNLOAD_LOCATION'],
      'http://192.168.1.50:8090/v1/app-update/latest/caja.apk',
    );
    expect(
      p['android.app.extra.PROVISIONING_DEVICE_ADMIN_SIGNATURE_CHECKSUM'],
      tillSigningCertSha256,
    );
    expect(p['android.app.extra.PROVISIONING_WIFI_SSID'], 'Panaderia');
    expect(p['android.app.extra.PROVISIONING_WIFI_SECURITY_TYPE'], 'WPA');
    expect(p['android.app.extra.PROVISIONING_ADMIN_EXTRAS_BUNDLE'], {
      'serverUrl': 'http://192.168.1.50:8090',
      'enrollmentCode': 'K7M2XQ9P',
    });
  });

  test('without Wi-Fi details the QR leaves the network to the tablet', () {
    final p = jsonDecode(
      kioskQrPayload(server: 'https://pos', code: 'ABCDEFGH'),
    ) as Map<String, dynamic>;
    expect(p.containsKey('android.app.extra.PROVISIONING_WIFI_SSID'), isFalse);
  });
}
