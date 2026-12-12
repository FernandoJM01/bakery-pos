import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../printing/domain/business_info.dart';
import '../../sale/domain/ticket.dart';
import '../data/local_backup_service.dart';
import 'admin_widgets.dart';
import 'backup_flow.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// Respaldo (M27): on a Light tablet the data lives only here, so the
/// owner saves an encrypted copy somewhere else every day.
class LocalBackupTab extends ConsumerStatefulWidget {
  const LocalBackupTab({super.key});

  @override
  ConsumerState<LocalBackupTab> createState() => _LocalBackupTabState();
}

class _LocalBackupTabState extends ConsumerState<LocalBackupTab> {
  DateTime? _last;
  bool _loaded = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final last = await ref.read(localBackupServiceProvider).lastBackupAt();
    if (mounted) {
      setState(() {
        _last = last;
        _loaded = true;
      });
    }
  }

  Future<void> _backup() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final password = await askBackupPassword(context, confirm: true);
    if (password == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(localBackupServiceProvider).export(password);
      final now = ref.read(saleClockProvider)().toLocal();
      final slug = ref
          .read(businessInfoProvider)
          .tradeName
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
      final name = [
        'respaldo',
        slug,
        '${now.year}${_two(now.month)}${_two(now.day)}',
        '${_two(now.hour)}${_two(now.minute)}',
      ].join('-');
      final saved = await ref
          .read(backupFilesProvider)
          .save('$name.posbak', bytes);
      messenger.showSnackBar(
        SnackBar(content: Text(saved ? l10n.bkSaved : l10n.bkNotSaved)),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(backupErrorText(l10n, e))));
    } finally {
      if (mounted) setState(() => _busy = false);
      _reload();
    }
  }

  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.bkRestoreTitle),
        content: Text(l10n.bkRestoreWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('backup-restore-confirm'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.bkRestore),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final restored = await restoreBackupFlow(context, ref);
    if (mounted) setState(() => _busy = false);
    // The people and PINs may have changed: everyone enters again.
    if (restored) await ref.read(tillSessionProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final now = ref.watch(saleClockProvider)();
    final last = _last?.toLocal();
    final stale = last == null || now.difference(last).inHours >= 24;
    return ListView(
      key: const Key('admin-backup'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_loaded)
                  Container(
                    key: Key(stale ? 'backup-stale' : 'backup-ok'),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: stale
                          ? AppColors.alertRedBg
                          : AppColors.successGreenBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          stale
                              ? Icons.warning_amber_rounded
                              : Icons.verified_outlined,
                          color: stale
                              ? AppColors.alertRed
                              : AppColors.successGreen,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            last == null
                                ? l10n.bkNever
                                : l10n.bkLast(
                                    [
                                      '${last.day}/${_two(last.month)}/${last.year}',
                                      '${_two(last.hour)}:${_two(last.minute)}',
                                    ].join(' '),
                                  ),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: stale
                                  ? AppColors.alertRed
                                  : AppColors.successGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                AdminPanel(
                  title: l10n.bkTitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.bkHint,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          key: const Key('backup-save'),
                          onPressed: _busy ? null : _backup,
                          icon: const Icon(Icons.save_alt_rounded),
                          label: Text(l10n.bkSave),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('backup-restore'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: AppColors.alertRed,
                        ),
                        onPressed: _busy ? null : _restore,
                        icon: const Icon(Icons.settings_backup_restore),
                        label: Text(l10n.bkRestore),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
