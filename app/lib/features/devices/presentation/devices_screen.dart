import 'package:bakery_pos/core/api/generated/models/device.dart';
import 'package:bakery_pos/core/api/generated/models/device_create.dart';
import 'package:bakery_pos/core/api/generated/models/device_enrollment.dart';
import 'package:bakery_pos/core/api/generated/models/device_status.dart';
import 'package:bakery_pos/core/api/generated/models/device_type.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/backoffice/common/admin_views.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/features/devices/data/devices_admin_service.dart';
import 'package:bakery_pos/features/devices/presentation/app_updates_dialog.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/license_api.dart';
import 'kiosk_qr_dialog.dart';
import '../../../core/router/app_router.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String deviceTypeLabel(DeviceType type, AppLocalizations l10n) =>
    type == DeviceType.production
    ? l10n.deviceTypeProduction
    : l10n.deviceTypeTill;

class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  String? _branchId;
  bool _showRevoked = false;

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _newCode(Device d) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await confirmAdminAction(
      context,
      title: l10n.deviceNewCodeTitle(d.name),
      message: l10n.deviceNewCodeMessage,
      confirmLabel: l10n.deviceNewCode,
    );
    if (!ok || !mounted) return;
    try {
      final enrollment = await ref
          .read(devicesAdminProvider.notifier)
          .newCode(d.id);
      if (mounted) await showEnrollmentCode(context, enrollment);
    } catch (e) {
      _snack(commonAdminError(l10n, e));
    }
  }

  Future<void> _revoke(Device d) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await confirmAdminAction(
      context,
      title: l10n.deviceRevokeTitle(d.name),
      message: l10n.deviceRevokeMessage,
      confirmLabel: l10n.deviceRevoke,
    );
    if (!ok) return;
    try {
      await ref.read(devicesAdminProvider.notifier).revoke(d.id);
      ref.invalidate(licenseProvider);
      _snack(l10n.deviceRevoked);
    } catch (e) {
      _snack(commonAdminError(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final devicesState = ref.watch(devicesAdminProvider);
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final branchNames = {for (final b in branches) b.id: b.name};

    return Scaffold(
      appBar: adminSectionBar(
        context,

        title: Text(l10n.devicesTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppDimensions.paddingSmall),
            child: OutlinedButton.icon(
              key: const Key('app-updates-button'),
              icon: const Icon(Icons.system_update_alt),
              label: Text(l10n.updOpen),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const AppUpdatesDialog(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppDimensions.paddingSmall),
            child: OutlinedButton.icon(
              key: const Key('devices-download-button'),
              icon: const Icon(Icons.qr_code_2_rounded),
              label: Text(l10n.devicesDownload),
              onPressed: () => context.go(AppRoutes.download),
            ),
          ),
          IconButton(
            key: const Key('refresh-devices-button'),
            icon: const Icon(Icons.refresh),
            tooltip: l10n.commonRefresh,
            onPressed: () => ref.read(devicesAdminProvider.notifier).refresh(),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppDimensions.paddingMedium),
            child: ElevatedButton.icon(
              key: const Key('create-device-button'),
              icon: const Icon(Icons.add),
              label: Text(l10n.deviceNew),
              onPressed: () async {
                final created = await showDialog<CreatedDevice>(
                  context: context,
                  builder: (_) => const DeviceCreateDialog(),
                );
                ref.invalidate(licenseProvider);
                if (created == null || !context.mounted) return;
                if (created.kiosk) {
                  await showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) =>
                        KioskQrDialog(enrollment: created.enrollment),
                  );
                } else {
                  await showEnrollmentCode(context, created.enrollment);
                }
              },
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: isAdminPhone(context)
                ? const EdgeInsets.fromLTRB(16, 12, 16, 12)
                : const EdgeInsets.all(AppDimensions.paddingMedium),
            child: AdminFilterBar(
              key: const Key('devices-filter-bar'),
              activeCount: (_branchId == null ? 0 : 1) + (_showRevoked ? 1 : 0),
              onClear: () => setState(() {
                _branchId = null;
                _showRevoked = false;
              }),
              builder: (_) => Wrap(
                spacing: AppDimensions.paddingMedium,
                runSpacing: AppDimensions.paddingMedium,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 240,
                    child: DropdownButtonFormField<String?>(
                      key: const Key('devices-branch-filter'),
                      initialValue: _branchId,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l10n.staffBranch),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l10n.allBranches),
                        ),
                        for (final b in branches)
                          DropdownMenuItem(value: b.id, child: Text(b.name)),
                      ],
                      onChanged: (v) => setState(() => _branchId = v),
                    ),
                  ),
                  FilterChip(
                    key: const Key('devices-show-revoked'),
                    label: Text(l10n.deviceShowRevoked),
                    selected: _showRevoked,
                    onSelected: (v) => setState(() => _showRevoked = v),
                  ),
                  const AdminViewToggle(section: 'devices'),
                ],
              ),
            ),
          ),
          const _LicenseBanner(),
          Expanded(
            child: devicesState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.devicesErrorLoading,
                      style: const TextStyle(color: BoColors.danger),
                    ),
                    const SizedBox(height: AppDimensions.paddingMedium),
                    ElevatedButton(
                      onPressed: () =>
                          ref.read(devicesAdminProvider.notifier).refresh(),
                      child: Text(l10n.commonRetry),
                    ),
                  ],
                ),
              ),
              data: (all) {
                final rows =
                    all
                        .where(
                          (d) =>
                              _showRevoked || d.status != DeviceStatus.revoked,
                        )
                        .where(
                          (d) => _branchId == null || d.branchId == _branchId,
                        )
                        .toList()
                      ..sort((a, b) => a.name.compareTo(b.name));
                if (rows.isEmpty) return Center(child: Text(l10n.devicesEmpty));
                if (isAdminPhone(context)) {
                  return ListView(
                    key: const Key('devices-list'),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      AdminTableFrame(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, d) in rows.indexed)
                              AdminListRow(
                                key: Key('device-row-${d.id}'),
                                showDivider: i > 0,
                                leading: _DeviceIcon(device: d, size: 40),
                                title: d.name,
                                subtitle: [
                                  branchNames[d.branchId] ?? '—',
                                  deviceTypeLabel(d.type, l10n),
                                  if (d.lastSeenAt != null)
                                    formatAdminDateTime(d.lastSeenAt!),
                                ].join(' · '),
                                trailingBelow: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _statusChip(d.status, l10n),
                                    ..._actions(d, l10n),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                if (ref.watch(adminViewProvider('devices')) ==
                    AdminView.cards) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.paddingMedium,
                      0,
                      AppDimensions.paddingMedium,
                      AppDimensions.paddingMedium,
                    ),
                    child: AdminCardGrid(
                      itemCount: rows.length,
                      minCardWidth: 280,
                      cardHeight: 284,
                      itemBuilder: (context, i) =>
                          _card(rows[i], branchNames[rows[i].branchId], l10n),
                    ),
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.paddingMedium,
                  ),
                  child: AdminTableFrame(
                    child: AdminTableScroll(
                      child: DataTable(
                        key: const Key('devices-table'),
                        columns: [
                          DataColumn(label: Text(l10n.deviceName)),
                          DataColumn(label: Text(l10n.staffBranch)),
                          DataColumn(label: Text(l10n.deviceType)),
                          DataColumn(label: Text(l10n.deviceFolioPrefix)),
                          DataColumn(label: Text(l10n.branchesStatus)),
                          DataColumn(label: Text(l10n.deviceLastSeen)),
                          const DataColumn(label: SizedBox.shrink()),
                        ],
                        rows: [
                          for (final d in rows)
                            DataRow(
                              cells: [
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _DeviceIcon(device: d, size: 36),
                                      const SizedBox(width: 12),
                                      Text(
                                        d.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(Text(branchNames[d.branchId] ?? '—')),
                                DataCell(Text(deviceTypeLabel(d.type, l10n))),
                                DataCell(Text(d.folioPrefix ?? '—')),
                                DataCell(_statusChip(d.status, l10n)),
                                DataCell(
                                  Text(
                                    d.lastSeenAt == null
                                        ? '—'
                                        : formatAdminDateTime(d.lastSeenAt!),
                                  ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: _actions(d, l10n),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions(Device d, AppLocalizations l10n) => [
    if (d.status == DeviceStatus.pending)
      TextButton(
        key: Key('new-code-${d.id}'),
        onPressed: () => _newCode(d),
        child: Text(l10n.deviceNewCode),
      ),
    if (d.status != DeviceStatus.revoked)
      TextButton(
        key: Key('revoke-${d.id}'),
        style: TextButton.styleFrom(foregroundColor: BoColors.danger),
        onPressed: () => _revoke(d),
        child: Text(l10n.deviceRevoke),
      ),
  ];

  /// A device as a card: its kind, status, branch, type, folio prefix and
  /// when it last connected, with the same actions as the table.
  Widget _card(Device d, String? branch, AppLocalizations l10n) {
    Widget fact(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: BoColors.muted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: BoColors.ink,
            ),
          ),
        ],
      ),
    );
    return AdminCard(
      key: Key('device-card-${d.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DeviceIcon(device: d, size: 48),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: _statusChip(d.status, l10n),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            d.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: BoColors.ink,
            ),
          ),
          Text(
            branch ?? '—',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, color: BoColors.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              fact(l10n.deviceType, deviceTypeLabel(d.type, l10n)),
              fact(l10n.deviceFolioPrefix, d.folioPrefix ?? '—'),
            ],
          ),
          const Spacer(),
          const Divider(height: 12),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 15,
                color: BoColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  d.lastSeenAt == null
                      ? '—'
                      : formatAdminDateTime(d.lastSeenAt!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
                ),
              ),
            ],
          ),
          SizedBox(
            height: 40,
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(children: _actions(d, l10n)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(DeviceStatus status, AppLocalizations l10n) {
    switch (status) {
      case DeviceStatus.active:
        return AdminStatusChip(
          label: l10n.deviceStatusActive,
          tone: BoTone.success,
        );
      case DeviceStatus.pending:
        return AdminStatusChip(
          label: l10n.deviceStatusPending,
          tone: BoTone.warning,
        );
      default:
        return AdminStatusChip(
          label: l10n.deviceStatusRevoked,
          tone: BoTone.neutral,
        );
    }
  }
}

/// What the create dialog made, and whether to show the kiosk QR for it.
class CreatedDevice {
  const CreatedDevice(this.enrollment, {required this.kiosk});

  final DeviceEnrollment enrollment;
  final bool kiosk;
}

class DeviceCreateDialog extends ConsumerStatefulWidget {
  const DeviceCreateDialog({super.key});

  @override
  ConsumerState<DeviceCreateDialog> createState() => _DeviceCreateDialogState();
}

class _DeviceCreateDialogState extends ConsumerState<DeviceCreateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  String? _branchId;
  DeviceType _type = DeviceType.till;
  // The kiosk QR is still being tried out; the code is the usual way.
  bool _kiosk = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final enrollment = await ref
          .read(devicesAdminProvider.notifier)
          .create(
            DeviceCreate(
              branchId: _branchId!,
              name: _name.text.trim(),
              type: _type,
            ),
          );
      if (mounted) {
        Navigator.of(context).pop(
          CreatedDevice(enrollment, kiosk: _type == DeviceType.till && _kiosk),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          // The server answers 400 for an inactive branch.
          _error = isLicenseLimit(e)
              ? (_type == DeviceType.till
                    ? l10n.licenseLimitTill
                    : l10n.licenseLimitPhone)
              : apiErrorCode(e) == 'VALIDATION_FAILED'
              ? l10n.deviceBranchInactive
              : commonAdminError(l10n, e);
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final branches = (ref.watch(branchesServiceProvider).value ?? const [])
        .where((b) => b.isActive)
        .toList();
    return AlertDialog(
      title: Text(l10n.deviceNew),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, minWidth: 380),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) AdminErrorBanner(message: _error!),
              DropdownButtonFormField<String>(
                key: const Key('device-branch-input'),
                initialValue: _branchId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.staffBranch),
                items: [
                  for (final b in branches)
                    DropdownMenuItem(value: b.id, child: Text(b.name)),
                ],
                validator: (v) => v == null ? l10n.deviceBranchRequired : null,
                onChanged: (v) => setState(() => _branchId = v),
              ),
              const SizedBox(height: AppDimensions.paddingMedium),
              TextFormField(
                key: const Key('device-name-input'),
                controller: _name,
                decoration: InputDecoration(
                  labelText: l10n.deviceName,
                  helperText: l10n.deviceNameHelp,
                ),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  return t.isEmpty || t.length > 60
                      ? l10n.deviceNameInvalid
                      : null;
                },
              ),
              const SizedBox(height: AppDimensions.paddingMedium),
              SegmentedButton<DeviceType>(
                key: const Key('device-type-input'),
                segments: [
                  for (final t in DeviceType.$valuesDefined)
                    ButtonSegment(
                      value: t,
                      label: Text(deviceTypeLabel(t, l10n)),
                    ),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              if (_type == DeviceType.till)
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppDimensions.paddingSmall,
                  ),
                  child: Text(
                    l10n.deviceTillHint,
                    style: const TextStyle(color: BoColors.muted),
                  ),
                ),
              if (_type == DeviceType.till)
                CheckboxListTile(
                  key: const Key('device-kiosk-input'),
                  contentPadding: EdgeInsets.zero,
                  value: _kiosk,
                  onChanged: (v) => setState(() => _kiosk = v ?? false),
                  title: Text(l10n.kioskQrOption),
                  subtitle: Text(l10n.kioskQrOptionHint),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppDimensions.paddingSmall,
                  ),
                  child: Text(
                    l10n.devicePhoneHint,
                    style: const TextStyle(color: BoColors.muted),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('cancel-button'),
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          key: const Key('save-device-button'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.deviceCreateAndGetCode),
        ),
      ],
    );
  }
}

