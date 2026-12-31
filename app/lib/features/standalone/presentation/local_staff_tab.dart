import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/onboarding/tutorials_api.dart';
import '../../auth/data/till_auth_service.dart';
import '../../onboarding/presentation/till_tours.dart';
import '../../staff/presentation/staff_news.dart';
import '../data/local_staff_repository.dart';
import '../domain/pin_hasher.dart';
import 'admin_widgets.dart';

String roleLabel(AppLocalizations l10n, String role) => switch (role) {
  'OWNER' => l10n.ltRoleOwner,
  'BRANCH_MANAGER' => l10n.ltRoleManager,
  'CASHIER' => l10n.ltRoleCashier,
  'BAKER' => l10n.ltRoleBaker,
  _ => role,
};

String roleHint(AppLocalizations l10n, String role) => switch (role) {
  'OWNER' => l10n.ltRoleOwnerHint,
  'BRANCH_MANAGER' => l10n.ltRoleManagerHint,
  'BAKER' => l10n.ltRoleBakerHint,
  _ => l10n.ltRoleCashierHint,
};

/// Empleados on a Light tablet (M27).
class LocalStaffTab extends ConsumerStatefulWidget {
  const LocalStaffTab({super.key});

  @override
  ConsumerState<LocalStaffTab> createState() => _LocalStaffTabState();
}

class _LocalStaffTabState extends ConsumerState<LocalStaffTab> {
  List<StaffEntry>? _staff;

  /// Who has seen this release's «Novedades» on this tablet.
  Set<String> _newsSeen = const {};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await ref.read(localStaffRepositoryProvider).all();
    final tutorials = ref.read(tillTutorialsProvider);
    final seen = <String>{
      for (final s in list)
        if (await tutorials.seenHere(s.id, Tutorials.tillNews)) s.id,
    };
    if (mounted) {
      setState(() {
        _staff = list;
        _newsSeen = seen;
      });
    }
  }

  Future<void> _edit([StaffEntry? s]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => StaffEditDialog(staff: s),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final staff = _staff;
    final me = ref.watch(tillSessionProvider)?.staff.id;
    return ListView(
      key: const Key('admin-staff'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.ltStaffHint,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              key: const Key('staff-add'),
              onPressed: () => _edit(),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(l10n.ltStaffAdd),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (staff != null) ...[
          Builder(
            builder: (_) {
              final people = staff.where((s) => newsAppliesTo(s.role)).toList();
              return StaffNewsSummary(
                seen: people.where((s) => _newsSeen.contains(s.id)).length,
                total: people.length,
              );
            },
          ),
          const SizedBox(height: 14),
        ],
        if (staff == null)
          const Center(child: CircularProgressIndicator())
        else
          AdminPanel(
            title: l10n.ltStaffCount(staff.length),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final s in staff)
                  InkWell(
                    key: Key('staff-${s.id}'),
                    onTap: () => _edit(s),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppColors.surfaceElevated),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.amberGlow,
                            foregroundColor: AppColors.primaryAmberHover,
                            child: Text(
                              s.displayName.isEmpty
                                  ? '?'
                                  : s.displayName.characters.first
                                        .toUpperCase(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.id == me
                                      ? l10n.ltStaffYou(s.displayName)
                                      : s.displayName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  roleHint(l10n, s.role),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StaffNewsChip(
                            key: Key('staff-news-${s.id}'),
                            role: s.role,
                            seen: _newsSeen.contains(s.id),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: s.role == 'OWNER'
                                  ? AppColors.amberGlow
                                  : AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              roleLabel(l10n, s.role),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: s.role == 'OWNER'
                                    ? AppColors.primaryAmberHover
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Add or edit someone: name, role and PIN.
class StaffEditDialog extends ConsumerStatefulWidget {
  const StaffEditDialog({super.key, this.staff});

  final StaffEntry? staff;

  @override
  ConsumerState<StaffEditDialog> createState() => _StaffEditDialogState();
}

class _StaffEditDialogState extends ConsumerState<StaffEditDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.staff?.displayName);
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();
  late String _role = widget.staff?.role ?? 'CASHIER';
  late bool _changePin = widget.staff == null;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _pin.dispose();
    _pin2.dispose();
    super.dispose();
  }

  String _message(AppLocalizations l10n, LocalStaffException e) =>
      switch (e.code) {
        'lastOwner' => l10n.ltStaffLastOwner,
        'self' => l10n.ltStaffSelf,
        _ => l10n.ltSetupFailed,
      };

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_form.currentState!.validate()) return;
    final me = ref.read(tillSessionProvider)?.staff.id ?? '';
    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = ref.read(localStaffRepositoryProvider);
    try {
      if (widget.staff == null) {
        await repo.add(name: _name.text, role: _role, pin: _pin.text);
      } else {
        await repo.update(
          widget.staff!.id,
          name: _name.text,
          role: _role,
          pin: _changePin ? _pin.text : null,
          byStaffId: me,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on LocalStaffException catch (e) {
      if (mounted) setState(() => _error = _message(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context)!;
    final s = widget.staff!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.ltStaffRemoveTitle(s.displayName)),
        content: Text(l10n.ltStaffRemoveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('staff-remove-confirm'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.ltStaffRemove),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(localStaffRepositoryProvider)
          .remove(
            s.id,
            byStaffId: ref.read(tillSessionProvider)?.staff.id ?? '',
          );
      if (mounted) Navigator.of(context).pop(true);
    } on LocalStaffException catch (e) {
      if (mounted) setState(() => _error = _message(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final editing = widget.staff != null;
    String? pinRule(String? v) => validPin(v ?? '') ? null : l10n.ltPinRule;
    return AlertDialog(
      key: const Key('staff-dialog'),
      title: Text(editing ? l10n.ltStaffEdit : l10n.ltStaffAdd),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('staff-name'),
                controller: _name,
                maxLength: 40,
                decoration: InputDecoration(labelText: l10n.ltStaffName),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l10n.ltRequired : null,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.ltStaffRole,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              for (final r in localRoles)
                RadioListTile<String>(
                  key: Key('staff-role-$r'),
                  value: r,
                  // ignore: deprecated_member_use
                  groupValue: _role,
                  // ignore: deprecated_member_use
                  onChanged: (v) => setState(() => _role = v!),
                  title: Text(roleLabel(l10n, r)),
                  subtitle: Text(roleHint(l10n, r)),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              if (editing)
                SwitchListTile(
                  key: const Key('staff-change-pin'),
                  value: _changePin,
                  onChanged: (v) => setState(() => _changePin = v),
                  title: Text(l10n.ltStaffChangePin),
                  contentPadding: EdgeInsets.zero,
                ),
              if (_changePin) ...[
                TextFormField(
                  key: const Key('staff-pin'),
                  controller: _pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(labelText: l10n.ltPin),
                  validator: pinRule,
                ),
                TextFormField(
                  key: const Key('staff-pin2'),
                  controller: _pin2,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(labelText: l10n.ltPinAgain),
                  validator: (v) =>
                      pinRule(v) ??
                      (v != _pin.text ? l10n.ltPinMismatch : null),
                ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _error!,
                    key: const Key('staff-error'),
                    style: const TextStyle(color: AppColors.alertRed),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (editing)
          TextButton(
            key: const Key('staff-remove'),
            style: TextButton.styleFrom(foregroundColor: AppColors.alertRed),
            onPressed: _saving ? null : _remove,
            child: Text(l10n.ltStaffRemove),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('staff-save'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
