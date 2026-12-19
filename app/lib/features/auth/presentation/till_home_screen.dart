import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../../stock/presentation/production_screen.dart';
import '../../sync/data/sync_worker.dart';
import '../../sync/presentation/sync_indicator.dart';
import '../../sale/presentation/sale_screen.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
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
    final session = ref.read(tillSessionProvider);

    if (session != null && session.isOffline) {
      final pin = await showDialog<String>(
        context: context,
        builder: (ctx) => const _ReauthPinDialog(),
      );
      if (pin == null || pin.isEmpty) return;

      try {
        await ref.read(tillSessionProvider.notifier).reauthenticateOnline(pin);
        await ref.read(staffSyncServiceProvider).syncStaffBundle();
        await ref.read(tillSessionProvider.notifier).refreshPermissions();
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
      return;
    }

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
    final isOffline = session?.isOffline ?? false;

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

    final selectedIndex = permittedSections.isEmpty
        ? 0
        : permittedSections
              .indexWhere((s) => s.section == currentSection)
              .clamp(0, permittedSections.length - 1);

    final scheme = Theme.of(context).colorScheme;
    final activeLabel = permittedSections.isEmpty
        ? l10n.appTitle
        : permittedSections[selectedIndex].getLabel(l10n);

    void goTo(TillSectionConfig target) {
      try {
        context.go(target.route);
      } catch (_) {
        setState(() => _selectedSection = target.section);
      }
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
                    child: Container(
                      key: const Key('mode-label'),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.bakery_dining_rounded,
                        color: scheme.onPrimary,
                      ),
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
                                selected: i == selectedIndex,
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
                          onTap: () {
                            final uri = GoRouterState.of(context).uri
                                .toString();
                            ref
                                .read(sessionLockManagerProvider)
                                .lockCurrentSession(currentRoute: uri);
                          },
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
                    onPressed: () async {
                      // A ticket being rung up is not left for the next person.
                      if (!await confirmDiscardTicket(context, ref)) return;
                      ref.read(sessionLockManagerProvider).clearLockedState();
                      await ref.read(tillSessionProvider.notifier).logout();
                    },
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
                        if (light)
                          _LightPill(label: l10n.ltPill)
                        else ...[
                          _StatusPill(isOffline: isOffline),
                          const SizedBox(width: 4),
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
                  if (isOffline && !light)
                    InkWell(
                      key: const Key('login-offline-session-banner'),
                      onTap: () => _handleSync(context),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: AppDimensions.paddingMedium,
                        ),
                        color: AppColors.amberGlow,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.cloud_off_rounded,
                              color: AppColors.primaryAmberHover,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              l10n.loginOfflineSession,
                              style: const TextStyle(
                                color: AppColors.primaryAmberHover,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: permittedSections.isEmpty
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
                                      key: Key(
                                        'section-${currentSection.name}',
                                      ),
                                      section: currentSection,
                                    )),
                  ),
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isOffline});

  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final fg = isOffline
        ? AppColors.primaryAmberHover
        : const Color(0xFF067647);
    final bg = isOffline ? AppColors.amberGlow : AppColors.successGreenBg;
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOffline ? Icons.cloud_off_rounded : Icons.circle,
            key: Key(
              isOffline
                  ? 'status-offline-indicator'
                  : 'status-online-indicator',
            ),
            color: isOffline ? fg : AppColors.successGreen,
            size: isOffline ? 16 : 10,
          ),
          const SizedBox(width: 6),
          Text(
            isOffline ? l10n.statusOffline : l10n.statusOnline,
            style: TextStyle(
              color: fg,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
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

class _ReauthPinDialog extends StatefulWidget {
  const _ReauthPinDialog();

  @override
  State<_ReauthPinDialog> createState() => _ReauthPinDialogState();
}

class _ReauthPinDialogState extends State<_ReauthPinDialog> {
  final TextEditingController _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.loginEnterPin),
      content: TextField(
        key: const Key('reauth-pin-field'),
        controller: _pinController,
        keyboardType: TextInputType.number,
        obscureText: true,
        maxLength: 6,
        decoration: InputDecoration(hintText: l10n.loginPinHint),
      ),
      actions: [
        TextButton(
          key: const Key('reauth-cancel-button'),
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          key: const Key('reauth-confirm-button'),
          onPressed: () => Navigator.of(context).pop(_pinController.text),
          child: Text(l10n.commonConfirm),
        ),
      ],
    );
  }
}
