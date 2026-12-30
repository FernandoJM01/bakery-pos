import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/edition/edition.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import 'local_backup_tab.dart';
import 'local_business_tab.dart';
import 'local_cash_tab.dart';
import 'local_insights_tab.dart';
import 'local_products_tab.dart';
import 'local_reports_tab.dart';
import 'local_staff_tab.dart';

/// Administrar on a Light tablet (M27): what the back office does for a
/// connected bakery, here on the tablet. Each tab needs its permission.
class LocalAdminScreen extends ConsumerWidget {
  const LocalAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(tillSessionProvider);
    bool may(String p) => session?.hasPermission(p) == true;
    final production = ref.watch(lightProductionProvider);
    final tabs = <(String, IconData, Widget)>[
      if (may('reports.branch'))
        (l10n.rpTabPulse, Icons.insights_outlined, const LocalInsightsTab()),
      if (may('reports.branch') && production)
        (
          l10n.rpTabProduction,
          Icons.bakery_dining,
          const LocalInsightsTab(production: true),
        ),
      if (may('reports.branch'))
        (l10n.navReports, Icons.bar_chart_rounded, const LocalReportsTab()),
      if (may('staff.manage'))
        (l10n.ltTabStaff, Icons.badge_outlined, const LocalStaffTab()),
      if (may('catalog.manage'))
        (
          l10n.ltTabProducts,
          Icons.bakery_dining_outlined,
          const LocalProductsTab(),
        ),
      if (may('settings.manage'))
        (
          l10n.ltTabBusiness,
          Icons.storefront_outlined,
          const LocalBusinessTab(),
        ),
      // Caja sin PIN (30 Dec 2026): what to review, and the rules.
      if (may('settings.manage'))
        (l10n.ltTabCash, Icons.point_of_sale_outlined, const LocalCashTab()),
      if (may('settings.manage'))
        (l10n.ltTabBackup, Icons.cloud_upload_outlined, const LocalBackupTab()),
    ];
    if (tabs.isEmpty) return const SizedBox.shrink();
    return DefaultTabController(
      length: tabs.length,
      child: ColoredBox(
        color: AppColors.backgroundDeep,
        child: Column(
          children: [
            Material(
              color: AppColors.surfaceCard,
              child: TabBar(
                key: const Key('admin-tabs'),
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.primaryAmber,
                indicatorColor: AppColors.primaryAmber,
                tabs: [
                  for (final (label, icon, _) in tabs)
                    Tab(
                      key: Key('admin-tab-$label'),
                      icon: Icon(icon),
                      text: label,
                      iconMargin: const EdgeInsets.only(bottom: 2),
                    ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(children: [for (final (_, _, w) in tabs) w]),
            ),
          ],
        ),
      ),
    );
  }
}
