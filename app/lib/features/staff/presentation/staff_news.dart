import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/onboarding/tutorials_api.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../backoffice/common/admin_ui.dart';

/// Who has seen this release's «Novedades» (Empleados), by staff id.
final staffNewsSeenProvider = FutureProvider.autoDispose<Map<String, String>>(
  (ref) => ref.watch(tutorialsApiProvider).staffSeen(Tutorials.tillNews),
);

/// The «Novedades» are for whoever sells at the till; bakers don't.
bool newsAppliesTo(String? role) => role != 'BAKER';

/// "31 dic, 8:12".
String shortWhen(DateTime t) {
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final mm = t.minute.toString().padLeft(2, '0');
  return '${t.day} ${months[t.month - 1]}, ${t.hour}:$mm';
}

/// Visto (with when, if known) · Pendiente · No aplica.
class StaffNewsChip extends StatelessWidget {
  const StaffNewsChip({
    super.key,
    required this.role,
    required this.seen,
    this.seenAt,
  });

  final String? role;
  final bool seen;
  final String? seenAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (!newsAppliesTo(role)) {
      return AdminStatusChip(label: l10n.staffNewsNotApplicable);
    }
    if (!seen) {
      return AdminStatusChip(
        label: l10n.staffNewsPending,
        tone: BoTone.warning,
      );
    }
    final at = seenAt == null ? null : DateTime.tryParse(seenAt!)?.toLocal();
    return AdminStatusChip(
      label: at == null
          ? l10n.staffNewsSeenPlain
          : l10n.staffNewsSeen(shortWhen(at)),
      tone: BoTone.success,
    );
  }
}

/// "3 de 5 personas ya vieron lo nuevo", above the list of people.
class StaffNewsSummary extends StatelessWidget {
  const StaffNewsSummary({super.key, required this.seen, required this.total});

  final int seen;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      key: const Key('staff-news-summary'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: BoColors.surface,
        border: Border.all(color: BoColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.newsWelcomeLabel(Tutorials.tillNewsVersion),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: BoColors.accentInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.staffNewsSummary(seen, total),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: BoColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.staffNewsHint,
            style: const TextStyle(fontSize: 13.5, color: BoColors.muted),
          ),
        ],
      ),
    );
  }
}
