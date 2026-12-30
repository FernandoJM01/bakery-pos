import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../backoffice/common/admin_ui.dart';
import '../data/cash_settings_api.dart';
import '../domain/cash_rules.dart';

/// «Lo que el cajero puede hacer sin PIN» (Caja sin PIN, 30 Dec 2026): the
/// owner's toggles and limits, and the merma limits, in one place. The
/// back office saves them on the server; Light on the tablet.
class CashRulesForm extends StatefulWidget {
  const CashRulesForm({
    super.key,
    required this.initial,
    required this.onSave,
    this.light = false,
  });

  final CashRules initial;

  /// Saves; returns an error to show, or null.
  final Future<String?> Function(CashRules rules) onSave;

  /// On a Light tablet: says Administrar instead of Turnos.
  final bool light;

  @override
  State<CashRulesForm> createState() => _CashRulesFormState();
}

class _CashRulesFormState extends State<CashRulesForm> {
  late CashRules _rules = widget.initial;
  late final _limit = TextEditingController(
    text: centsToInput(widget.initial.cashOutNoPinLimitCents),
  );
  late final _pieces = TextEditingController(
    text: '${widget.initial.mermaPieceLimit}',
  );
  late final _merma = TextEditingController(
    text: centsToInput(widget.initial.mermaValueLimitCents),
  );
  bool _saving = false;
  String? _error;
  bool _saved = false;

