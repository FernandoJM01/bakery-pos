import 'package:bakery_pos/core/theme/app_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/printing/data/receipt_settings_api.dart';
import 'package:bakery_pos/features/printing/domain/business_info.dart';
import 'package:bakery_pos/features/printing/presentation/receipt_design_editor.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ticket (M28): the business details the ticket prints, its design, the
/// logo and the QR, with the ticket drawn as it will print. Saved on the
/// server; the tills pick it up when they sync.
class ReceiptSettingsScreen extends ConsumerStatefulWidget {
  const ReceiptSettingsScreen({super.key});

  @override
  ConsumerState<ReceiptSettingsScreen> createState() =>
      _ReceiptSettingsScreenState();
}

class _ReceiptSettingsScreenState extends ConsumerState<ReceiptSettingsScreen> {
  final _form = GlobalKey<FormState>();
  final _trade = TextEditingController();
  final _legal = TextEditingController();
  final _rfc = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _footer = TextEditingController();
  BusinessInfo? _style;
  ReceiptLogo? _loadedLogo;
  Object? _error;
  bool _saving = false;

  List<TextEditingController> get _fields => [
    _trade,
    _legal,
    _rfc,
    _address,
    _phone,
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
      final (info, at) = await ref
          .read(receiptSettingsApiProvider)
          .fetchAdmin();
      if (!mounted) return;
      // Never saved: start from what the tills print today.
      final start = at == null ? BusinessInfo.demo : info;
      _trade.text = start.tradeName;
      _legal.text = start.legalName;
      _rfc.text = start.rfc;
      _address.text = start.branchAddress;
      _phone.text = start.branchPhone;
      _footer.text = start.footer;
      setState(() {
        _style = start;
        _loadedLogo = start.logo;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  BusinessInfo get _current => _style!.copyWith(
    tradeName: _trade.text.trim().isEmpty
        ? BusinessInfo.demo.tradeName
        : _trade.text.trim(),
    legalName: _legal.text.trim(),
    rfc: _rfc.text.trim().toUpperCase(),
    branchAddress: _address.text.trim(),
    branchPhone: _phone.text.trim(),
    footer: _footer.text.trim().isEmpty
        ? BusinessInfo.demo.footer
        : _footer.text.trim(),
  );

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final info = _current;
    try {
      await ref
          .read(receiptSettingsApiProvider)
          .save(info, logoChanged: !identical(info.logo, _loadedLogo));
      _loadedLogo = info.logo;
      messenger.showSnackBar(SnackBar(content: Text(l10n.tkSaved)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    String key,
    TextEditingController c,
    String label, {
    bool required = false,
    int max = 80,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: TextFormField(
      key: Key(key),
      controller: c,
      maxLength: max,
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tkTitle)),
      body: _error != null
          ? Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingMedium),
              child: AdminErrorBanner(message: l10n.tkLoadError),
            )
          : _style == null
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                key: const Key('receipt-settings'),
                padding: const EdgeInsets.all(AppDimensions.paddingMedium),
                children: [
                  Text(
                    l10n.tkHint,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: AppDimensions.paddingMedium),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ReceiptDesignEditor(
                        value: _current,
                        onChanged: (v) => setState(() => _style = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.paddingMedium),
                  Text(l10n.tkBusiness, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _field(
                            'tk-trade',
                            _trade,
                            l10n.ltTradeName,
                            required: true,
                            max: 80,
                          ),
                          _field(
                            'tk-legal',
                            _legal,
                            l10n.ltLegalName,
                            max: 120,
                          ),
                          _field('tk-rfc', _rfc, l10n.ltRfc, max: 13),
                          _field(
                            'tk-address',
                            _address,
                            l10n.ltAddress,
                            max: 200,
                          ),
                          _field('tk-phone', _phone, l10n.ltPhone, max: 30),
                          _field('tk-footer', _footer, l10n.ltFooter, max: 160),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.paddingMedium),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      key: const Key('tk-save'),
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
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
