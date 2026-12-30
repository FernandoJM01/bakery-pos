import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/onboarding/tour.dart';
import '../../../core/onboarding/tutorials_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/router/app_router.dart';
import '../../backoffice/shell/presentation/backoffice_shell.dart';

/// A tour asked for from the help menu, for the screen it belongs to to
/// start once it is showing (M31).
class PendingTour extends Notifier<String?> {
  @override
  String? build() => null;

  void ask(String key) => state = key;

  /// Takes the request if it is [key]'s.
  bool take(String key) {
    if (state != key) return false;
    state = null;
    return true;
  }
}

final pendingTourProvider = NotifierProvider<PendingTour, String?>(
  PendingTour.new,
);

/// What the panel tour says about each section (M31): the most important
/// thing there, in a line or two.
String? sectionTourBody(String route, AppLocalizations l10n) => switch (route) {
  AppRoutes.backofficeReports => l10n.tourNavReports,
  AppRoutes.backofficeSales => l10n.tourNavSales,
  AppRoutes.backofficeShifts => l10n.tourNavShifts,
  AppRoutes.backofficeOrders => l10n.tourNavOrders,
  AppRoutes.backofficeStock => l10n.tourNavStock,
  AppRoutes.backofficeCatalog => l10n.tourNavCatalog,
  AppRoutes.backofficeDayOld => l10n.tourNavDayOld,
  AppRoutes.backofficeOven => l10n.tourNavOven,
  AppRoutes.backofficeBranches => l10n.tourNavBranches,
  AppRoutes.backofficeStaff => l10n.tourNavStaff,
  AppRoutes.backofficeDevices => l10n.tourNavDevices,
  AppRoutes.backofficeAudit => l10n.tourNavAudit,
  AppRoutes.backofficeReceipt => l10n.tourNavTicket,
  AppRoutes.backofficeSync => l10n.tourNavSync,
  _ => null,
};

/// The sections this person sees, as (route, label), in menu order. The
/// shell hands them over so the panel tour shows only those.
typedef TourSection = (String route, String label);

List<TourStep> webTourSteps(
  String key,
  AppLocalizations l10n, {
  List<TourSection> sections = const [],
}) => switch (key) {
  Tutorials.webWelcome => [
    for (final (route, label) in sections)
      if (sectionTourBody(route, l10n) case final body?)
        TourStep(target: 'web.nav.$route', title: label, body: body),
    TourStep(
      target: 'web.profile',
      title: l10n.tourProfile,
      body: l10n.tourProfileBody,
    ),
  ],
  Tutorials.webStock => [
    TourStep(
      target: 'web.stock.filters',
      title: l10n.tourStockFilters,
      body: l10n.tourStockFiltersBody,
    ),
    TourStep(
      target: 'web.stock.tabs',
      title: l10n.tourStockTabs,
      body: l10n.tourStockTabsBody,
    ),
    TourStep(
      target: 'web.stock.content',
      title: l10n.tourStockContent,
      body: l10n.tourStockContentBody,
    ),
  ],
  _ => const [],
};

/// The sections the shell last showed, for the panel tour.
List<TourSection> shellSections = const [];

String _header(String key, AppLocalizations l10n) =>
    key == Tutorials.webStock ? l10n.tourStockHeader : l10n.tourWebHeader;

/// Shows tour [key] and remembers it was seen (finished or skipped).
Future<void> runWebTour(BuildContext context, WidgetRef ref, String key) async {
  final l10n = AppLocalizations.of(context)!;
  // Let the screen lay out first: the tour rings what is on it.
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;
  await showTour(
    context,
    steps: webTourSteps(key, l10n, sections: shellSections),
    header: _header(key, l10n),
    skipLabel: l10n.tourSkip,
  );
  try {
    await ref.read(tutorialsApiProvider).mark(key);
  } on Object {
    // Seen here; the server hears next time.
  }
}

/// On a screen's first showing: the tour asked for from the help, or the
/// screen's own tour if this person hasn't seen it yet.
Future<void> startWebTourIfDue(
  BuildContext context,
  WidgetRef ref,
  String key,
) async {
  if (ref.read(pendingTourProvider.notifier).take(key)) {
    return runWebTour(context, ref, key);
  }
  // Too narrow for the sidebar: the welcome tour waits for a wider screen.
  if (key == Tutorials.webWelcome &&
      MediaQuery.sizeOf(context).width < backofficeSidebarBreakpoint) {
    return;
  }
  try {
    final seen = await ref.read(tutorialsApiProvider).seen();
    if (seen.containsKey(key) || !context.mounted) return;
  } on Object {
    return;
  }
  await runWebTour(context, ref, key);
}
