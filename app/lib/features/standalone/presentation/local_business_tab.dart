import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/edition/edition.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../printing/domain/business_info.dart';
import '../../printing/presentation/receipt_design_editor.dart';
import '../../auth/data/till_auth_service.dart';
import '../../stock/data/stock_repository.dart';
import '../data/local_backup_service.dart';
import '../data/standalone_setup.dart';
import 'admin_widgets.dart';

/// Datos del negocio (M27): what the ticket prints.
class LocalBusinessTab extends ConsumerStatefulWidget {
  const LocalBusinessTab({super.key});

  @override
  ConsumerState<LocalBusinessTab> createState() => _LocalBusinessTabState();
}

class _LocalBusinessTabState extends ConsumerState<LocalBusinessTab> {
  final _form = GlobalKey<FormState>();
  late final BusinessInfo _start = ref.read(businessInfoProvider);
  late final _trade = TextEditingController(text: _start.tradeName);
  late final _legal = TextEditingController(text: _start.legalName);
  late final _rfc = TextEditingController(text: _start.rfc);
  late final _address = TextEditingController(text: _start.branchAddress);
  late final _phone = TextEditingController(text: _start.branchPhone);
  late final _footer = TextEditingController(text: _start.footer);
  final _branch = TextEditingController();
  bool _saving = false;

  /// The design, QR and logo as the editor leaves them (M28).
  late BusinessInfo _style = _start;

  /// What the ticket prints with the fields as they are now typed.
  BusinessInfo get _current => _style.copyWith(
    tradeName: _trade.text.trim().isEmpty
        ? _start.tradeName
        : _trade.text.trim(),
    legalName: _legal.text.trim(),
    rfc: _rfc.text.trim().toUpperCase(),
    branchAddress: _address.text.trim(),
    branchPhone: _phone.text.trim(),
    footer: _footer.text.trim().isEmpty
        ? BusinessInfo.demo.footer
        : _footer.text.trim(),
  );

  void _changed() => setState(() {});

  @override
  void initState() {
    super.initState();
    for (final c in [
      _trade,
      _legal,
      _rfc,
      _address,
      _phone,
      _footer,
      _branch,
    ]) {
      c.addListener(_changed);
    }
    ref.read(secureStorageProvider).getEnrolledBranchName().then((n) {
      if (mounted && n != null) _branch.text = n;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _trade,
      _legal,
      _rfc,
      _address,
      _phone,
      _footer,
      _branch,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final info = _current;
    await ref
        .read(tillDatabaseProvider)
        .setSessionValue(businessInfoKey, jsonEncode(info.toJson()));
    ref.read(businessInfoProvider.notifier).set(info);
    if (_branch.text.trim().isNotEmpty) {
      final db = ref.read(tillDatabaseProvider);
      final raw = await db.getSessionValue(standaloneBranchKey);
      if (raw != null) {
        final branch = jsonDecode(raw) as Map<String, dynamic>
          ..['name'] = _branch.text.trim();
        await db.setSessionValue(standaloneBranchKey, jsonEncode(branch));
      }
      await ref.read(secureStorageProvider).saveBranchName(_branch.text.trim());
      ref.invalidate(enrolledBranchNameProvider);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.ltBusinessSaved)));
  }

  Widget _field(
    String key,
    TextEditingController c,
    String label, {
    bool required = false,
    int max = 80,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: TextFormField(
      key: Key(key),
      controller: c,
      maxLength: max,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty)
                ? AppLocalizations.of(context)!.ltRequired
                : null
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListView(
      key: const Key('admin-business'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        const _ProductionSwitch(),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: AdminPanel(
              title: l10n.ltBusinessTitle,
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.ltBusinessHint,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      'biz-trade',
                      _trade,
                      l10n.ltTradeName,
                      required: true,
                      max: 60,
                    ),
                    _field('biz-branch', _branch, l10n.ltBranchName, max: 40),
                    _field('biz-legal', _legal, l10n.ltLegalName),
                    _field('biz-rfc', _rfc, l10n.ltRfc, max: 13),
                    _field('biz-address', _address, l10n.ltAddress, max: 160),
                    _field(
                      'biz-phone',
                      _phone,
                      l10n.ltPhone,
                      max: 20,
                      keyboard: TextInputType.phone,
                    ),
                    _field('biz-footer', _footer, l10n.ltFooter),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: AdminPanel(
              title: l10n.tkTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.tkHintLight,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  ReceiptDesignEditor(
                    value: _current,
                    branch: _branch.text.trim().isEmpty
                        ? null
                        : _branch.text.trim(),
                    onChanged: (v) => setState(() => _style = v),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                key: const Key('biz-save'),
                onPressed: _saving ? null : _save,
                child: Text(l10n.commonSave),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Producción on a Light tablet (M27): off by default, since one tablet at
/// the counter rarely has time to record every batch.
class _ProductionSwitch extends ConsumerWidget {
  const _ProductionSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final on = ref.watch(lightProductionProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: AdminPanel(
          title: l10n.navProduction,
          child: SwitchListTile(
            key: const Key('light-production'),
            contentPadding: EdgeInsets.zero,
            value: on,
            title: Text(l10n.ltProductionTitle),
            subtitle: Text(
              l10n.ltProductionHint,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            onChanged: (v) => setLightProduction(ref, v),
          ),
        ),
      ),
    );
  }
}

/// Turns Producción on or off on a Light tablet and rewrites the roles so
/// the change shows at once.
Future<void> setLightProduction(WidgetRef ref, bool on) async {
  final db = ref.read(tillDatabaseProvider);
  await db.setSessionValue(lightProductionKey, on ? 'true' : 'false');
  ref.read(lightProductionProvider.notifier).set(on);
  await applyLightRoles(db, ref.read(capabilitiesProvider));
  await ref.read(tillSessionProvider.notifier).reloadLocalPermissions();
  ref.invalidate(stockViewProvider);
}
