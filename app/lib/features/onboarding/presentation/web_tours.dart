import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/onboarding/tour.dart';
import '../../../core/onboarding/tutorials_api.dart';
import '../../../l10n/app_localizations.dart';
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

List<TourStep> webTourSteps(String key, AppLocalizations l10n) => switch (key) {
  Tutorials.webWelcome => [
    TourStep(
      target: 'web.nav.general',
      title: l10n.tourWebNavGeneral,
      body: l10n.tourWebNavGeneralBody,
    ),
    TourStep(
      target: 'web.nav.operations',
      title: l10n.tourWebNavOps,
      body: l10n.tourWebNavOpsBody,
    ),
    TourStep(
      target: 'web.nav.catalog',
      title: l10n.tourWebNavCatalog,
      body: l10n.tourWebNavCatalogBody,
    ),
    TourStep(
      target: 'web.nav.admin',
      title: l10n.tourWebNavAdmin,
      body: l10n.tourWebNavAdminBody,
    ),
    TourStep(
      target: 'web.setup',
      title: l10n.tourWebSetup,
      body: l10n.tourWebSetupBody,
    ),
    TourStep(
      target: 'web.help',
      title: l10n.tourWebHelp,
      body: l10n.tourWebHelpBody,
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
    steps: webTourSteps(key, l10n),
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
