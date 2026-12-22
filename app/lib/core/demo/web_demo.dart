import 'dart:convert';

import 'package:dio/dio.dart';

import '../api/fake/fake_api_interceptor.dart';
import '../api/generated/models/device_activate_request.dart';
import '../api/generated/rest_client.dart';
import '../edition/edition.dart';
import '../storage/secure_storage.dart';

/// Address shown for the made-up server of the browser demo. Nothing is
/// ever sent to it: the fake API answers every request inside the app.
const webDemoServerUrl = 'https://demo.local';

/// Browser demo (`tool/build_web_demo.sh`): every visit starts as a till
/// already enrolled with the fake server, straight on the PIN screen, so a
/// visitor never sees setup screens or needs a code.
Future<void> prepareWebDemo(SecureStorageService storage) async {
  await storage.clearAll();
  final dio = Dio(BaseOptions(baseUrl: webDemoServerUrl))
    ..interceptors.add(FakeApiInterceptor());
  final response = await RestClient(dio).devices.activateDevice(
    body: const DeviceActivateRequest(
      enrollmentCode: 'DEMO2345',
      appVersion: '1.0.0',
    ),
  );
  await storage.saveEdition(Edition.connected.name);
  await storage.saveServerUrl(webDemoServerUrl);
  await storage.saveEnrolledDevice(
    deviceToken: response.deviceToken,
    deviceJson: jsonEncode(response.device.toJson()),
    branchJson: jsonEncode(response.branch.toJson()),
  );
}