  @override
  void dispose() {
    _limit.dispose();
    _pieces.dispose();
    _merma.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final limit = _limit.text.trim().isEmpty ? 0 : parseCents(_limit.text);
    final pieces = int.tryParse(_pieces.text.trim());
    final merma = parseCents(_merma.text);
    if (limit == null ||
        limit > 10000000 ||
        pieces == null ||
        pieces < 0 ||
        pieces > 10000 ||
        merma == null ||
        merma > 10000000) {
      setState(() => _error = l10n.crInvalid);
      return;
    }
    final rules = _rules.copyWith(
      cashOutNoPinLimitCents: limit,
      mermaPieceLimit: pieces,
      mermaValueLimitCents: merma,
    );
    setState(() {
      _saving = true;
      _error = null;
      _saved = false;
    });
    final error = await widget.onSave(rules);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
      _saved = error == null;
      if (error == null) _rules = rules;
    });
  }

  Widget _row({
    required String title,
    required String detail,
    required Widget control,
    Key? key,
  }) => LayoutBuilder(
    key: key,
    builder: (context, c) {
      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: BoColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: const TextStyle(fontSize: 13.5, color: BoColors.muted),
          ),
        ],
      );
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: BoColors.divider)),
        ),
        child: c.maxWidth < 560
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [text, const SizedBox(height: 10), control],
              )
            : Row(
                children: [
                  Expanded(child: text),
                  const SizedBox(width: 20),
                  control,
                ],
              ),
      );
    },
  );

  Widget _toggle(Key key, bool value, ValueChanged<bool> onChanged) => Switch(
    key: key,
    value: value,
    activeThumbColor: Colors.white,
    activeTrackColor: BoColors.accent,
    onChanged: _saving
        ? null
        : (v) => setState(() {
            onChanged(v);
            _saved = false;
          }),
  );

  Widget _amount(Key key, TextEditingController c, {bool money = true}) =>
      SizedBox(
        width: 130,
        child: TextField(
          key: key,
          controller: c,
          textAlign: TextAlign.end,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              RegExp(money ? r'[0-9.]' : r'[0-9]'),
            ),
          ],
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            isDense: true,
            prefixText: money ? r'$ ' : null,
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() => _saved = false),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = _rules;
    return ListView(
      key: const Key('cash-rules-form'),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.crTitle,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: BoColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.light ? l10n.crIntroLight : l10n.crIntro,
                  style: const TextStyle(
                    fontSize: 15,
                    color: BoColors.body,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: BoColors.surface,
                    border: Border.all(color: BoColors.border),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _row(
                        title: l10n.crCashIn,
                        detail: l10n.crCashInDetail,
                        control: _toggle(
                          const Key('cr-cash-in'),
                          r.cashInNoPin,
                          (v) => _rules = r.copyWith(cashInNoPin: v),
                        ),
                      ),
                      _row(
                        title: l10n.crCashOut,
                        detail: l10n.crCashOutDetail,
                        control: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.crUpTo,
                              style: const TextStyle(color: BoColors.muted),
                            ),
                            const SizedBox(width: 8),
                            _amount(const Key('cr-limit'), _limit),
                            const SizedBox(width: 8),
                            Text(
                              l10n.crPerShift,
                              style: const TextStyle(color: BoColors.muted),
                            ),
                          ],
                        ),
                      ),
                      _row(
                        title: l10n.crSafeDrop,
                        detail: l10n.crSafeDropDetail,
                        control: _toggle(
                          const Key('cr-safe-drop'),
                          r.safeDropNoPin,
                          (v) => _rules = r.copyWith(safeDropNoPin: v),
                        ),
                      ),
                      _row(
                        title: l10n.crBankDrop,
                        detail: l10n.crBankDropDetail,
                        control: _toggle(
                          const Key('cr-bank-drop'),
                          r.bankDropNoPin,
                          (v) => _rules = r.copyWith(bankDropNoPin: v),
                        ),
                      ),
                      _row(
                        title: l10n.crUrgent,
                        detail: l10n.crUrgentDetail,
                        control: _toggle(
                          const Key('cr-urgent'),
                          r.allowUrgent,
                          (v) => _rules = r.copyWith(allowUrgent: v),
                        ),
                      ),
                      _row(
                        title: l10n.crMerma,
                        detail: l10n.crMermaDetail,
                        control: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              l10n.crUpTo,
                              style: const TextStyle(color: BoColors.muted),
                            ),
                            _amount(
                              const Key('cr-merma-pieces'),
                              _pieces,
                              money: false,
                            ),
                            Text(
                              l10n.crPiecesOr,
                              style: const TextStyle(color: BoColors.muted),
                            ),
                            _amount(const Key('cr-merma-value'), _merma),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: BoColors.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 20,
                        color: BoColors.accentInk,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.crAlwaysPin,
                          style: const TextStyle(
                            color: BoColors.accentInk,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  AdminErrorBanner(message: _error!),
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (_saved)
                      Text(
                        widget.light ? l10n.crSavedLight : l10n.crSaved,
                        key: const Key('cr-saved'),
                        style: const TextStyle(
                          color: BoColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    FilledButton(
                      key: const Key('cr-save'),
                      style: FilledButton.styleFrom(
                        backgroundColor: BoColors.accent,
                        minimumSize: const Size(160, 48),
                      ),
                      onPressed: _saving ? null : _save,
                      child: Text(l10n.crSave),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Back office Administración › Caja: the owner's rules on the server.
/// The tills fetch them when they sync.
class CashSettingsScreen extends ConsumerStatefulWidget {
  const CashSettingsScreen({super.key});

  @override
  ConsumerState<CashSettingsScreen> createState() => _CashSettingsScreenState();
}

class _CashSettingsScreenState extends ConsumerState<CashSettingsScreen> {
  CashRules? _rules;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final (rules, _) = await ref.read(cashSettingsApiProvider).fetchAdmin();
      if (mounted) setState(() => _rules = rules);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = commonAdminError(AppLocalizations.of(context)!, e),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = _rules;
    return Scaffold(
      backgroundColor: BoColors.page,
      body: rules == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: AdminErrorBanner(message: _error!),
                    ),
            )
          : CashRulesForm(
              initial: rules,
              onSave: (r) async {
                final l10n = AppLocalizations.of(context)!;
                try {
                  await ref.read(cashSettingsApiProvider).save(r);
                  return null;
                } catch (e) {
                  return commonAdminError(l10n, e);
                }
              },
            ),
    );
  }
}
