import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final page = Uri.parse('http://localhost:8090/#/backoffice/login');

  test('the web back office talks to the server it was loaded from', () {
    expect(
      backofficeApiBaseUrl(isWeb: true, pageUri: page, hasDefine: false),
      'http://localhost:8090',
    );
    expect(
      backofficeApiBaseUrl(
        isWeb: true,
        pageUri: Uri.parse('https://panaderia.tail.ts.net/'),
        hasDefine: false,
      ),
      'https://panaderia.tail.ts.net',
    );
  });

  test('an explicit API_BASE_URL or a non-web build keeps the default', () {
    expect(
      backofficeApiBaseUrl(isWeb: true, pageUri: page, hasDefine: true),
      defaultApiBaseUrl,
    );
    expect(
      backofficeApiBaseUrl(isWeb: false, pageUri: page, hasDefine: false),
      defaultApiBaseUrl,
    );
  });
}
