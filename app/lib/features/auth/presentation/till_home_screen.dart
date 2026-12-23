import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:bakery_pos/core/theme/brand_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/kiosk/kiosk.dart';
import '../../../core/onboarding/tour.dart';
import '../../../core/update/app_version.dart';
import '../../../core/update/update_check_dialog.dart';
import '../../kiosk/presentation/kiosk_dialog.dart';
import '../../onboarding/presentation/till_tours.dart';
import '../../../core/edition/edition.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../../staff/data/staff_sync_service.dart';
import '../data/till_auth_service.dart';
import '../domain/session_lock_manager.dart';
import '../domain/till_auth_state.dart';
import '../../cash/presentation/cash_screen.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../sales_history/presentation/sales_history_screen.dart';
import '../../standalone/presentation/local_admin_screen.dart';
import '../../oven/presentation/oven_screen.dart';
import '../../settings/presentation/appearance_settings_screen.dart';
import '../../stock/presentation/production_screen.dart';
import '../../sync/data/sync_worker.dart';
import '../../sync/presentation/sync_indicator.dart';
import '../../sale/presentation/sale_screen.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../../printing/presentation/printer_status.dart';
import 'approval_dialog.dart';

enum TillSection {
  sales(AppRoutes.tillSales),
  cash(AppRoutes.tillCash),
  production(AppRoutes.tillProduction),
  orders(AppRoutes.tillOrders),
  oven(AppRoutes.tillOven),
  reports(AppRoutes.tillReports),
  admin(AppRoutes.tillAdmin);

  const TillSection(this.route);
  final String route;
}

class TillSectionConfig {
  const TillSectionConfig({
    required this.section,
    required this.primaryPermission,
    this.secondaryPermission,
    this.otherPermissions = const [],
    required this.getLabel,
    required this.icon,
    this.localAdminOnly = false,
    this.capability,
  });

  final TillSection section;
  String get route => section.route;
  final String primaryPermission;
  final String? secondaryPermission;
  final List<String> otherPermissions;

  /// Only where the tablet is managed on the tablet (Light, M27).
  final bool localAdminOnly;

  /// The edition feature this section needs (M27); null when every
  /// edition has it.
  final bool Function(EditionCapabilities)? capability;
  final String Function(AppLocalizations) getLabel;
  final IconData icon;

  bool isAllowed(
    TillSession session, [
    EditionCapabilities capabilities = EditionCapabilities.connected,
  ]) {
    if (localAdminOnly && !capabilities.localAdmin) return false;
    if (capability != null && !capability!(capabilities)) return false;
    if (session.hasPermission(primaryPermission)) return true;
    if (otherPermissions.any(session.hasPermission)) return true;
    if (secondaryPermission != null &&
        session.hasPermission(secondaryPermission!)) {
      return true;
    }
    return false;
  }
}

final tillSectionsConfig = [
  TillSectionConfig(
    section: TillSection.sales,
    primaryPermission: 'sale.create',
    getLabel: (l10n) => l10n.navSales,
    icon: Icons.point_of_sale_rounded,
  ),
  TillSectionConfig(
    section: TillSection.cash,
    primaryPermission: 'cash.open_shift',
    getLabel: (l10n) => l10n.navCash,
    icon: Icons.payments_rounded,
  ),
  TillSectionConfig(
    section: TillSection.production,
    primaryPermission: 'stock.production_entry',
    capability: (c) => c.production,
    getLabel: (l10n) => l10n.navProduction,
    icon: Icons.bakery_dining_rounded,
  ),
  TillSectionConfig(
    section: TillSection.orders,
    primaryPermission: 'orders.pickup',
    capability: (c) => c.orders,
    getLabel: (l10n) => l10n.navOrders,
    icon: Icons.receipt_long_rounded,
  ),
  TillSectionConfig(
    section: TillSection.oven,
    primaryPermission: 'oven.intake_pickup',
    secondaryPermission: 'oven.board',
    capability: (c) => c.oven,
    getLabel: (l10n) => l10n.navOven,
    icon: Icons.local_fire_department_rounded,
  ),
  // Historial de ventas (M26): the cashier sees their shift, the manager
  // the branch. Replaces the empty Reportes placeholder.
  TillSectionConfig(
    section: TillSection.reports,
    primaryPermission: 'sale.create',
    secondaryPermission: 'reports.branch',
    getLabel: (l10n) => l10n.navHistory,
    icon: Icons.receipt_long_outlined,
  ),
  // Light (M27): reports, staff, products, business and backups.
  TillSectionConfig(
    section: TillSection.admin,
    primaryPermission: 'staff.manage',
    secondaryPermission: 'catalog.manage',
    otherPermissions: const ['reports.branch'],
    getLabel: (l10n) => l10n.navAdmin,
    icon: Icons.storefront_rounded,
    localAdminOnly: true,
  ),
];

