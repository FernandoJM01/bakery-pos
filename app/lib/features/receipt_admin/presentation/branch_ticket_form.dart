import 'package:bakery_pos/core/theme/app_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/printing/data/receipt_settings_api.dart';
import 'package:bakery_pos/features/printing/domain/business_info.dart';
import 'package:bakery_pos/features/printing/presentation/receipt_design_editor.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One branch's ticket (M28): its own address and phone, and for the name,
/// the footer and the design, logo and QR, "the same as the company" or
/// its own. The preview is the ticket that branch's tills print.
class BranchTicketForm extends ConsumerStatefulWidget {
  const BranchTicketForm({super.key, required this.branchId});

  final String branchId;

  @override
  ConsumerState<BranchTicketForm> createState() => _BranchTicketFormState();
}

class _BranchTicketFormState extends ConsumerState<BranchTicketForm> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _trade = TextEditingController();
  final _footer = TextEditingController();
  BranchTicket? _loaded;
  bool _ownTrade = false;
  bool _ownFooter = false;
  bool _ownStyle = false;
  late BusinessInfo _style;
  ReceiptLogo? _loadedLogo;
  Object? _error;
  bool _saving = false;

  List<TextEditingController> get _fields => [
    _address,
    _phone,
    _trade,
    _footer,
  ];

  @override
  void initState() {
    super.initState();
    for (final c in _fields) {
      c.addListener(() => setState(() {}));
    }
    _load();
  }

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final t = await ref
          .read(receiptSettingsApiProvider)
          .fetchBranch(widget.branchId);
      if (!mounted) return;
      _address.text = t.address;
      _phone.text = t.phone;
      _trade.text = t.tradeName ?? t.company.tradeName;
      _footer.text = t.footer ?? t.company.footer;
      setState(() {
        _loaded = t;
        _ownTrade = t.tradeName != null;
        _ownFooter = t.footer != null;
        _ownStyle = t.ownStyle;
        _style = t.company.copyWith(
          design: t.design,
          qrUrl: t.qrUrl,
          logo: () => t.logo,
        );
        _loadedLogo = t.logo;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// What this branch's tills print, as the form stands.
  BusinessInfo get _effective {
    final company = _loaded!.company;
    final style = _ownStyle ? _style : company;
    return company.copyWith(
      tradeName: _ownTrade && _trade.text.trim().isNotEmpty
          ? _trade.text.trim()
          : company.tradeName,
      footer: _ownFooter && _footer.text.trim().isNotEmpty
          ? _footer.text.trim()
          : company.footer,
      branchAddress: _address.text.trim(),
      branchPhone: _phone.text.trim(),
      design: style.design,
      qrUrl: style.qrUrl,
      logo: () => style.logo,
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(receiptSettingsApiProvider)
          .saveBranch(
            widget.branchId,
            address: _address.text.trim(),
            phone: _phone.text.trim(),
            tradeName: _ownTrade ? _trade.text.trim() : null,
            footer: _ownFooter ? _footer.text.trim() : null,
            ownStyle: _ownStyle,
            style: _style,
            logoChanged: _ownStyle && !identical(_style.logo, _loadedLogo),
          );
      if (_ownStyle) _loadedLogo = _style.logo;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.tkBranchSaved(_loaded!.name))),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _switch(String key, bool own, ValueChanged<bool> onChanged) {
    final l10n = AppLocalizations.of(context)!;
    return SegmentedButton<bool>(
      key: Key(key),
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: false, label: Text(l10n.tkSameAsCompany)),
        ButtonSegment(value: true, label: Text(l10n.tkOwn)),
      ],
      selected: {own},
      onSelectionChanged: (s) => setState(() => onChanged(s.first)),
    );
  }

  /// A name or footer: the company's in grey, or the branch's own field.
  Widget _choice({
    required String key,
    required String label,
    required bool own,
    required ValueChanged<bool> onOwn,
    required TextEditingController controller,
    required String companyValue,
    required int max,
  }) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          _switch('$key-own', own, onOwn),
          const SizedBox(height: 6),
          if (own)
            TextFormField(
              key: Key(key),
              controller: controller,
              maxLength: max,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.ltRequired : null,
            )
          else
            Text(
              l10n.tkCompanyValue(companyValue),
              key: Key('$key-company'),
              style: const TextStyle(color: AppColors.textMuted),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    if (_error != null) {
      return AdminErrorBanner(message: l10n.tkLoadError);
    }
    final t = _loaded;
    if (t == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.tkBranchData, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    key: const Key('tkb-address'),
                    controller: _address,
                    maxLength: 300,
                    decoration: InputDecoration(labelText: l10n.ltAddress),
                  ),
                  if (_address.text.trim().isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        l10n.tkBranchAddressMissing,
                        key: const Key('tkb-address-missing'),
                        style: const TextStyle(color: AppColors.alertRed),
                      ),
                    ),
                  TextFormField(
                    key: const Key('tkb-phone'),
                    controller: _phone,
                    maxLength: 30,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: l10n.ltPhone),
                  ),
                  const SizedBox(height: 12),
                  _choice(
                    key: 'tkb-trade',
                    label: l10n.ltTradeName,
                    own: _ownTrade,
                    onOwn: (v) => _ownTrade = v,
                    controller: _trade,
                    companyValue: t.company.tradeName,
                    max: 80,
                  ),
                  _choice(
                    key: 'tkb-footer',
                    label: l10n.ltFooter,
                    own: _ownFooter,
                    onOwn: (v) => _ownFooter = v,
                    controller: _footer,
                    companyValue: t.company.footer,
                    max: 160,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.paddingMedium),
          Text(l10n.tkStyle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _switch('tkb-style-own', _ownStyle, (v) => _ownStyle = v),
                  const SizedBox(height: 16),
                  ReceiptDesignEditor(
                    key: ValueKey('tkb-editor-$_ownStyle'),
                    value: _effective,
                    branch: t.name,
                    showControls: _ownStyle,
                    onChanged: (v) => setState(() => _style = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.paddingMedium),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              key: const Key('tkb-save'),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(l10n.commonSave),
            ),
          ),
        ],
      ),
    );
  }
}
