import 'package:bakery_pos/core/onboarding/tour.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/auth/data/backoffice_auth_service.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:bakery_pos/core/onboarding/tutorials_api.dart';
import 'package:bakery_pos/features/onboarding/presentation/web_tours.dart';
import 'package:bakery_pos/features/shifts_admin/data/no_pin_api.dart';
import 'package:bakery_pos/features/staff/presentation/staff_labels.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:bakery_pos/core/theme/brand_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Below this width the sidebar becomes a drawer.
const double backofficeSidebarBreakpoint = 900;

/// The back office frame (Option A, "Claro"): a white sidebar with the
/// sections grouped and the person at the bottom, and the section beside it.
class BackofficeShell extends ConsumerWidget {
  const BackofficeShell({super.key, required this.child});

  final Widget child;

  static List<_NavGroup> _groupsFor(
    List<String> permissions,
    AppLocalizations l10n,
  ) {
    bool has(String p) => permissions.contains(p);
    final groups = <_NavGroup>[
      _NavGroup('general', l10n.navGroupGeneral, [
        if (has('reports.branch'))
          _NavItem(
            AppRoutes.backofficeReports,
            l10n.navReports,
            Icons.insights_outlined,
          ),
      ]),
      _NavGroup('operations', l10n.navGroupOperations, [
        if (has('reports.branch')) ...[
          _NavItem(
            AppRoutes.backofficeSales,
            l10n.navSales,
            Icons.receipt_long_outlined,
          ),
          _NavItem(
            AppRoutes.backofficeShifts,
            l10n.navShifts,
            Icons.point_of_sale_outlined,
          ),
        ],
        if (has('orders.manage'))
          _NavItem(
            AppRoutes.backofficeOrders,
            l10n.navOrders,
            Icons.assignment_outlined,
          ),
        if (has('reports.branch'))
          _NavItem(
            AppRoutes.backofficeStock,
            l10n.stockInventory,
            Icons.inventory_2_outlined,
          ),
      ]),
      _NavGroup('catalog', l10n.navGroupCatalog, [
        if (has('catalog.manage')) ...[
          _NavItem(
            AppRoutes.backofficeCatalog,
            l10n.navCatalog,
            Icons.bakery_dining_outlined,
          ),
          _NavItem(
            AppRoutes.backofficeDayOld,
            l10n.navDayOld,
            Icons.history_toggle_off,
          ),
          _NavItem(
            AppRoutes.backofficeOven,
            l10n.navOven,
            Icons.outdoor_grill_outlined,
          ),
        ],
      ]),
      _NavGroup('admin', l10n.navGroupAdmin, [
        if (has('branches.manage'))
          _NavItem(
            AppRoutes.backofficeBranches,
            l10n.navBranches,
            Icons.storefront_outlined,
          ),
        if (has('staff.manage'))
          _NavItem(
            AppRoutes.backofficeStaff,
            l10n.navStaff,
            Icons.people_outline,
          ),
        if (has('devices.manage'))
          _NavItem(
            AppRoutes.backofficeDevices,
            l10n.navDevices,
            Icons.devices_outlined,
          ),
        if (has('audit.view'))
          _NavItem(
            AppRoutes.backofficeAudit,
            l10n.navAudit,
            Icons.history_outlined,
          ),
        // The owner and branch managers (their branch's ticket, M28).
        if (has('settings.manage') || has('branches.ticket'))
          _NavItem(
            AppRoutes.backofficeReceipt,
            l10n.navTicket,
            Icons.receipt_long_outlined,
          ),
        if (has('settings.manage'))
          _NavItem(
            AppRoutes.backofficeCash,
            l10n.navCash,
            Icons.point_of_sale_outlined,
          ),
        if (has('settings.manage'))
          _NavItem(
            AppRoutes.backofficeSync,
            l10n.navSync,
            Icons.sync_problem_outlined,
          ),
      ]),
    ];
    return [
      for (final g in groups)
        if (g.items.isNotEmpty) g,
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final authService = ref.watch(backofficeAuthServiceProvider);
    final session = authService.currentSession;
    final groups = _groupsFor(session?.permissions ?? const [], l10n);
    final current = GoRouterState.of(context).matchedLocation;
    final wide =
        MediaQuery.sizeOf(context).width >= backofficeSidebarBreakpoint;

    // The panel tour (M31) walks these, in menu order.
    shellSections = [
      for (final g in groups)
        for (final i in g.items) (i.route, i.label),
    ];
    final showStockTour = groups.any(
      (g) => g.items.any((i) => i.route == AppRoutes.backofficeStock),
    );

    // Caja sin PIN: what waits for the owner, on Turnos (30 Dec 2026).
    final mayShifts = session?.permissions.contains('reports.branch') ?? false;
    final noPin = mayShifts
        ? ref.watch(noPinPendingCountProvider).value ?? 0
        : 0;
    final sidebar = _Sidebar(
      groups: groups,
      badges: {if (noPin > 0) AppRoutes.backofficeShifts: noPin},
      current: current,
      name: session?.staff.displayName,
      role: session == null ? null : roleLabel(session.staff.role, l10n),
      onLogout: () => ref.read(backofficeAuthServiceProvider).logout(),
      onTour: (key) {
        if (key == Tutorials.webStock) {
          ref.read(pendingTourProvider.notifier).ask(key);
          context.go(AppRoutes.backofficeStock);
        } else {
          runWebTour(context, ref, key);
        }
      },
      showStockTour: showStockTour,
      inDrawer: !wide,
    );
    final body = groups.isEmpty
        ? Center(
            child: Text(
              l10n.backofficeNoPermissions,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          )
        : child;

    if (isAdminPhone(context) && groups.isNotEmpty) {
      return _PhoneShell(
        groups: groups,
        current: current,
        name: session?.staff.displayName,
        role: session == null ? null : roleLabel(session.staff.role, l10n),
        onLogout: () => ref.read(backofficeAuthServiceProvider).logout(),
        onTour: sidebar.onTour,
        showStockTour: showStockTour,
        child: body,
      );
    }

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            sidebar,
            Expanded(child: body),
            // The panel tour, the first time (M31).
            if (groups.isNotEmpty) const _WelcomeTour(),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 56,
        backgroundColor: BoColors.surface,
        titleSpacing: 0,
        title: Text(
          l10n.backofficeTitle,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        shape: const Border(bottom: BorderSide(color: BoColors.border)),
      ),
      drawer: Drawer(
        backgroundColor: BoColors.surface,
        shape: const RoundedRectangleBorder(),
        child: sidebar,
      ),
      body: body,
    );
  }
}

/// Starts the panel tour once the shell is on screen, if this person
/// hasn't seen it.
class _WelcomeTour extends ConsumerStatefulWidget {
  const _WelcomeTour();

