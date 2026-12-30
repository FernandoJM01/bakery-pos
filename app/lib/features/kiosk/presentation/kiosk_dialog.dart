import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/kiosk/kiosk.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

/// Kiosk mode for the owner (M28): on, off, maintenance, and giving the
/// tablet back.
class KioskDialog extends ConsumerStatefulWidget {
  const KioskDialog({super.key});

  @override
  ConsumerState<KioskDialog> createState() => _KioskDialogState();
}

class _KioskDialogState extends ConsumerState<KioskDialog> {
  KioskStatus? _status;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _run((k) => k.status());
  }

  Future<void> _run(Future<KioskStatus> Function(Kiosk k) action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final s = await action(ref.read(kioskProvider));
      if (mounted) setState(() => _status = s);
    } on PlatformException catch (e) {
      if (mounted) setState(() => _error = e.message ?? e.code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// "Quitar el control": everything off but the app stays the device
  /// owner, so kiosk mode can come back. Giving the tablet up for good is
  /// a second, separate confirmation.
  Future<void> _release() async {
    final l10n = AppLocalizations.of(context)!;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.kioskRelease),
        content: Text(l10n.kioskReleaseConfirm),
        actions: [
          TextButton(
            key: const Key('kiosk-release-forever'),
            style: TextButton.styleFrom(foregroundColor: AppColors.alertRed),
            onPressed: () => Navigator.pop(ctx, 'forever'),
            child: Text(l10n.kioskReleaseForever),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('kiosk-release-confirm'),
            onPressed: () => Navigator.pop(ctx, 'off'),
            child: Text(l10n.kioskRelease),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'off') return _run((k) => k.disable());
    if (choice != 'forever') return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.kioskReleaseForever),
        content: Text(l10n.kioskReleaseForeverConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('kiosk-release-forever-confirm'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.kioskReleaseForever),
          ),
        ],
      ),
    );
    if (sure == true) await _run((k) => k.release());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final s = _status;
    final state = s == null
        ? null
        : s.enabled
        ? l10n.kioskStateOn
        // Only plain screen pinning (no device owner) is "pinned"; with
        // device owner a lock without kiosk mode is the moment it lets go.
        : s.locked && !s.owner
        ? l10n.kioskStatePinned
        : l10n.kioskStateOff;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.lock_rounded, color: AppColors.primaryAmber),
          const SizedBox(width: 10),
          Text(l10n.kioskTitle),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.kioskIntro),
            const SizedBox(height: 12),
            if (s != null && !s.owner) ...[
              Text(
                l10n.kioskNotOwner,
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
            ],
            if (state != null)
              Text(
                state,
                key: const Key('kiosk-state'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.kioskError(_error!),
                style: const TextStyle(color: AppColors.alertRed),
              ),
            ],
            if (s != null && s.enabled) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const Key('kiosk-maintenance'),
                icon: const Icon(Icons.build_rounded),
                label: Text(l10n.kioskMaintenance),
                onPressed: _busy ? null : () => _run((k) => k.maintenance()),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.kioskMaintenanceHint,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (s != null && s.owner)
          TextButton(
            key: const Key('kiosk-release'),
            onPressed: _busy ? null : _release,
            child: Text(l10n.kioskRelease),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonClose),
        ),
        if (s != null && s.enabled)
          FilledButton(
            key: const Key('kiosk-disable'),
            onPressed: _busy ? null : () => _run((k) => k.disable()),
            child: Text(l10n.kioskDisable),
          )
        else if (s != null && (s.owner || !s.locked))
          FilledButton(
            key: const Key('kiosk-enable'),
            onPressed: _busy ? null : () => _run((k) => k.enable()),
            child: Text(s.owner ? l10n.kioskEnable : l10n.kioskPin),
          ),
      ],
    );
  }
}
