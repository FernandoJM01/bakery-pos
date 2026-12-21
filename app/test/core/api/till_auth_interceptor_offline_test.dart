import 'package:bakery_pos/core/api/till_auth_interceptor.dart';
import 'package:bakery_pos/core/sync/pending_report.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> sent;
  late List<Object?> pending;
  late Dio dio;

  setUp(() {
    sent = [];
    pending = [];
    dio = Dio(BaseOptions(baseUrl: 'http://till.test'));
    dio.interceptors
      ..add(
        TillAuthInterceptor(
          dio: dio,
          getAccessToken: () => null,
          isSessionOffline: () => true,
        ),
      )
      ..add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            sent.add(o.path);
            pending.add(o.headers['X-Pending-Records']);
            h.resolve(Response(requestOptions: o, statusCode: 200, data: {}));
          },
        ),
      );
  });

  test('M28: an offline session still syncs on the device token, with no '
      'PIN', () async {
    for (final path in [
      '/v1/sync/push',
      '/v1/sync/catalog?since=0&limit=500',
      '/v1/stock/lots',
      '/v1/orders/tickets',
      '/v1/oven/board',
      '/v1/receipt/settings?since=x',
      '/v1/devices/me/staff',
    ]) {
      await dio.get<Object>(path);
    }
    expect(sent, hasLength(7));
  });

  test('cashier-only routes still wait for an online session', () async {
    await expectLater(
      dio.get<Object>('/v1/sales/lookup?folio=1'),
      throwsA(isA<DioException>()),
    );
    expect(sent, isEmpty);
  });

  test('M29: device requests say how many records are still to send', () async {
    addTearDown(() => PendingReport.count = null);
    PendingReport.count = null;
    await dio.get<Object>('/v1/sync/catalog?since=0');
    PendingReport.count = 14;
    await dio.get<Object>('/v1/sync/catalog?since=0');
    expect(pending, [null, '14']);
  });
}