  @override
  ConsumerState<_WelcomeTour> createState() => _WelcomeTourState();
}

class _WelcomeTourState extends ConsumerState<_WelcomeTour> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) startWebTourIfDue(context, ref, Tutorials.webWelcome);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.groups,
    this.badges = const {},
    required this.current,
    required this.name,
    required this.role,
    required this.onLogout,
    required this.onTour,
    required this.showStockTour,
    required this.inDrawer,
  });

  final List<_NavGroup> groups;

  /// A count beside a section, by route.
  final Map<String, int> badges;
  final String current;
  final String? name;
  final String? role;
  final VoidCallback onLogout;

  /// Repeats a tour from the profile menu (M31).
  final ValueChanged<String> onTour;
  final bool showStockTour;
  final bool inDrawer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final initials = (name ?? '')
        .trim()
        .replaceAll(RegExp(r'[^\p{L}\s]', unicode: true), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return Container(
      key: const Key('backoffice-nav-rail'),
      width: 248,
      decoration: const BoxDecoration(
        color: BoColors.surface,
        border: Border(right: BorderSide(color: BoColors.border)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    child: const BrandLogo(size: 34, radius: 9),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          l10n.backofficeTitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: BoColors.muted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                children: [
                  for (final g in groups) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
                      child: Text(
                        g.label.toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                    for (final item in g.items)
                      KeyedSubtree(
                        key: inDrawer
                            ? null
                            : TourTargets.of('web.nav.${item.route}'),
                        child: _NavTile(
                          item: item,
                          badge: badges[item.route],
                          selected: current == item.route,
                          onTap: () {
                            if (inDrawer) Navigator.of(context).maybePop();
                            context.go(item.route);
                          },
                        ),
                      ),
                  ],
                ],
              ),
            ),
            if (name != null)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: BoColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: KeyedSubtree(
                        key: inDrawer ? null : TourTargets.of('web.profile'),
                        child: PopupMenuButton<String>(
                          key: const Key('backoffice-profile-menu'),
                          tooltip: l10n.profileMenu,
                          position: PopupMenuPosition.over,
                          onSelected: (v) {
                            if (inDrawer) Navigator.of(context).maybePop();
                            if (v == 'logout') {
                              onLogout();
                            } else {
                              onTour(v);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              key: const Key('help-tour-panel'),
                              value: Tutorials.webWelcome,
                              child: ListTile(
                                leading: const Icon(Icons.map_outlined),
                                title: Text(l10n.helpTourPanel),
                              ),
                            ),
                            if (showStockTour)
                              PopupMenuItem(
                                key: const Key('help-tour-stock'),
                                value: Tutorials.webStock,
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.inventory_2_outlined,
                                  ),
                                  title: Text(l10n.helpTourStockMenu),
                                ),
                              ),
                            const PopupMenuDivider(),
                            PopupMenuItem(
                              value: 'logout',
                              child: ListTile(
                                leading: const Icon(Icons.logout),
                                title: Text(l10n.commonLogout),
                              ),
                            ),
                          ],
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: BoColors.neutralBg,
                                foregroundColor: BoColors.ink,
                                child: Text(
                                  initials,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name!,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (role != null)
                                      Text(
                                        role!,
                                        key: const Key('backoffice-role'),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: BoColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('backoffice-logout-button'),
                      icon: const Icon(Icons.logout, size: 20),
                      color: BoColors.muted,
                      tooltip: l10n.commonLogout,
                      onPressed: onLogout,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final _NavItem item;
  final int? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? BoColors.accent : BoColors.body;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? BoColors.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          key: Key('nav-${item.route}'),
          borderRadius: BorderRadius.circular(8),
          hoverColor: BoColors.hover,
          onTap: onTap,
          child: Semantics(
            selected: selected,
            button: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                child: Row(
                  children: [
                    Icon(item.icon, size: 19, color: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.label,
                        style: TextStyle(
                          color: color,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (badge != null)
                      Container(
                        key: Key('nav-badge-${item.route}'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: BoColors.accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The phone frame: the section's name on top and the most used sections
/// in a bar at the bottom, with "Más" for the rest and the person's menu.
class _PhoneShell extends StatelessWidget {
  const _PhoneShell({
    required this.groups,
    required this.current,
    required this.name,
    required this.role,
    required this.onLogout,
    required this.onTour,
    required this.showStockTour,
    required this.child,
  });

  final List<_NavGroup> groups;
  final String current;
  final String? name;
  final String? role;
  final VoidCallback onLogout;
  final ValueChanged<String> onTour;
  final bool showStockTour;
  final Widget child;

  /// What the owner and managers check most from a phone, in this order.
  static const _preferred = [
    AppRoutes.backofficeReports,
    AppRoutes.backofficeSales,
    AppRoutes.backofficeShifts,
    AppRoutes.backofficeOrders,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final all = [for (final g in groups) ...g.items];
    final primary = <_NavItem>[
      for (final r in _preferred) ...all.where((i) => i.route == r),
    ];
    for (final i in all) {
      if (primary.length >= 4) break;
      if (!primary.contains(i)) primary.add(i);
    }
    final rest = [
      for (final g in groups)
        _NavGroup(g.id, g.label, [
          for (final i in g.items)
            if (!primary.contains(i)) i,
        ]),
    ].where((g) => g.items.isNotEmpty).toList();

    final here = all.where((i) => i.route == current).firstOrNull;
    final index = primary.indexWhere((i) => i.route == current);
    final selected = index >= 0 ? index : primary.length;

    return Scaffold(
      backgroundColor: BoColors.page,
      appBar: AppBar(
        key: const Key('backoffice-phone-bar'),
        toolbarHeight: 56,
        backgroundColor: BoColors.surface,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Text(
          here?.label ?? l10n.backofficeTitle,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          overflow: TextOverflow.ellipsis,
        ),
        shape: const Border(bottom: BorderSide(color: BoColors.border)),
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        key: const Key('backoffice-bottom-bar'),
        height: 64,
        backgroundColor: BoColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: BoColors.accentSoft,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: selected,
        onDestinationSelected: (i) {
          if (i < primary.length) {
            context.go(primary[i].route);
          } else {
            _openMore(context, rest);
          }
        },
        destinations: [
          for (final i in primary)
            NavigationDestination(
              key: Key('bottom-${i.route}'),
              icon: Icon(i.icon, color: BoColors.muted),
              selectedIcon: Icon(i.icon, color: BoColors.accent),
              label: i.label,
            ),
          NavigationDestination(
            key: const Key('bottom-more'),
            icon: const Icon(Icons.menu, color: BoColors.muted),
            selectedIcon: const Icon(Icons.menu, color: BoColors.accent),
            label: l10n.navMore,
          ),
        ],
      ),
    );
  }

  Future<void> _openMore(BuildContext context, List<_NavGroup> rest) {
    final l10n = AppLocalizations.of(context)!;
    final initials = (name ?? '')
        .trim()
        .replaceAll(RegExp(r'[^\p{L}\s]', unicode: true), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: BoColors.page,
      builder: (sheet) {
        void go(String route) {
          Navigator.of(sheet).pop();
          context.go(route);
        }

        Widget section(String label, List<Widget> tiles) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: BoColors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: BoColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                  child: Text(
                    label.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                ...tiles,
              ],
            ),
          ),
        );

        Widget tile(
          IconData icon,
          String label,
          VoidCallback onTap, {
          Key? key,
          bool selected = false,
        }) => ListTile(
          key: key,
          minTileHeight: 48,
          leading: Icon(
            icon,
            size: 20,
            color: selected ? BoColors.accent : BoColors.body,
          ),
          title: Text(
            label,
            style: TextStyle(
              color: selected ? BoColors.accent : BoColors.ink,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          trailing: const Icon(Icons.chevron_right, color: BoColors.disabled),
          shape: const Border(top: BorderSide(color: BoColors.divider)),
          onTap: onTap,
        );

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheet).height * 0.9,
            ),
            child: ListView(
              key: const Key('backoffice-more-sheet'),
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                for (final g in rest)
                  section(g.label, [
                    for (final i in g.items)
                      tile(
                        i.icon,
                        i.label,
                        () => go(i.route),
                        key: Key('more-${i.route}'),
                        selected: i.route == current,
                      ),
                  ]),
                if (name != null)
                  section(l10n.profileMenu, [
                    ListTile(
                      minTileHeight: 56,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: BoColors.neutralBg,
                        foregroundColor: BoColors.ink,
                        child: Text(
                          initials,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      title: Text(
                        name!,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: role == null ? null : Text(role!),
                      shape: const Border(
                        top: BorderSide(color: BoColors.divider),
                      ),
                    ),
                    tile(Icons.map_outlined, l10n.helpTourPanel, () {
                      Navigator.of(sheet).pop();
                      onTour(Tutorials.webWelcome);
                    }),
                    if (showStockTour)
                      tile(
                        Icons.inventory_2_outlined,
                        l10n.helpTourStockMenu,
                        () {
                          Navigator.of(sheet).pop();
                          onTour(Tutorials.webStock);
                        },
                      ),
                    tile(Icons.logout, l10n.commonLogout, () {
                      Navigator.of(sheet).pop();
                      onLogout();
                    }, key: const Key('backoffice-more-logout')),
                  ]),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NavGroup {
  const _NavGroup(this.id, this.label, this.items);

  /// What the welcome tour points at: `web.nav.<id>`.
  final String id;
  final String label;
  final List<_NavItem> items;
}

class _NavItem {
  const _NavItem(this.route, this.label, this.icon);

  final String route;
  final String label;
  final IconData icon;
}

class BackofficeSectionPlaceholder extends StatelessWidget {
  const BackofficeSectionPlaceholder({super.key, required this.title});

  final String title;

  static Widget forRoute(String route) {
    return Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        String title;
        if (route == AppRoutes.backofficeStaff) {
          title = l10n.navStaff;
        } else if (route == AppRoutes.backofficeDevices) {
          title = l10n.navDevices;
        } else if (route == AppRoutes.backofficeAudit) {
          title = l10n.navAudit;
        } else if (route == AppRoutes.backofficeCatalog) {
          title = l10n.navCatalog;
        } else if (route == AppRoutes.backofficeSync) {
          title = l10n.navSync;
        } else if (route == AppRoutes.backofficeReceipt) {
          title = l10n.navTicket;
        } else if (route == AppRoutes.backofficeCash) {
          title = l10n.navCash;
        } else if (route == AppRoutes.backofficeSales) {
          title = l10n.navSales;
        } else if (route == AppRoutes.backofficeShifts) {
          title = l10n.navShifts;
        } else if (route == AppRoutes.backofficeReports) {
          title = l10n.navReports;
        } else if (route == AppRoutes.backofficeOrders) {
          title = l10n.navOrders;
        } else if (route == AppRoutes.backofficeDayOld) {
          title = l10n.navDayOld;
        } else if (route == AppRoutes.backofficeOven) {
          title = l10n.navOven;
        } else if (route == AppRoutes.backofficeStock) {
          title = l10n.stockInventory;
        } else {
          title = l10n.placeholderSectionTitle;
        }
        return BackofficeSectionPlaceholder(title: title);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.construction_outlined,
              size: 48,
              color: BoColors.accent,
            ),
            const SizedBox(height: AppDimensions.paddingMedium),
            Text(
              l10n.placeholderSectionTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.paddingSmall),
            Text(
              l10n.placeholderSectionMessage,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: BoColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
