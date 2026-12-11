import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/features/backoffice/common/admin_views.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps a back-office screen against the in-memory fake API at 1280x800.
Future<FakeApiInterceptor> pumpAdminScreen(
  WidgetTester tester,
  Widget screen, {
  void Function(FakeApiInterceptor api)? setup,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final fakeApi = FakeApiInterceptor();
  setup?.call(fakeApi);
  final dio = Dio()..interceptors.add(fakeApi);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // Screen tests read the tables; admin_views_test covers the cards.
        adminViewStoreProvider.overrideWithValue(
          MemoryAdminViewStore({
            for (final section in ['branches', 'staff', 'devices', 'catalog'])
              'bo_view_$section': 'table',
          }),
        ),
        dioProvider.overrideWithValue(dio),
        restClientProvider.overrideWithValue(RestClient(dio)),
      ],
      child: MaterialApp(
        locale: const Locale('es', 'MX'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return fakeApi;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