/// Shows an enrollment code once. The code is never stored in the back office.
Future<void> showEnrollmentCode(
  BuildContext context,
  DeviceEnrollment enrollment,
) {
  final l10n = AppLocalizations.of(context)!;
  final code = enrollment.enrollmentCode;
  final pretty = '${code.substring(0, 4)} ${code.substring(4)}';
  final expires = formatAdminTime(enrollment.expiresAt);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(l10n.deviceCodeTitle(enrollment.device.name)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(
              pretty,
              key: const Key('enrollment-code'),
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.bold,
                letterSpacing: 6,
                color: BoColors.accent,
              ),
            ),
            const SizedBox(height: AppDimensions.paddingMedium),
            Text(
              l10n.deviceCodeInstructions(expires),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          key: const Key('copy-code-button'),
          icon: const Icon(Icons.copy),
          label: Text(l10n.deviceCopyCode),
          onPressed: () => Clipboard.setData(ClipboardData(text: code)),
        ),
        ElevatedButton(
          key: const Key('code-done-button'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.deviceCodeDone),
        ),
      ],
    ),
  );
}

/// The device's kind on a soft tile, with a dot that is green while it is
/// active and grey otherwise.
class _DeviceIcon extends StatelessWidget {
  const _DeviceIcon({required this.device, required this.size});

