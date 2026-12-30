import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/edition/edition.dart';
import '../../../core/onboarding/tour.dart';
import '../../../core/onboarding/tutorials_api.dart';
import '../../../core/storage/local_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';

/// Which tutorials each person has seen on the tablet (M31). Kept on the
/// tablet, so a tour shows once even with no connection, and on the server
/// when there is one, so it shows once on any tablet.
class TillTutorials {
  TillTutorials({required this.db, required this.api, required this.online});

  final AppDatabase db;
  final TutorialsApi api;
  final bool Function() online;

  static String _key(String staffId) => 'tutorials.$staffId';

  Future<Set<String>> _local(String staffId) async {
    final raw = await db.getSessionValue(_key(staffId));
    return {
      for (final k in (raw ?? '').split(','))
        if (k.isNotEmpty) k,
    };
  }

  Future<void> _save(String staffId, Set<String> keys) =>
      db.setSessionValue(_key(staffId), keys.join(','));

  /// Whether [staffId] still has tutorial [key] to see.
  Future<bool> due(String staffId, String key) async {
    final local = await _local(staffId);
    if (local.contains(key)) return false;
    if (online()) {
      try {
        final seen = await api.seen();
        if (seen.containsKey(key)) {
          await _save(staffId, {...local, ...seen.keys});
          return false;
        }
      } on Object {
        // Offline after all: the tablet's own record decides.
      }
    }
    return true;
  }

  Future<void> markSeen(String staffId, String key) async {
    await _save(staffId, {...await _local(staffId), key});
    if (!online()) return;
    try {
      await api.mark(key);
    } on Object {
      // Kept on the tablet; the server misses only this one.
    }
  }
}

final tillTutorialsProvider = Provider<TillTutorials>(
  (ref) => TillTutorials(
    db: ref.watch(tillDatabaseProvider),
    api: ref.watch(tutorialsApiProvider),
    online: () =>
        ref.read(capabilitiesProvider).usesServer &&
        ref.read(tillSessionProvider)?.isOffline == false,
  ),
);

List<TourStep> tillSaleSteps(AppLocalizations l10n) => [
  TourStep(
    target: 'till.grid',
    title: l10n.tourTillGrid,
    body: l10n.tourTillGridBody,
  ),
  TourStep(
    target: 'till.ticket',
    title: l10n.tourTillTicket,
    body: l10n.tourTillTicketBody,
  ),
  TourStep(
    target: 'till.discount',
    title: l10n.tourTillDiscount,
    body: l10n.tourTillDiscountBody,
  ),
  TourStep(
    target: 'till.pay',
    title: l10n.tourTillPay,
    body: l10n.tourTillPayBody,
  ),
  TourStep(
    target: 'till.help',
    title: l10n.tourTillHelp,
    body: l10n.tourTillHelpBody,
  ),
];

/// The cashier's tour of the sale screen, big type, "Ahora no" to skip.
/// Seen either way; the "?" button shows it again.
Future<void> runTillSaleTour(BuildContext context, WidgetRef ref) async {
  final session = ref.read(tillSessionProvider);
  if (session == null) return;
  final l10n = AppLocalizations.of(context)!;
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;
  await showTour(
    context,
    steps: tillSaleSteps(l10n),
    header: l10n.tourTillHeader(session.staff.displayName.toUpperCase()),
    skipLabel: l10n.tourLater,
    doneLabel: l10n.tourTillStart,
    large: true,
  );
  await ref
      .read(tillTutorialsProvider)
      .markSeen(session.staff.id, Tutorials.tillSale);
}

/// After signing in, on the sale screen: the tour if this person hasn't
/// seen it.
Future<void> startTillSaleTourIfDue(BuildContext context, WidgetRef ref) async {
  final session = ref.read(tillSessionProvider);
  if (session == null || !session.hasPermission('sale.create')) return;
  final due = await ref
      .read(tillTutorialsProvider)
      .due(session.staff.id, Tutorials.tillSale);
  if (!due || !context.mounted) return;
  // Still the same person, still on the sale screen.
  if (ref.read(tillSessionProvider)?.staff.id != session.staff.id) return;
  await runTillSaleTour(context, ref);
}
