import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';

import '../../app.dart';
import '../../features/backoffice/shell/presentation/backoffice_shell.dart';
import '../../features/branches/presentation/branches_screen.dart';
import '../../features/download/presentation/download_screen.dart';
import '../../features/enrollment/presentation/enrollment_screen.dart';
import '../edition/edition.dart';
import '../../features/settings/presentation/appearance_settings_screen.dart';
import '../storage/secure_storage.dart';

class AppRoutes {
  static const String tillEnrollment = '/enrollment';
  static const String tillSetup = '/setup';
  static const String tillLogin = '/login';
  static const String tillHome = '/till';
  static const String tillSales = '/till/ventas';
  static const String tillCash = '/till/caja';
  static const String tillProduction = '/till/produccion';
  static const String tillOrders = '/till/pedidos';
  static const String tillOven = '/till/horno';
  static const String tillReports = '/till/reportes';

  /// Reportes for the owner and managers on a connected tablet.
  static const String tillInsights = '/till/informes';
  static const String tillSettings = '/till/ajustes';
  static const String tillAdmin = '/till/administrar';

  /// The free download page for the till app (no sign-in).
  static const String download = '/descargar';
  static const String backofficeLogin = '/backoffice/login';
  static const String backofficeDashboard = '/backoffice/dashboard';
  static const String backofficeBranches = '/backoffice/branches';
  static const String backofficeStaff = '/backoffice/staff';
  static const String backofficeDevices = '/backoffice/devices';
  static const String backofficeAudit = '/backoffice/audit';
  static const String backofficeCatalog = '/backoffice/catalog';
  static const String backofficeSync = '/backoffice/sync';
  static const String backofficeSales = '/backoffice/sales';
  static const String backofficeShifts = '/backoffice/shifts';
  static const String backofficeStock = '/backoffice/stock';
  static const String backofficeDayOld = '/backoffice/day-old';
  static const String backofficeOven = '/backoffice/oven';
  static const String backofficeOrders = '/backoffice/orders';
  static const String backofficeReports = '/backoffice/reports';
  static const String backofficeReceipt = '/backoffice/ticket';

  /// Administración › Caja: what a cashier may do without a PIN (30 Dec
  /// 2026).
  static const String backofficeCash = '/backoffice/cash';
}

const tillSectionRoutes = [
  AppRoutes.tillSales,
  AppRoutes.tillCash,
  AppRoutes.tillProduction,
  AppRoutes.tillOrders,
  AppRoutes.tillOven,
  AppRoutes.tillReports,
  AppRoutes.tillInsights,
  AppRoutes.tillAdmin,
];

const backofficeSectionRoutes = [
  AppRoutes.backofficeBranches,
  AppRoutes.backofficeCatalog,
  AppRoutes.backofficeStaff,
  AppRoutes.backofficeDevices,
  AppRoutes.backofficeAudit,
  AppRoutes.backofficeSync,
  AppRoutes.backofficeReceipt,
  AppRoutes.backofficeCash,
  AppRoutes.backofficeSales,
  AppRoutes.backofficeShifts,
  AppRoutes.backofficeStock,
  AppRoutes.backofficeDayOld,
  AppRoutes.backofficeOven,
  AppRoutes.backofficeOrders,
  AppRoutes.backofficeReports,
];

List<String> getPermittedTillRoutes(
  List<String> permissions, [
  EditionCapabilities capabilities = EditionCapabilities.connected,
]) {
  final permitted = <String>[];
  if (permissions.contains('sale.create')) {
    permitted.add(AppRoutes.tillSales);
  }
  if (permissions.contains('cash.open_shift')) {
    permitted.add(AppRoutes.tillCash);
  }
  if (capabilities.production &&
      permissions.contains('stock.production_entry')) {
    permitted.add(AppRoutes.tillProduction);
  }
  if (capabilities.orders && permissions.contains('orders.pickup')) {
    permitted.add(AppRoutes.tillOrders);
  }
  if (capabilities.oven &&
      (permissions.contains('oven.intake_pickup') ||
          permissions.contains('oven.board'))) {
    permitted.add(AppRoutes.tillOven);
  }
  if (permissions.contains('sale.create') ||
      permissions.contains('reports.branch')) {
    permitted.add(AppRoutes.tillReports);
  }
  // Connected tablet: the server's reports for the owner and managers.
  // Light has them in Administrar.
  if (!capabilities.localAdmin && permissions.contains('reports.branch')) {
    permitted.add(AppRoutes.tillInsights);
  }
  // Light (M27): the owner manages the tablet from the tablet.
  if (capabilities.localAdmin &&
      (permissions.contains('staff.manage') ||
          permissions.contains('catalog.manage') ||
          permissions.contains('reports.branch'))) {
    permitted.add(AppRoutes.tillAdmin);
  }
  return permitted;
}

