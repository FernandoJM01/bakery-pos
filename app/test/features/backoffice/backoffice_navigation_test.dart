import 'package:bakery_pos/app.dart';
import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/features/backoffice/auth/data/backoffice_auth_service.dart';
import 'package:bakery_pos/features/backoffice/auth/presentation/backoffice_login_screen.dart';
import 'package:bakery_pos/features/backoffice/shell/presentation/backoffice_shell.dart';
import 'package:bakery_pos/features/branches/presentation/branches_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backoffice Navigation and Permissions', () {
    late FakeApiInterceptor fakeApi;
    late Dio dio;
    late RestClient restClient;
    late BackofficeAuthService authService;

    setUp(() {
      fakeApi = FakeApiInterceptor();
      // The panel tour (M31) is already seen here.
      fakeApi.fakeTutorials['web.welcome'] = '2026-12-22T12:00:00Z';
      dio = Dio();
      dio.interceptors.add(fakeApi);
      restClient = RestClient(dio);
      authService = BackofficeAuthService(restClient: restClient, dio: dio);
      addTearDown(() => authService.dispose());
    });

    void desktop(WidgetTester tester, [Size size = const Size(1280, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Widget createTestApp() {
      return ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          restClientProvider.overrideWithValue(restClient),
          backofficeAuthServiceProvider.overrideWithValue(authService),
        ],
        child: BakeryPosApp(
          mode: AppMode.backoffice,
          refreshListenable: authService,
          hasSession: () => authService.isAuthenticated,
          getPermissions: () =>
              authService.currentSession?.permissions ?? const [],
          backofficeLoginBuilder: (context) => const BackofficeLoginScreen(),
          backofficeShellBuilder: (context, state, child) =>
              BackofficeShell(child: child),
          backofficeSectionBuilder: (context, route) {
            if (route == AppRoutes.backofficeBranches) {
              return const BranchesScreen();
            }
            return BackofficeSectionPlaceholder.forRoute(route);
          },
        ),
      );
    }

    testWidgets('unauthenticated user is redirected to login', (tester) async {
      desktop(tester);
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(BackofficeLoginScreen), findsOneWidget);
      expect(find.byKey(const Key('backoffice-email-input')), findsOneWidget);
    });

    testWidgets('owner sees every navigation section', (tester) async {
      await tester.runAsync(
        () => authService.login('owner@panaderia.com', 'Admin123456!'),
      );
      authService.cancelSilentRefreshTimer();

      desktop(tester);
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(BackofficeShell), findsOneWidget);
      expect(find.text('Fernando'), findsOneWidget);
      expect(find.text('Dueño'), findsOneWidget);

      final navRail = find.byKey(const Key('backoffice-nav-rail'));
      expect(
        find.descendant(of: navRail, matching: find.text('Sucursales')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navRail, matching: find.text('Personal')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navRail, matching: find.text('Dispositivos')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navRail, matching: find.text('Auditoría')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navRail, matching: find.text('Sincronización')),
        findsOneWidget,
      );
    });

    testWidgets('manager only sees permitted sections', (tester) async {
      // manager@panaderia.com has: devices.manage, branches.manage, sale.create
      // but NOT staff.manage and NOT audit.view
      await tester.runAsync(
        () => authService.login('manager@panaderia.com', 'Admin123456!'),
      );
      authService.cancelSilentRefreshTimer();

      desktop(tester);
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(BackofficeShell), findsOneWidget);
      expect(find.text('Carlos'), findsOneWidget);
      expect(find.text('Gerente de sucursal'), findsOneWidget);

      final navRail = find.byKey(const Key('backoffice-nav-rail'));
      expect(
        find.descendant(of: navRail, matching: find.text('Sucursales')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navRail, matching: find.text('Dispositivos')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navRail, matching: find.text('Personal')),
        findsNothing,
      );
      expect(
        find.descendant(of: navRail, matching: find.text('Auditoría')),
        findsNothing,
      );
      expect(
        find.descendant(of: navRail, matching: find.text('Sincronización')),
        findsNothing,
      );
    });

    testWidgets('logout button logs user out and redirects to login', (
      tester,
    ) async {
      await tester.runAsync(
        () => authService.login('owner@panaderia.com', 'Admin123456!'),
      );
      authService.cancelSilentRefreshTimer();

      desktop(tester);
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.byType(BackofficeShell), findsOneWidget);

      await tester.tap(find.byKey(const Key('backoffice-logout-button')));
      await tester.pumpAndSettle();

      expect(find.byType(BackofficeLoginScreen), findsOneWidget);
      expect(authService.isAuthenticated, isFalse);
    });

    testWidgets(
      'expired access token with refused refresh lands on login screen',
      (tester) async {
        await tester.runAsync(
          () => authService.login('owner@panaderia.com', 'Admin123456!'),
        );
        authService.cancelSilentRefreshTimer();

        desktop(tester);
        await tester.pumpWidget(createTestApp());
        await tester.pumpAndSettle();

        expect(find.byType(BackofficeShell), findsOneWidget);

        // Access token expires, and refresh is refused with 401
        fakeApi.expireAccessToken = true;
        fakeApi.rejectRefresh = true;

        await tester.runAsync(() async {
          try {
            await dio.get<dynamic>('/v1/branches');
          } catch (_) {}
        });

        await tester.pumpAndSettle();

        expect(find.byType(BackofficeLoginScreen), findsOneWidget);
        expect(authService.isAuthenticated, isFalse);
      },
    );

    testWidgets('on a tablet standing up the sections open from a menu', (
      tester,
    ) async {
      await tester.runAsync(
        () => authService.login('owner@panaderia.com', 'Admin123456!'),
      );
      authService.cancelSilentRefreshTimer();
      desktop(tester, const Size(700, 1000));
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('backoffice-nav-rail')), findsNothing);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      final navRail = find.byKey(const Key('backoffice-nav-rail'));
      expect(
        find.descendant(of: navRail, matching: find.text('Personal')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: navRail, matching: find.text('Personal')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('backoffice-nav-rail')), findsNothing);
    });

    testWidgets('on a phone the main sections sit in a bar at the bottom and '
        'the rest under Más', (tester) async {
      await tester.runAsync(
        () => authService.login('owner@panaderia.com', 'Admin123456!'),
      );
      authService.cancelSilentRefreshTimer();
      desktop(tester, const Size(390, 844));
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backoffice-nav-rail')), findsNothing);
      expect(find.byKey(const Key('backoffice-bottom-bar')), findsOneWidget);
      final bar = find.byKey(const Key('backoffice-bottom-bar'));
      for (final label in ['Reportes', 'Ventas', 'Más']) {
        expect(
          find.descendant(of: bar, matching: find.text(label)),
          findsOneWidget,
        );
      }

      await tester.tap(find.byKey(const Key('bottom-more')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('backoffice-more-sheet')), findsOneWidget);
      await tester.tap(find.byKey(const Key('more-/backoffice/staff')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backoffice-more-sheet')), findsNothing);
      final top = find.byKey(const Key('backoffice-phone-bar'));
      expect(
        find.descendant(of: top, matching: find.text('Personal')),
        findsOneWidget,
      );
    });
  });
}
