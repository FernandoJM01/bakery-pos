import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../data/local_backup_service.dart';

/// Where a backup file goes and comes from; tests replace it.
class BackupFiles {
  const BackupFiles();

  /// Returns false when the person cancelled.
  Future<bool> save(String name, Uint8List bytes) async =>
      await FilePicker.saveFile(fileName: name, bytes: bytes) != null;

  Future<Uint8List?> pick() async {
    final f = await FilePicker.pickFile();
    return f == null ? null : await f.readAsBytes();
  }
}

final backupFilesProvider = Provider<BackupFiles>((_) => const BackupFiles());

/// Asks for the backup password: twice when making a backup, once to open.
Future<String?> askBackupPassword(
  BuildContext context, {
  required bool confirm,
}) => showDialog<String>(
  context: context,
  builder: (_) => _PasswordDialog(confirm: confirm),
);

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.confirm});
  final bool confirm;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _a = TextEditingController();
  final _b = TextEditingController();

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      key: const Key('backup-password'),
      title: Text(
        widget.confirm ? l10n.bkPasswordNewTitle : l10n.bkPasswordTitle,
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.confirm)
                Text(
                  l10n.bkPasswordHint,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              TextFormField(
                key: const Key('backup-password-1'),
                controller: _a,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.bkPassword),
                validator: (v) => (v ?? '').length < minBackupPassword
                    ? l10n.bkPasswordRule(minBackupPassword)
                    : null,
              ),
              if (widget.confirm)
                TextFormField(
                  key: const Key('backup-password-2'),
                  controller: _b,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l10n.bkPasswordAgain),
                  validator: (v) =>
                      v != _a.text ? l10n.bkPasswordMismatch : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('backup-password-ok'),
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, _a.text);
            }
          },
          child: Text(l10n.ltNext),
        ),
      ],
    );
  }
}

String backupErrorText(AppLocalizations l10n, Object e) =>
    e is BackupException && e.code == 'version'
    ? l10n.bkErrorVersion
    : e is BackupException
    ? l10n.bkErrorPassword
    : l10n.bkErrorGeneric;

/// Picks a backup file, asks its password and restores it. Returns true
/// when the tablet now holds the backup.
Future<bool> restoreBackupFlow(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final bytes = await ref.read(backupFilesProvider).pick();
  if (bytes == null || !context.mounted) return false;
  final password = await askBackupPassword(context, confirm: false);
  if (password == null || !context.mounted) return false;
  try {
    await ref.read(localBackupServiceProvider).restore(bytes, password);
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(backupErrorText(l10n, e))));
    return false;
  }
}
