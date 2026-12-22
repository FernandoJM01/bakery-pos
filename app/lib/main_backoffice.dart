import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/api/api_client_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/backoffice_colors.dart';
import 'features/backoffice/auth/data/backoffice_auth_service.dart';
import 'features/backoffice/auth/presentation/backoffice_login_screen.dart';
import 'features/backoffice/common/admin_views.dart';
import 'features/backoffice/shell/presentation/backoffice_shell.dart';
import 'features/audit/presentation/audit_screen.dart';
import 'features/branches/presentation/branches_screen.dart';
import 'features/catalog/presentation/catalog_screen.dart';
import 'features/devices/presentation/devices_screen.dart';
import 'features/staff/presentation/staff_screen.dart';
import 'features/day_old_rules/presentation/day_old_rules_screen.dart';
import 'features/orders_admin/presentation/orders_admin_screen.dart';
import 'features/onboarding/presentation/backoffice_home_screen.dart';
import 'features/oven_admin/presentation/oven_settings_screen.dart';
import 'features/receipt_admin/presentation/receipt_settings_screen.dart';
import 'features/reports/presentation/reports_screen.dart';
import 'features/sales_admin/presentation/sales_admin_screen.dart';
import 'features/shifts_admin/presentation/shifts_admin_screen.dart';
import 'features/stock_admin/presentation/stock_admin_screen.dart';
import 'features/sync_admin/presentation/sync_admin_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Loaded before the first frame, so each list opens in its last view.
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        adminViewStoreProvider.overrideWithValue(PrefsAdminViewStore(prefs)),
        serverBaseUrlProvider.overrideWith(
          () => ServerBaseUrlNotifier(
            backofficeApiBaseUrl(isWeb: kIsWeb, pageUri: Uri.base),
          ),
        ),
      ],
      child: const BackofficeAppRoot(),
    ),
  );
}

/// Asks the server for a saved session before showing anything, so a reload
/// lands back on the same page signed in, and counts clicks and keys for
/// the 30-minute sign-out.
class BackofficeAppRoot extends ConsumerStatefulWidget {
  const BackofficeAppRoot({super.key});

  @override
  ConsumerState<BackofficeAppRoot> createState() => _BackofficeAppRootState();
}

class _BackofficeAppRootState extends ConsumerState<BackofficeAppRoot> {
  late final Future<bool> _restored = ref
      .read(backofficeAuthServiceProvider)
      .restore();

  bool _onKey(KeyEvent _) {
    ref.read(backofficeAuthServiceProvider).noteActivity();
    return false;
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _restored,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const _RestoringSession();
        }
        final auth = ref.read(backofficeAuthServiceProvider);
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => auth.noteActivity(),
          onPointerHover: (_) => auth.noteActivity(),
          onPointerSignal: (_) => auth.noteActivity(),
          child: const _BackofficeRouterApp(),
        );
      },
    );
  }
}

/// Shown for the moment the server takes to answer. Deliberately not a
/// MaterialApp: one would reset the browser address to "/", and the router
/// built next would then forget the page that was reloaded.
class _RestoringSession extends StatelessWidget {
  const _RestoringSession();

  @override
  Widget build(BuildContext context) => const Directionality(
    key: Key('backoffice-restoring'),
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: BoColors.page,
      child: Center(child: CircularProgressIndicator(color: BoColors.accent)),
    ),
  );
}

class _BackofficeRouterApp extends ConsumerWidget {
  const _BackofficeRouterApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(backofficeAuthServiceProvider);
    return BakeryPosApp(
      mode: AppMode.backoffice,
      refreshListenable: authService,
      hasSession: () => authService.isAuthenticated,
      getPermissions: () => authService.currentSession?.permissions ?? const [],
      backofficeLoginBuilder: (context) => const BackofficeLoginScreen(),
      backofficeShellBuilder: (context, state, child) =>
          BackofficeShell(child: child),
      backofficeSectionBuilder: (context, route) {
        if (route == AppRoutes.backofficeHome) {
          return const BackofficeHomeScreen();
        }
        if (route == AppRoutes.backofficeBranches) {
          return const BranchesScreen();
        }
        if (route == AppRoutes.backofficeStaff) {
          return const StaffScreen();
        }
        if (route == AppRoutes.backofficeDevices) {
          return const DevicesScreen();
        }
        if (route == AppRoutes.backofficeCatalog) {
          return const CatalogScreen();
        }
        if (route == AppRoutes.backofficeAudit) {
          return const AuditScreen();
        }
        if (route == AppRoutes.backofficeSync) {
          return const SyncAdminScreen();
        }
        if (route == AppRoutes.backofficeReceipt) {
          return const ReceiptSettingsScreen();
        }
        if (route == AppRoutes.backofficeSales) {
          return const SalesAdminScreen();
        }
        if (route == AppRoutes.backofficeShifts) {
          return const ShiftsAdminScreen();
        }
        if (route == AppRoutes.backofficeReports) {
          return const ReportsScreen();
        }
        if (route == AppRoutes.backofficeOrders) {
          return const OrdersAdminScreen();
        }
        if (route == AppRoutes.backofficeOven) {
          return const OvenSettingsScreen();
        }
        if (route == AppRoutes.backofficeDayOld) {
          return const DayOldRulesScreen();
        }
        if (route == AppRoutes.backofficeStock) {
          return const StockAdminScreen();
        }
        return BackofficeSectionPlaceholder.forRoute(route);
      },
    );
  }
}