List<String> getPermittedBackofficeRoutes(List<String> permissions) {
  final permitted = <String>[];
  // Reportes first: where the owner and managers land after signing in.
  if (permissions.contains('reports.branch')) {
    permitted.add(AppRoutes.backofficeReports);
    permitted.add(AppRoutes.backofficeSales);
    permitted.add(AppRoutes.backofficeShifts);
    permitted.add(AppRoutes.backofficeStock);
  }
  if (permissions.contains('branches.manage')) {
    permitted.add(AppRoutes.backofficeBranches);
  }
  if (permissions.contains('catalog.manage')) {
    permitted.add(AppRoutes.backofficeDayOld);
    permitted.add(AppRoutes.backofficeOven);
    permitted.add(AppRoutes.backofficeCatalog);
  }
  if (permissions.contains('staff.manage')) {
    permitted.add(AppRoutes.backofficeStaff);
  }
  if (permissions.contains('devices.manage')) {
    permitted.add(AppRoutes.backofficeDevices);
  }
  if (permissions.contains('audit.view')) {
    permitted.add(AppRoutes.backofficeAudit);
  }
  if (permissions.contains('settings.manage')) {
    permitted.add(AppRoutes.backofficeSync);
    permitted.add(AppRoutes.backofficeCash);
  }
  if (permissions.contains('settings.manage') ||
      permissions.contains('branches.ticket')) {
    permitted.add(AppRoutes.backofficeReceipt);
  }
  if (permissions.contains('orders.manage')) {
    permitted.add(AppRoutes.backofficeOrders);
  }
  return permitted;
}

typedef TillShellBuilder = Widget Function(
  BuildContext context,
  GoRouterState state,
  Widget child,
);

typedef TillSectionBuilder = Widget Function(
  BuildContext context,
  String route,
);

typedef BackofficeShellBuilder = Widget Function(
  BuildContext context,
  GoRouterState state,
  Widget child,
);