class TillHomeScreen extends ConsumerStatefulWidget {
  const TillHomeScreen({super.key, this.child});

  final Widget? child;

  @override
  ConsumerState<TillHomeScreen> createState() => _TillHomeScreenState();
}

class _TillHomeScreenState extends ConsumerState<TillHomeScreen> {
  TillSection? _selectedSection;

  /// Whose first-time tour was already looked at (M31).
  String? _tourCheckedFor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPermissions();
      // The home appears right after login: sync at once, then every 15 s.
      if (!mounted || !ref.read(syncAutoStartProvider)) return;
      final worker = ref.read(syncWorkerProvider);
      _syncWorker = worker;
      worker.start();
    });
  }

  SyncWorker? _syncWorker;

  @override
  void dispose() {
    _syncWorker?.stop();
    super.dispose();
  }

  Future<void> _loadPermissions() async {
    try {
      await ref.read(tillSessionProvider.notifier).refreshPermissions();
    } catch (_) {}
  }

  /// The sync button turns into a spinner while it works, so a press is
  /// seen and not repeated.
  bool _syncing = false;

  Future<void> _handleSync(BuildContext context) async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      await _sync(context);
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _sync(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    // An offline session syncs too: the sync goes on the tablet's device
    // token, so nobody has to type a PIN for sales to reach the server.
    try {
      await ref.read(staffSyncServiceProvider).syncStaffBundle();
      await ref.read(tillSessionProvider.notifier).refreshPermissions();
      if (!await refreshTillCatalog(ref)) throw StateError('catalog');
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.loginSyncSuccess)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.loginSyncFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(tillSessionProvider);
    final branchName = ref.watch(enrolledBranchNameProvider).asData?.value;
    final l10n = AppLocalizations.of(context)!;

    final permittedSections = session == null
        ? <TillSectionConfig>[]
        : tillSectionsConfig
              .where(
                (s) => s.isAllowed(session, ref.watch(capabilitiesProvider)),
              )
              .toList();
    // Light (M27) has no server: offline is how it always works, not a
    // warning.
    final light = !ref.watch(capabilitiesProvider).usesServer;

    String? currentRoute;
    try {
      currentRoute = GoRouterState.of(context).matchedLocation;
    } catch (_) {}

    final activeConfig = permittedSections
        .cast<TillSectionConfig?>()
        .firstWhere(
          (s) => s != null && s.route == currentRoute,
          orElse: () => null,
        );

    TillSection currentSection;
    if (activeConfig != null) {
      currentSection = activeConfig.section;
    } else if (_selectedSection != null &&
        permittedSections.any((s) => s.section == _selectedSection)) {
      currentSection = _selectedSection!;
    } else if (permittedSections.isNotEmpty) {
      currentSection = permittedSections.first.section;
    } else {
      currentSection = TillSection.sales;
    }

    // The cashier's tour (M31), once per person, on the sale screen.
    final onSale =
        currentRoute != AppRoutes.tillSettings &&
        currentSection == TillSection.sales &&
        session != null &&
        session.hasPermission('sale.create') &&
        permittedSections.any((s) => s.section == TillSection.sales);
    if (onSale && _tourCheckedFor != session.staff.id) {
      _tourCheckedFor = session.staff.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) startTillSaleTourIfDue(context, ref);
      });
    }

    final selectedIndex = permittedSections.isEmpty
        ? 0
        : permittedSections
              .indexWhere((s) => s.section == currentSection)
              .clamp(0, permittedSections.length - 1);

    final scheme = Theme.of(context).colorScheme;
    final onSettings = currentRoute == AppRoutes.tillSettings;
    final activeLabel = onSettings
        ? l10n.settingsAppearance
        : permittedSections.isEmpty
        ? l10n.appTitle
        : permittedSections[selectedIndex].getLabel(l10n);

    void goTo(TillSectionConfig target) {
      try {
        context.go(target.route);
      } catch (_) {
        setState(() => _selectedSection = target.section);
      }
    }

    void switchUser() {
      final uri = GoRouterState.of(context).uri.toString();
      ref
          .read(sessionLockManagerProvider)
          .lockCurrentSession(currentRoute: uri);
    }

    Future<void> logout() async {
      // A ticket being rung up is not left for the next person.
      if (!await confirmDiscardTicket(context, ref)) return;
      ref.read(sessionLockManagerProvider).clearLockedState();
      await ref.read(tillSessionProvider.notifier).logout();
    }

    // A phone (M31, the baker's production phone): the menu goes to the
    // bottom and the person to the top bar, so the screen keeps its width.
    final compact = MediaQuery.sizeOf(context).width < 600;

    final content = permittedSections.isEmpty
        ? Center(
            child: Text(
              l10n.placeholderSectionMessage,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          )
        : widget.child ??
              (currentSection == TillSection.sales
                  ? const SaleScreen(key: Key('section-sales'))
                  : TillSectionPlaceholder(
                      key: Key('section-${currentSection.name}'),
                      section: currentSection,
                    ));

    if (compact) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 60,
                padding: const EdgeInsets.only(left: 16, right: 4),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(
                    bottom: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        activeLabel,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (light)
                      _LightPill(label: l10n.ltPill)
                    else ...[
                      const SyncIndicator(),
                      IconButton(
                        key: const Key('home-sync-button'),
                        icon: _syncing
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync_rounded),
                        tooltip: l10n.commonRetry,
                        onPressed: _syncing ? null : () => _handleSync(context),
                      ),
                    ],
                    if (session != null)
                      PopupMenuButton<String>(
                        key: const Key('home-person-menu'),
                        tooltip: session.staff.displayName,
                        position: PopupMenuPosition.under,
                        onSelected: (v) => switch (v) {
                          'settings' => context.go(AppRoutes.tillSettings),
                          'switch' => switchUser(),
                          _ => logout(),
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            enabled: false,
                            child: Text(
                              session.staff.displayName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'settings',
                            child: ListTile(
                              leading: const Icon(Icons.palette_outlined),
                              title: Text(l10n.settingsAppearance),
                            ),
                          ),
                          PopupMenuItem(
                            key: const Key('switch-user-button'),
                            value: 'switch',
                            child: ListTile(
                              leading: const Icon(Icons.lock_outline_rounded),
                              title: Text(l10n.tillSwitchUser),
                            ),
                          ),
                          PopupMenuItem(
                            key: const Key('home-logout-button'),
                            value: 'logout',
                            child: ListTile(
                              leading: const Icon(Icons.logout_rounded),
                              title: Text(l10n.commonLogout),
                            ),
                          ),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: scheme.primary,
                            child: Text(
                              _initials(session.staff.displayName),
                              style: TextStyle(
                                color: scheme.onPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(child: content),
            ],
          ),
        ),
        bottomNavigationBar: permittedSections.length < 2
            ? null
            : NavigationBar(
                key: const Key('till-navigation-bar'),
                selectedIndex: onSettings ? 0 : selectedIndex,
                indicatorColor: onSettings ? Colors.transparent : null,
                onDestinationSelected: (i) => goTo(permittedSections[i]),
                destinations: [
                  for (final config in permittedSections)
                    NavigationDestination(
                      icon: Icon(
                        config.icon,
                        key: Key('nav-icon-${config.section.name}'),
                      ),
                      label: config.getLabel(l10n),
                    ),
                ],
              ),
      );
    }

    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Design A: a slim menu with the logo on top and the person below.
          Container(
            key: const Key('till-navigation-rail'),
            width: 96,
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(right: BorderSide(color: scheme.outlineVariant)),
            ),
            child: SafeArea(
              right: false,
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Tooltip(
                    message: l10n.appTitle,
                    child: const BrandLogo(
                      key: Key('mode-label'),
                      size: 48,
                      radius: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          for (final (i, config) in permittedSections.indexed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: _RailButton(
                                icon: Icon(
                                  config.icon,
                                  key: Key('nav-icon-${config.section.name}'),
                                ),
                                label: config.getLabel(l10n),
                                selected: !onSettings && i == selectedIndex,
                                onTap: () => goTo(config),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('home-settings-button'),
                    icon: const Icon(Icons.palette_outlined),
                    tooltip: l10n.settingsAppearance,
                    onPressed: () => context.go(AppRoutes.tillSettings),
                  ),
                  if (session != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Tooltip(
                        message: session.staff.displayName,
                        child: InkWell(
                          key: const Key('switch-user-button'),
                          customBorder: const CircleBorder(),
                          onTap: switchUser,
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: scheme.primary,
                                child: Text(
                                  _initials(session.staff.displayName),
                                  style: TextStyle(
                                    color: scheme.onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                width: 84,
                                child: Text(
                                  session.staff.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  IconButton(
                    key: const Key('home-logout-button'),
                    icon: const Icon(Icons.logout_rounded),
                    tooltip: l10n.commonLogout,
                    onPressed: logout,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              left: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 68,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      border: Border(
                        bottom: BorderSide(color: scheme.outlineVariant),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          activeLabel,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (branchName != null && branchName.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              branchName,
                              key: const Key('branch-name-label'),
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.textMuted),
                            ),
                          ),
                        ],
                        const Spacer(),
                        // Kiosk mode (M28): the owner locks the tablet.
                        if (session?.staff.role == 'OWNER' &&
                            ref.read(kioskProvider).supported)
                          IconButton(
                            key: const Key('home-kiosk-button'),
                            icon: const Icon(Icons.lock_outline_rounded),
                            tooltip: l10n.kioskTooltip,
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) => const KioskDialog(),
                            ),
                          ),
                        // Help (M31): the sale screen's tour again.
                        if (onSale)
                          IconButton(
                            key: TourTargets.of('till.help'),
                            icon: const Icon(Icons.help_outline_rounded),
                            tooltip: l10n.tillHelpTooltip,
                            onPressed: () => runTillSaleTour(context, ref),
                          ),
                        // App updates (M30): check and install right now.
                        if ((session?.staff.role == 'OWNER' ||
                                session?.staff.role == 'BRANCH_MANAGER') &&
                            AppVersion.code > 0 &&
                            !light)
                          IconButton(
                            key: const Key('home-update-button'),
                            icon: const Icon(Icons.system_update_rounded),
                            tooltip: l10n.updCheckTooltip,
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) => const UpdateCheckDialog(),
                            ),
                          ),
                        // The printer (M31): its state and a reconnect,
                        // with the shift open, for whoever prints tickets.
                        if (session?.hasPermission('sale.create') ?? false)
                          const PrinterStatusButton(),
                        if (light)
                          _LightPill(label: l10n.ltPill)
                        else ...[
                          const SyncIndicator(),
                          IconButton(
                            key: const Key('home-sync-button'),
                            icon: _syncing
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded),
                            tooltip: l10n.commonRetry,
                            onPressed: _syncing
                                ? null
                                : () => _handleSync(context),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(child: content),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _initials(String name) {
    final parts = name
        .replaceAll(RegExp(r'\([^)]*\)'), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final w = parts.first;
      return w.substring(0, w.length < 2 ? w.length : 2).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

/// One section in the till's menu: icon over a short label, on a soft
/// accent pill when it is the open one.
class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected
        ? Color.lerp(scheme.primary, Colors.black, 0.25)!
        : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(14);
    return Material(
      color: selected ? scheme.primaryContainer : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox(
          width: 76,
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconTheme(
                data: IconThemeData(color: fg, size: 24),
                child: icon,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "En línea" in green or "Sin conexión" in amber, as a rounded pill.
/// Light (M27): the data lives on this tablet.
class _LightPill extends StatelessWidget {
  const _LightPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('status-light'),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.amberGlow,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.tablet_android_rounded,
          size: 16,
          color: AppColors.primaryAmberHover,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryAmberHover,
          ),
        ),
      ],
    ),
  );
}

class TillSectionPlaceholder extends ConsumerWidget {
  const TillSectionPlaceholder({super.key, required this.section});

  final TillSection section;

  static Widget forRoute(String route) {
    switch (route) {
      case AppRoutes.tillSales:
        return const SaleScreen(key: Key('section-sales'));
      case AppRoutes.tillCash:
        return const CashScreen(key: Key('section-cash'));
      case AppRoutes.tillProduction:
        return const ProductionScreen(key: Key('section-production'));
      case AppRoutes.tillOrders:
        return const OrdersScreen(key: Key('section-orders'));
      case AppRoutes.tillOven:
        return const OvenScreen(key: Key('section-oven'));
      case AppRoutes.tillReports:
        return const SalesHistoryScreen(key: Key('section-reports'));
      case AppRoutes.tillAdmin:
        return const LocalAdminScreen(key: Key('section-admin'));
      // The palette button: accent colour, text size, button style.
      case AppRoutes.tillSettings:
        return const AppearanceSettingsScreen(key: Key('section-settings'));
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final config = tillSectionsConfig.firstWhere((s) => s.section == section);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(config.icon, size: 72, color: AppColors.primaryAmber),
            const SizedBox(height: AppDimensions.paddingMedium),
            Text(
              config.getLabel(l10n),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingSmall),
            Text(
              l10n.placeholderSectionMessage,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            if (section == TillSection.cash && kDebugMode) ...[
              const SizedBox(height: AppDimensions.paddingLarge),
              ElevatedButton.icon(
                key: const Key('debug-open-drawer-button'),
                icon: const Icon(Icons.lock_open_rounded),
                label: Text(l10n.debugOpenDrawerNoSale),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.surfaceHighlight,
                  foregroundColor: AppColors.primaryAmber,
                  minimumSize: const Size(
                    0,
                    AppDimensions.preferredTouchTarget,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.paddingLarge,
                    vertical: AppDimensions.paddingMedium,
                  ),
                ),
                onPressed: () async {
                  final result = await requestApproval(
                    context,
                    action: 'cash.open_drawer_no_sale',
                  );
                  if (result != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.approvalGranted)),
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
