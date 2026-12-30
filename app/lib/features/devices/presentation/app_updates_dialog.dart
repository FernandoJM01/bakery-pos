import 'dart:typed_data';

import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef PickedApk = ({Uint8List bytes, String name});

/// Opens the system picker for one APK; tests override it.
final apkPickerProvider = Provider<Future<PickedApk?> Function()>(
  (ref) => () async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['apk'],
    );
    if (file == null) return null;
    return (bytes: await file.readAsBytes(), name: file.name);
  },
);

/// Versions of the till app and the tablets' progress (M30).
final appReleasesProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final res = await ref
      .read(dioProvider)
      .get<Map<String, dynamic>>('/v1/app-releases');
  return res.data ?? const {};
});

String _mb(Object? bytes) =>
    ((bytes as num? ?? 0) / (1024 * 1024)).toStringAsFixed(1);

String _when(Object? iso) {
  final d = DateTime.tryParse(iso as String? ?? '')?.toLocal();
  if (d == null) return '—';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// "Actualizaciones de la Caja" (M30): upload a new version, withdraw one,
/// and see which tablets have it.
class AppUpdatesDialog extends ConsumerStatefulWidget {
  const AppUpdatesDialog({super.key});

  @override
  ConsumerState<AppUpdatesDialog> createState() => _AppUpdatesDialogState();
}

class _AppUpdatesDialogState extends ConsumerState<AppUpdatesDialog> {
  bool _busy = false;
  double? _progress;

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _upload() async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await ref.read(apkPickerProvider)();
    if (picked == null || !mounted) return;
    setState(() {
      _busy = true;
      _progress = 0;
    });
    try {
      await ref
          .read(dioProvider)
          .post<void>(
            '/v1/app-releases',
            data: FormData.fromMap({
              'file': MultipartFile.fromBytes(
                picked.bytes,
                filename: picked.name,
              ),
            }),
            onSendProgress: (sent, total) {
              if (total > 0 && mounted) {
                setState(() => _progress = sent / total);
              }
            },
            options: Options(
              sendTimeout: const Duration(minutes: 10),
              receiveTimeout: const Duration(minutes: 5),
            ),
          );
      ref.invalidate(appReleasesProvider);
      _snack(l10n.updUploaded);
    } catch (e) {
      final code = apiErrorCode(e);
      _snack(
        code == 'RELEASE_EXISTS'
            ? l10n.updExists
            : code == 'VALIDATION_FAILED'
            ? l10n.updNotApk
            : commonAdminError(l10n, e),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  Future<void> _setActive(Map r, bool active) async {
    final l10n = AppLocalizations.of(context)!;
    if (!active) {
      final ok = await confirmAdminAction(
        context,
        title: l10n.updWithdrawTitle(r['versionName'] as String),
        message: l10n.updWithdrawMessage,
        confirmLabel: l10n.updWithdraw,
      );
      if (!ok) return;
    }
    try {
      await ref
          .read(dioProvider)
          .post<void>(
            '/v1/app-releases/${r['id']}/active',
            data: {'active': active},
          );
      ref.invalidate(appReleasesProvider);
    } catch (e) {
      _snack(commonAdminError(l10n, e));
    }
  }

  String _status(AppLocalizations l10n, Map d) {
    if (d['upToDate'] == true) return l10n.updUpToDate;
    return switch (d['updateStatus']) {
      'downloading' => l10n.updDownloading,
      'waiting' => l10n.updWaiting,
      'installing' => l10n.updInstalling,
      'failed' => l10n.updFailed((d['updateMessage'] as String?) ?? ''),
      _ => l10n.updPending,
    };
  }

  Color _statusColor(Map d) => d['upToDate'] == true
      ? BoColors.success
      : d['updateStatus'] == 'failed'
      ? BoColors.danger
      : BoColors.warning;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final data = ref.watch(appReleasesProvider);
    return AlertDialog(
      title: Text(l10n.updTitle),
      content: SizedBox(
        width: 760,
        child: data.when(
          loading: () => const SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text(commonAdminError(l10n, e)),
          data: (d) {
            final latest = d['latest'] as Map?;
            final releases = (d['releases'] as List? ?? const []).cast<Map>();
            final devices = (d['devices'] as List? ?? const []).cast<Map>();
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.updHow,
                    style: const TextStyle(color: BoColors.muted),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          latest == null
                              ? l10n.updNone
                              : l10n.updLatest(
                                  latest['versionName'] as String,
                                  (latest['versionCode'] as num).toString(),
                                ),
                          key: const Key('upd-latest'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      FilledButton.icon(
                        key: const Key('upd-upload'),
                        icon: const Icon(Icons.upload_file),
                        label: Text(l10n.updUpload),
                        onPressed: _busy ? null : _upload,
                      ),
                    ],
                  ),
                  if (_progress != null) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _progress),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    l10n.updTablets,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  if (devices.isEmpty) Text(l10n.updNoTablets),
                  for (final dev in devices)
                    ListTile(
                      key: Key('upd-device-${dev['id']}'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.tablet_android),
                      title: Text(
                        l10n.updDeviceTitle(
                          dev['name'] as String,
                          dev['branchName'] as String,
                        ),
                      ),
                      subtitle: Text(
                        l10n.updDeviceLine(
                          (dev['appVersion'] as String?) ?? '—',
                          _when(dev['lastSeenAt']),
                        ),
                      ),
                      trailing: Text(
                        _status(l10n, dev),
                        key: Key('upd-status-${dev['id']}'),
                        style: TextStyle(
                          color: _statusColor(dev),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.updVersions,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  for (final r in releases)
                    ListTile(
                      key: Key('upd-release-${r['id']}'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        l10n.updVersionLine(
                          r['versionName'] as String,
                          (r['versionCode'] as num).toString(),
                          _mb(r['sizeBytes']),
                        ),
                      ),
                      subtitle: Text(
                        r['active'] == true
                            ? _when(r['createdAt'])
                            : l10n.updWithdrawn,
                      ),
                      trailing: r['active'] == true
                          ? TextButton(
                              key: Key('upd-withdraw-${r['id']}'),
                              onPressed: () => _setActive(r, false),
                              child: Text(l10n.updWithdraw),
                            )
                          : TextButton(
                              onPressed: () => _setActive(r, true),
                              child: Text(l10n.updRestore),
                            ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => ref.invalidate(appReleasesProvider),
          child: Text(l10n.commonRefresh),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonClose),
        ),
      ],
    );
  }
}