typedef BackofficeSectionBuilder = Widget Function(
  BuildContext context,
  String route,
);

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createAppRouter(
  AppMode mode, {
  SecureStorageService? secureStorage,
  Listenable? refreshListenable,
  bool Function()? hasSession,
  List<String> Function()? getPermissions,
  EditionCapabilities Function()? getCapabilities,
  WidgetBuilder? tillSetupBuilder,
  WidgetBuilder? tillLoginBuilder,
  WidgetBuilder? tillHomeBuilder,
  TillShellBuilder? tillShellBuilder,
  TillSectionBuilder? tillSectionBuilder,
  WidgetBuilder? backofficeLoginBuilder,
  BackofficeShellBuilder? backofficeShellBuilder,
  BackofficeSectionBuilder? backofficeSectionBuilder,
}) {
  final initialLocation = mode == AppMode.till
      ? AppRoutes.tillLogin
      : AppRoutes.backofficeLogin;

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) async {
      // An address no screen has ("/", an old bookmark, a section that was
      // removed): the app's start, not "Page Not Found".
      final path = state.uri.path;
      final known = mode == AppMode.till
          ? path == AppRoutes.tillEnrollment ||
                path == AppRoutes.tillSetup ||
                path == AppRoutes.tillLogin ||
                path == AppRoutes.tillHome ||
                path == AppRoutes.tillSettings ||
                tillSectionRoutes.contains(path)
          : path == AppRoutes.download ||
                path == AppRoutes.backofficeLogin ||
                path == AppRoutes.backofficeDashboard ||
                backofficeSectionRoutes.contains(path);
      if (!known) {
        return mode == AppMode.till
            ? AppRoutes.tillHome
            : AppRoutes.backofficeDashboard;
      }

      if (mode == AppMode.till) {
        final storage =
            secureStorage ??
            SecureStorageService(
              const FlutterSecureStorage(aOptions: AndroidOptions()),
            );
        final token = await storage.getDeviceToken();
        final hasToken = token != null && token.isNotEmpty;
        // The Light setup (M27) is part of enrolling: no token yet.
        final isEnrollment =
            state.matchedLocation == AppRoutes.tillEnrollment ||
            state.matchedLocation == AppRoutes.tillSetup;
        final isLogin = state.matchedLocation == AppRoutes.tillLogin;

        if (!hasToken && !isEnrollment) {
          return AppRoutes.tillEnrollment;
        }
        if (hasToken && isEnrollment) {
          return AppRoutes.tillLogin;
        }
        if (hasToken &&
            hasSession != null &&
            !hasSession() &&
            !isLogin &&
            !isEnrollment) {
          return AppRoutes.tillLogin;
        }

        if (hasToken && (hasSession == null || hasSession())) {
          if (getPermissions != null) {
            final permissions = getPermissions();
            final permittedRoutes = getPermittedTillRoutes(
              permissions,
              getCapabilities?.call() ?? EditionCapabilities.connected,
            );

            if (state.matchedLocation == AppRoutes.tillHome) {
              if (permittedRoutes.isNotEmpty) {
                return permittedRoutes.first;
              }
            } else if (tillSectionRoutes.contains(state.matchedLocation)) {
              if (!permittedRoutes.contains(state.matchedLocation)) {
                return permittedRoutes.isNotEmpty
                    ? permittedRoutes.first
                    : AppRoutes.tillHome;
              }
            }
          }
        }
      }

      if (mode == AppMode.backoffice) {
        // Anyone may open the download page, signed in or not.
        if (path == AppRoutes.download) return null;
        final isLogin = state.matchedLocation == AppRoutes.backofficeLogin;
        if (hasSession != null) {
          final sessionActive = hasSession();
          if (!sessionActive && !isLogin) {
            return AppRoutes.backofficeLogin;
          }
          if (sessionActive) {
            final permissions = getPermissions?.call() ?? const [];
            final permittedRoutes = getPermittedBackofficeRoutes(permissions);
            final defaultRoute = permittedRoutes.isNotEmpty
                ? permittedRoutes.first
                : AppRoutes.backofficeDashboard;

            if (isLogin ||
                state.matchedLocation == AppRoutes.backofficeDashboard) {
              return defaultRoute;
            }

            if (backofficeSectionRoutes.contains(state.matchedLocation)) {
              if (!permittedRoutes.contains(state.matchedLocation)) {
                return defaultRoute;
              }
            }
          }
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.tillEnrollment,
        builder: (context, state) {
          final isRevoked = state.uri.queryParameters['revoked'] == 'true';
          return EnrollmentScreen(isRevoked: isRevoked);
        },
      ),
      GoRoute(
        path: AppRoutes.tillSetup,
        builder: (context, state) =>
            tillSetupBuilder?.call(context) ??
            const _RoutePlaceholder(
              titleKey: 'loginEnterPin',
              routeName: 'till-setup',
            ),
      ),
      GoRoute(
        path: AppRoutes.tillLogin,
        builder: (context, state) =>
            tillLoginBuilder?.call(context) ??
            const _RoutePlaceholder(
              titleKey: 'loginEnterPin',
              routeName: 'till-login',
            ),
      ),
      ShellRoute(
        builder: (context, state, child) {
          if (tillShellBuilder != null) {
            return tillShellBuilder(context, state, child);
          }
          if (tillHomeBuilder != null) {
            return tillHomeBuilder(context);
          }
          return child;
        },
        routes: [
          GoRoute(
            path: AppRoutes.tillHome,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillHome) ??
                const SizedBox.shrink(),
          ),
          GoRoute(
            path: AppRoutes.tillSales,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillSales) ??
                const _RoutePlaceholder(
                  titleKey: 'navSales',
                  routeName: 'till-sales',
                ),
          ),
          GoRoute(
            path: AppRoutes.tillCash,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillCash) ??
                const _RoutePlaceholder(
                  titleKey: 'navCash',
                  routeName: 'till-cash',
                ),
          ),
          GoRoute(
            path: AppRoutes.tillProduction,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillProduction) ??
                const _RoutePlaceholder(
                  titleKey: 'navProduction',
                  routeName: 'till-production',
                ),
          ),
          GoRoute(
            path: AppRoutes.tillOrders,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillOrders) ??
                const _RoutePlaceholder(
                  titleKey: 'navOrders',
                  routeName: 'till-orders',
                ),
          ),
          GoRoute(
            path: AppRoutes.tillOven,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillOven) ??
                const _RoutePlaceholder(
                  titleKey: 'navOven',
                  routeName: 'till-oven',
                ),
          ),
          GoRoute(
            path: AppRoutes.tillReports,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillReports) ??
                const _RoutePlaceholder(
                  titleKey: 'navReports',
                  routeName: 'till-reports',
                ),
          ),
          GoRoute(
            path: AppRoutes.tillInsights,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillInsights) ??
                const _RoutePlaceholder(
                  titleKey: 'navReports',
                  routeName: 'till-insights',
                ),
          ),
          GoRoute(
            path: AppRoutes.tillAdmin,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillAdmin) ??
                const _RoutePlaceholder(
                  titleKey: 'navReports',
                  routeName: 'till-admin',
                ),
          ),
          GoRoute(
            path: AppRoutes.tillSettings,
            builder: (context, state) =>
                tillSectionBuilder?.call(context, AppRoutes.tillSettings) ??
                const AppearanceSettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.download,
        builder: (context, state) => const DownloadScreen(),
      ),
      GoRoute(
        path: AppRoutes.backofficeLogin,
        builder: (context, state) =>
            backofficeLoginBuilder?.call(context) ??
            const _RoutePlaceholder(
              titleKey: 'backofficeLoginTitle',
              routeName: 'backoffice-login',
            ),
      ),
      ShellRoute(
        builder: (context, state, child) {
          if (backofficeShellBuilder != null) {
            return backofficeShellBuilder(context, state, child);
          }
          return BackofficeShell(child: child);
        },
        routes: [
          GoRoute(
            path: AppRoutes.backofficeDashboard,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeDashboard,
                ) ??
                const SizedBox.shrink(),
          ),
          GoRoute(
            path: AppRoutes.backofficeBranches,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeBranches,
                ) ??
                const BranchesScreen(),
          ),
          GoRoute(
            path: AppRoutes.backofficeStaff,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeStaff,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeStaff,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeDevices,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeDevices,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeDevices,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeCatalog,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeCatalog,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeCatalog,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeReports,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeReports,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeReports,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeOrders,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeOrders,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeOrders,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeOven,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeOven,
                ) ??
                BackofficeSectionPlaceholder.forRoute(AppRoutes.backofficeOven),
          ),
          GoRoute(
            path: AppRoutes.backofficeDayOld,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeDayOld,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeDayOld,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeStock,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeStock,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeStock,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeShifts,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeShifts,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeShifts,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeSales,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeSales,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeSales,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeSync,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeSync,
                ) ??
                BackofficeSectionPlaceholder.forRoute(AppRoutes.backofficeSync),
          ),
          GoRoute(
            path: AppRoutes.backofficeCash,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeCash,
                ) ??
                BackofficeSectionPlaceholder.forRoute(AppRoutes.backofficeCash),
          ),
          GoRoute(
            path: AppRoutes.backofficeReceipt,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeReceipt,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeReceipt,
                ),
          ),
          GoRoute(
            path: AppRoutes.backofficeAudit,
            builder: (context, state) =>
                backofficeSectionBuilder?.call(
                  context,
                  AppRoutes.backofficeAudit,
                ) ??
                BackofficeSectionPlaceholder.forRoute(
                  AppRoutes.backofficeAudit,
                ),
          ),
        ],
      ),
    ],
  );
}

class _RoutePlaceholder extends StatelessWidget {
  const _RoutePlaceholder({required this.titleKey, required this.routeName});

  final String titleKey;
  final String routeName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              routeName,
              key: const Key('mode-label'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
    );
  }
}