  final Device device;
  final double size;

  @override
  Widget build(BuildContext context) {
    final revoked = device.status == DeviceStatus.revoked;
    final dot = size / 3.6;
    return SizedBox(
      width: size + 3,
      height: size + 3,
      child: Stack(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: revoked ? BoColors.hover : BoColors.accentSoft,
              borderRadius: BorderRadius.circular(size * 0.28),
            ),
            child: Icon(
              device.type == DeviceType.till
                  ? Icons.tablet_android_rounded
                  : Icons.bakery_dining_outlined,
              size: size * 0.5,
              color: revoked ? BoColors.muted : BoColors.accentInk,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: dot,
              height: dot,
              decoration: BoxDecoration(
                color: device.status == DeviceStatus.active
                    ? BoColors.successDot
                    : BoColors.neutralDot,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How much of the licence is in use: tills (and production phones).
class _LicenseBanner extends ConsumerWidget {
  const _LicenseBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final license = ref.watch(licenseProvider).value;
    if (license == null) return const SizedBox.shrink();
    final warn = !license.valid || license.tillsFull;
    final parts = [
      if (license.customer != null) l10n.licenseCustomer(license.customer!),
      if (license.tills != null)
        l10n.licenseTills(license.tillsUsed, license.tills!)
      else
        l10n.licenseTillsUnlimited(license.tillsUsed),
      if (license.productionDevices != null)
        l10n.licensePhones(license.productionUsed, license.productionDevices!)
      else
        l10n.licensePhonesUnlimited(license.productionUsed),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.paddingMedium,
        0,
        AppDimensions.paddingMedium,
        AppDimensions.paddingMedium,
      ),
      child: Container(
        key: const Key('devices-license'),
        padding: const EdgeInsets.all(AppDimensions.paddingMedium),
        decoration: BoxDecoration(
          color: warn
              ? BoColors.warning.withValues(alpha: 0.10)
              : BoColors.accent.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              warn ? Icons.info_outline : Icons.verified_outlined,
              color: warn ? BoColors.warning : BoColors.accent,
              size: 20,
            ),
            const SizedBox(width: AppDimensions.paddingSmall),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parts.join('  ·  '),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (!license.valid)
                    Text(l10n.licenseMissing)
                  else if (license.tillsFull)
                    Text(l10n.licenseTillsFull),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
