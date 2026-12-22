import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/onboarding/tutorials_api.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import 'web_tours.dart';

/// "Ayuda y recorridos" (M31): repeat a tour, on its own screen.
Future<void> showBackofficeHelp(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _HelpDialog());

class _HelpDialog extends ConsumerWidget {
  const _HelpDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tours = [
      (
        Tutorials.webWelcome,
        l10n.helpTourWelcome,
        AppRoutes.backofficeHome,
        Icons.map_outlined,
      ),
      (
        Tutorials.webStock,
        l10n.helpTourStock,
        AppRoutes.backofficeStock,
        Icons.inventory_2_outlined,
      ),
    ];
    final router = GoRouter.of(context);
    return AlertDialog(
      title: Text(l10n.helpButton),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.helpIntro, style: const TextStyle(color: BoColors.muted)),
            const SizedBox(height: 12),
            for (final (key, label, route, icon) in tours)
              ListTile(
                key: Key('help-tour-$key'),
                leading: Icon(icon, color: BoColors.accent),
                title: Text(label),
                trailing: Text(
                  l10n.helpTourWatch,
                  style: const TextStyle(
                    color: BoColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(pendingTourProvider.notifier).ask(key);
                  router.go(route);
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonClose),
        ),
      ],
    );
  }
}
