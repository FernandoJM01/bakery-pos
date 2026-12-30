import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/escpos.dart';
import '../domain/cash_rules.dart';
import '../domain/cash_totals.dart';

const _accent = Color(0xFFC2410C);
const _accentInk = Color(0xFF9A3412);
const _accentBg = Color(0xFFFFF1E8);
const _okBg = Color(0xFFECFDF3);
const _okInk = Color(0xFF067647);
const _okLine = Color(0xFFABEFC6);
const _warnBg = Color(0xFFFFFAEB);
const _warnLine = Color(0xFFFEDF89);
const _warnInk = Color(0xFF7A2E0E);
const _soft = Color(0xFF57534E);
const _line = Color(0xFFD6D3D1);

/// "Sin PIN · te quedan $350 de $1,000 en este turno": all a cashier sees
/// of the limit. Never what the drawer should hold: the close stays blind.
class NoPinBadge extends StatelessWidget {
  const NoPinBadge({
    super.key,
    required this.kind,
    required this.reason,
    required this.rules,
    required this.usedCents,
  });

  final CashKind kind;
  final CashReason? reason;
  final CashRules rules;
  final int usedCents;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final left = (rules.cashOutNoPinLimitCents - usedCents).clamp(
      0,
      rules.cashOutNoPinLimitCents,
    );
    final r = reason;
    final (text, free) = kind == CashKind.cashIn
        ? (
            rules.cashInNoPin ? l10n.npBadgeIn : l10n.npBadgeInPin,
            rules.cashInNoPin,
          )
        : r != null && isDrop(r)
        ? (
            rules.dropAllowed(r) ? l10n.npBadgeDrop : l10n.npBadgeDropPin,
            rules.dropAllowed(r),
          )
        : (
            l10n.npBadgeLeft(
              formatCents(left),
              formatCents(rules.cashOutNoPinLimitCents),
            ),
            left > 0,
          );
    return Container(
      key: const Key('movement-no-pin-badge'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: free ? _okBg : _warnBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: free ? _okLine : _warnLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            free ? Icons.check : Icons.lock_outline,
            size: 18,
            color: free ? _okInk : const Color(0xFFB54708),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: free ? _okInk : const Color(0xFFB54708),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The note under the form: a slip prints, the owner will review it.
class NoPinNotice extends StatelessWidget {
  const NoPinNotice({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('movement-no-pin-notice'),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _warnBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _warnLine),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.warning_amber_rounded, size: 18, color: _warnInk),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13.5, color: _warnInk),
          ),
        ),
      ],
    ),
  );
}

/// What the cashier chose for a salida over the limit.
typedef OverLimitChoice = ({bool pin, String? urgentReason});

/// «Esta salida pasa del límite sin PIN»: ask a manager's PIN (online or
/// offline, as today) or, with nobody there, save it as Urgente with why
/// it could not wait. Null when cancelled. [leftCents] is null for a drop,
/// which has no limit but needs a PIN.
Future<OverLimitChoice?> showOverLimitDialog(
  BuildContext context, {
  required String reason,
  required int amountCents,
  required String? payee,
  required int? leftCents,
}) => showDialog<OverLimitChoice>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _OverLimitDialog(
    reason: reason,
    amountCents: amountCents,
    payee: payee,
    leftCents: leftCents,
  ),
);

class _OverLimitDialog extends StatefulWidget {
  const _OverLimitDialog({
    required this.reason,
    required this.amountCents,
    required this.payee,
    required this.leftCents,
  });

  final String reason;
  final int amountCents;
  final String? payee;
  final int? leftCents;

  @override
  State<_OverLimitDialog> createState() => _OverLimitDialogState();
}

class _OverLimitDialogState extends State<_OverLimitDialog> {
  final _why = TextEditingController();
  bool _urgent = false;
  bool _missing = false;

  @override
  void dispose() {
    _why.dispose();
    super.dispose();
  }

  void _saveUrgent() {
    final why = _why.text.trim();
    if (why.isEmpty) {
      setState(() => _missing = true);
      return;
    }
    Navigator.of(context).pop((pin: false, urgentReason: why));
  }

  Widget _option({
    required Key key,
    required String title,
    required String detail,
    required bool strong,
    required VoidCallback onTap,
    Widget? tag,
  }) => Material(
    color: strong ? _accentBg : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: strong ? _accent : _line, width: strong ? 2 : 1),
    ),
    child: InkWell(
      key: key,
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: strong ? _accentInk : AppColors.textPrimary,
                        ),
                      ),
                      ?tag,
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: const TextStyle(fontSize: 14.5, color: _soft),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: strong ? _accentInk : _soft),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final amount = formatCents(widget.amountCents);
    final payee = widget.payee;
    final left = widget.leftCents;
    return Dialog(
      key: const Key('over-limit-dialog'),
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 26, 28, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _accentBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.lock_outline, color: _accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      left == null ? l10n.npOverTitleDrop : l10n.npOverTitle,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                [
                  payee == null
                      ? l10n.npOverWhat(widget.reason, amount)
                      : l10n.npOverWhatTo(widget.reason, amount, payee),
                  if (left != null) l10n.npOverLeft(formatCents(left)),
                ].join(' '),
                style: const TextStyle(fontSize: 16.5, height: 1.45),
              ),
              const SizedBox(height: 18),
              _option(
                key: const Key('over-limit-pin'),
                title: l10n.npAskPin,
                detail: l10n.npAskPinDetail,
                strong: true,
                onTap: () =>
                    Navigator.of(context).pop((pin: true, urgentReason: null)),
              ),
              const SizedBox(height: 12),
              _option(
                key: const Key('over-limit-urgent'),
                title: l10n.npUrgent,
                detail: l10n.npUrgentDetail,
                strong: false,
                onTap: () => setState(() => _urgent = true),
              ),
              if (_urgent) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAF9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.npUrgentWhy,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const Key('over-limit-why'),
                        controller: _why,
                        autofocus: true,
                        maxLength: 200,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 16),
                        decoration: InputDecoration(
                          counterText: '',
                          errorText: _missing ? l10n.npUrgentWhyMissing : null,
                        ),
                        onChanged: (_) {
                          if (_missing) setState(() => _missing = false);
                        },
                        onSubmitted: (_) => _saveUrgent(),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.npUrgentPrints,
                        style: const TextStyle(fontSize: 13.5, color: _soft),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          key: const Key('over-limit-save-urgent'),
                          style: FilledButton.styleFrom(
                            backgroundColor: _accent,
                            minimumSize: const Size(0, 52),
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                          ),
                          onPressed: _saveUrgent,
                          child: Text(l10n.npUrgentSave),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  key: const Key('over-limit-cancel'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Prints a «Comprobante de salida». The movement is saved already: with
/// no printer it says so and offers to print it again.
Future<void> printCashSlip(
  PrinterService printer,
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  String folio,
  List<PrintLine> doc,
) async {
  bool printed;
  try {
    printed = await printer.print(doc);
  } on Object {
    printed = false;
  }
  messenger.showSnackBar(
    SnackBar(
      key: const Key('cash-slip-snack'),
      duration: Duration(seconds: printed ? 4 : 12),
      content: Text(
        printed ? l10n.npSlipPrinted(folio) : l10n.npSlipNotPrinted(folio),
      ),
      action: printed
          ? null
          : SnackBarAction(
              label: l10n.npReprint,
              onPressed: () =>
                  printCashSlip(printer, messenger, l10n, folio, doc),
            ),
    ),
  );
}
