import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/features/backoffice/auth/data/backoffice_auth_service.dart';
import 'package:bakery_pos/features/backoffice/auth/presentation/backoffice_login_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/main_backoffice.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// The fake back office's demo password (lib/core/api/fake), not a real one.
const _demoPassword = 'Admin123456!';

void main() {
  late FakeApiInterceptor fake;
  late Dio dio;

  setUp(() {
    fake = FakeApiInterceptor();
    dio = Dio()..interceptors.add(fake);
  });

  /// A fresh service on the same "browser", as after a page reload.
  BackofficeAuthService newPage({
    Duration idleLimit = const Duration(minutes: 30),
  }) {
    final s = BackofficeAuthService(
      restClient: RestClient(dio),
      dio: dio,
      cookieSession: true,
      idleLimit: idleLimit,
    );
    addTearDown(s.dispose);
    return s;
  }

  group('session kept in the cookie', () {
    test(
      'a reload finds the session again; the token never reaches the page',
      () async {
        final first = newPage();
        final session = await first.login('admin@panaderia.com', _demoPassword);
        expect(session.refreshToken, isEmpty);
        expect(session.remember, isFalse);

        final reloaded = newPage();
        expect(reloaded.isAuthenticated, isFalse);
        expect(await reloaded.restore(), isTrue);
        expect(reloaded.isAuthenticated, isTrue);
        expect(reloaded.currentSession!.staff.displayName, 'Fernando');
        expect(fake.webRefreshes, 1);
      },
    );

    test('with no session in the browser a reload shows the sign-in', () async {
      final page = newPage();
      expect(await page.restore(), isFalse);
      expect(page.isAuthenticated, isFalse);
      expect(page.isRestoring, isFalse);
    });

    test('signing out ends it for the next reload too', () async {
      final page = newPage();
      await page.login('admin@panaderia.com', _demoPassword);
      await page.logout();
      expect(page.lastSignOut, BackofficeSignOutReason.user);
      expect(fake.webSession, isNull);
      expect(await newPage().restore(), isFalse);
    });

    test('"Mantener sesión iniciada" is sent and kept', () async {
      final page = newPage();
      final s = await page.login(
        'admin@panaderia.com',
        _demoPassword,
        remember: true,
      );
      expect(s.remember, isTrue);
      final reloaded = newPage();
      await reloaded.restore();
      expect(reloaded.currentSession!.remember, isTrue);
    });

    test('an expired access token is renewed from the cookie', () async {
      final page = newPage();
      await page.login('admin@panaderia.com', _demoPassword);
      expect(await page.silentRefresh(), 'fake-refreshed-jwt');
      expect(page.isAuthenticated, isTrue);

      fake.rejectRefresh = true;
      expect(await page.silentRefresh(), isNull);
      expect(page.isAuthenticated, isFalse);
      expect(page.lastSignOut, BackofficeSignOutReason.expired);
    });
  });

  group('inactivity', () {
    test(
      'without "Mantener sesión iniciada" no use for the limit signs out',
      () async {
        final page = newPage(idleLimit: const Duration(milliseconds: 60));
        await page.login('admin@panaderia.com', _demoPassword);
        await Future<void>.delayed(const Duration(milliseconds: 120));
        expect(page.isAuthenticated, isFalse);
        expect(page.lastSignOut, BackofficeSignOutReason.idle);
        expect(fake.webSession, isNull);
      },
    );

    test('use restarts the count', () async {
      final page = newPage(idleLimit: const Duration(milliseconds: 150));
      await page.login('admin@panaderia.com', _demoPassword);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      page.noteActivity(force: true);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(page.isAuthenticated, isTrue);
    });

    test('a remembered session is not signed out for inactivity', () async {
      final page = newPage(idleLimit: const Duration(milliseconds: 60));
      await page.login('admin@panaderia.com', _demoPassword, remember: true);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(page.isAuthenticated, isTrue);
    });
  });

  group('screens', () {
    Widget app(BackofficeAuthService auth, Widget home) => ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(dio),
        restClientProvider.overrideWithValue(RestClient(dio)),
        backofficeAuthServiceProvider.overrideWithValue(auth),
      ],
      child: home,
    );

    Widget localized(Widget child) => MaterialApp(
      locale: const Locale('es', 'MX'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

    testWidgets(
      'the sign-in sends the checkbox and says why the last session ended',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = newPage();
        auth.lastSignOut = BackofficeSignOutReason.idle;
        await tester.pumpWidget(
          app(auth, localized(const BackofficeLoginScreen())),
        );
        expect(
          find.text(
            'Cerramos tu sesión tras 30 minutos sin actividad. Vuelve a entrar.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('backoffice-remember-me')));
        await tester.enterText(
          find.byKey(const Key('backoffice-email-input')),
          'admin@panaderia.com',
        );
        await tester.enterText(
          find.byKey(const Key('backoffice-password-input')),
          _demoPassword,
        );
        await tester.tap(find.byKey(const Key('backoffice-login-button')));
        await tester.pumpAndSettle();
        expect(auth.isAuthenticated, isTrue);
        expect(auth.currentSession!.remember, isTrue);
        expect(fake.webSession!['remember'], isTrue);
        auth.clearLocalSession(); // stops its timers before the test ends
      },
    );

    testWidgets('a reload opens the back office signed in, not the sign-in', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // Signed in earlier, in another page load (real async: Dio).
      await tester.runAsync(
        () => newPage().login('admin@panaderia.com', _demoPassword),
      );

      final reloaded = newPage();
      await tester.pumpWidget(app(reloaded, const BackofficeAppRoot()));
      expect(find.byKey(const Key('backoffice-restoring')), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('backoffice-restoring')), findsNothing);
      expect(find.byType(BackofficeLoginScreen), findsNothing);
      expect(reloaded.isAuthenticated, isTrue);
      reloaded.clearLocalSession();
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    });

    testWidgets('without a saved session the reload shows the sign-in', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app(newPage(), const BackofficeAppRoot()));
      await tester.pumpAndSettle();
      expect(find.byType(BackofficeLoginScreen), findsOneWidget);
    });
  });
}
