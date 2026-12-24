import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import 'app_updater.dart';

/// "Check now" for the owner or a manager on the tablet (M30): the tablet
/// checks by itself every few minutes and installs when nobody is signed
/// in; this does it right away, even signed in.
class UpdateCheckDialog extends ConsumerStatefulWidget {
  const UpdateCheckDialog({super.key});

  @override
  ConsumerState<UpdateCheckDialog> createState() => _UpdateCheckDialogState();
}

class _UpdateCheckDialogState extends ConsumerState<UpdateCheckDialog> {
  bool _busy = false;
  String? _result;
  bool _bad = false;

  Future<void> _check(AppLocalizations l10n) async {
    setState(() {
      _busy = true;
      _result = null;
    });
    String text;
    var bad = false;
    try {
      final outcome = await ref.read(appUpdaterProvider).run(force: true);
      switch (outcome) {
        case UpdateOutcome.installing:
          text = l10n.updCheckInstalling;
        case UpdateOutcome.failed:
          text = l10n.updCheckFailed;
          bad = true;
        case UpdateOutcome.upToDate:
        case UpdateOutcome.waiting:
        case UpdateOutcome.skipped:
          text = l10n.updCheckUpToDate;
      }
    } on Object {
      text = l10n.updCheckError;
      bad = true;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = text;
      _bad = bad;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.updCheckTitle),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.updCheckCurrent(AppVersion.header ?? '—'),
              key: const Key('update-check-current'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(l10n.updCheckHow),
            if (_result != null) ...[
              const SizedBox(height: 16),
              Text(
                _result!,
                key: const Key('update-check-result'),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _bad ? AppColors.alertRed : null,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonClose),
        ),
        FilledButton(
          key: const Key('update-check-now'),
          onPressed: _busy ? null : () => _check(l10n),
          child: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.updCheckNow),
        ),
      ],
    );
  }
}
