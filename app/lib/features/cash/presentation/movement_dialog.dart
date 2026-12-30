import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../auth/domain/approval_models.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/documents.dart';
import '../../sale/data/sale_repository.dart';
import '../../sale/domain/ticket.dart';
import '../../sale/presentation/discount_dialog.dart';
import '../data/cash_rules_store.dart';
import '../data/shift_repository.dart';
import '../domain/cash_rules.dart';
import '../domain/cash_totals.dart';
import 'no_pin_widgets.dart';

String? approverOf(ApprovalResult r) => switch (r) {
  OnlineApprovalResult x => x.approverStaffId,
  OfflineApprovalResult x => x.approverStaffId,
};

/// Cash in or out (M4.2, redone in M27): what it was for, what was bought
/// and who was paid, the amount on a big keypad. A cashier puts cash in
/// and takes it out up to the owner's per-shift limit without a PIN (Caja
/// sin PIN, 30 Dec 2026): a «Comprobante de salida» prints for whoever
/// received it to sign, and the owner reviews it later. Over the limit it
/// asks a manager's PIN, or saves it as Urgente when nobody is there.
class MovementDialog extends ConsumerStatefulWidget {
  const MovementDialog({
    super.key,
    required this.shift,
    required this.kind,
    this.reason,
    this.amountCents,
  });

  final LocalShift shift;
  final CashKind kind;

  /// Filled in already, as for the suggested safe drop.
  final CashReason? reason;
  final int? amountCents;

  @override
  ConsumerState<MovementDialog> createState() => _MovementDialogState();
}

class _MovementDialogState extends ConsumerState<MovementDialog> {
  late final _amount = TextEditingController(
    text: widget.amountCents == null ? '' : centsToInput(widget.amountCents!),
  );
  final _note = TextEditingController();
  final _payee = TextEditingController();
  late CashKind _kind = widget.kind;
  late CashReason? _reason = widget.reason;
  ({List<String> notes, List<String> payees}) _recent = (
    notes: const [],
    payees: const [],
  );
  String? _error;
  bool _busy = false;

  /// What the no-PIN salidas of this shift already add up to.
  int _usedCents = 0;

  @override
  void initState() {
    super.initState();
    if (_reason != null) _loadRecent();
    ref.read(shiftRepositoryProvider).noPinUsedCents(widget.shift.id).then((v) {
      if (mounted) setState(() => _usedCents = v);
    });
  }

  /// A cashier who may work without a PIN under the owner's rules: holds
  /// `cash.open_shift` but not `cash.movement`.
  bool get _cashierMode {
    final session = ref.read(tillSessionProvider);
    return session != null &&
        !session.hasPermission('cash.movement') &&
        session.hasPermission('cash.open_shift');
  }

  CashRules get _rules =>
      ref.read(cashRulesProvider).value ?? CashRules.defaults;

  /// Without a PIN, a salida needs who received the money (but a drop to
  /// the safe has nobody to name).
  bool _needsPayee(CashReason r) =>
      r.needsPayee ||
      (_cashierMode && _kind == CashKind.cashOut && r != CashReason.safeDrop);

  /// What the rules say about the movement as it is typed now; null when
  /// a PIN is not the question (a manager, or nothing chosen yet).
  NoPinCheck? _check(int? amount) {
    final r = _reason;
    if (!_cashierMode || r == null) return null;
    return checkNoPin(
      _rules,
      kind: _kind,
      reason: r,
      amountCents: amount ?? 0,
      usedCents: _usedCents,
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _payee.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final r = _reason;
    if (r == null) return;
    final got = await ref.read(shiftRepositoryProvider).recentTexts(r);
    if (mounted && _reason == r) setState(() => _recent = got);
  }

  void _pick(CashReason r) {
    setState(() {
      _reason = r;
      _error = null;
    });
    _loadRecent();
  }

  void _setKind(CashKind k) {
    if (k == _kind) return;
    setState(() {
      _kind = k;
      _reason = null;
      _error = null;
    });
  }

  void _key(String k) {
    final t = _amount.text;
    final next = switch (k) {
      'back' => t.isEmpty ? t : t.substring(0, t.length - 1),
      '.' => t.contains('.') ? t : '${t.isEmpty ? '0' : t}.',
      _ =>
        t.contains('.') && t.split('.').last.length >= 2
            ? t
            : t == '0'
            ? k
            : '$t$k',
    };
    setState(() {
      _amount.text = next;
      _error = null;
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final amount = parseCents(_amount.text);
    if (amount == null || amount < 1) {
      setState(() => _error = l10n.cashAmountInvalid);
      return;
    }
    final reason = _reason;
    if (reason == null) {
      setState(() => _error = l10n.cashReasonRequired);
      return;
    }
    final note = _note.text.trim();
    final payee = _payee.text.trim();
    if (reason.needsNote && note.isEmpty) {
      setState(
        () => _error = reason == CashReason.purchase
            ? l10n.cashWhatRequired
            : l10n.cashNoteRequired,
      );
      return;
    }
    if (_needsPayee(reason) && payee.isEmpty) {
      setState(() => _error = l10n.cashWhoRequired);
      return;
    }
    final session = ref.read(tillSessionProvider);
    if (session == null) return;
    setState(() => _busy = true);
    String? approver;
    var noPin = false;
    String? urgentReason;
    if (!session.hasPermission('cash.movement')) {
      // The rules as the tablet has them: it counts the limit offline.
      await ref.read(cashRulesProvider.future);
      if (!mounted) return;
      final check = _check(amount) ?? NoPinCheck.needsPin;
      var askPin = check == NoPinCheck.needsPin;
      if (check == NoPinCheck.free) noPin = true;
      if (check == NoPinCheck.overLimit) {
        final choice = await showOverLimitDialog(
          context,
          reason: cashReasonLabel(l10n, reason.json),
          amountCents: amount,
          payee: payee.isEmpty ? null : payee,
          leftCents: isDrop(reason)
              ? null
              : (_rules.cashOutNoPinLimitCents - _usedCents).clamp(
                  0,
                  _rules.cashOutNoPinLimitCents,
                ),
        );
        if (!mounted) return;
        if (choice == null) {
          setState(() => _busy = false);
          return;
        }
        askPin = choice.pin;
        if (!choice.pin) {
          noPin = true;
          urgentReason = choice.urgentReason;
        }
      }
      if (askPin) {
        final result = await ref.read(approvalRequesterProvider)(
          context,
          action: 'cash.movement',
        );
        if (!mounted) return;
        if (result == null) {
          setState(() {
            _busy = false;
            _error = l10n.cashApprovalNeeded;
          });
          return;
        }
        approver = approverOf(result);
      }
    }
    final now = ref.read(saleClockProvider)();
    final saved = await ref
        .read(shiftRepositoryProvider)
        .addMovement(
          shiftId: widget.shift.id,
          kind: _kind,
          amountCents: amount,
          reason: reason,
          note: note.isEmpty ? null : note,
          payee: payee.isEmpty ? null : payee,
          staffId: session.staff.id,
          approverStaffId: approver,
          now: now,
          noPin: noPin,
          urgent: urgentReason != null,
          urgentReason: urgentReason,
          folioPrefix: noPin
              ? await ref.read(saleRepositoryProvider).folioPrefix()
              : null,
        );
    final folio = saved.slipFolio;
    if (folio != null && mounted) {
      final doc = cashOutSlipDocument(
        l10n,
        branch: ref.read(enrolledBranchNameProvider).value,
        business: ref.read(businessInfoProvider),
        folio: folio,
        at: now,
        shiftOpenedAt: widget.shift.openedAt,
        reason: cashReasonLabel(l10n, reason.json),
        what: note.isEmpty ? null : note,
        receivedBy: payee.isEmpty ? null : payee,
        givenBy: session.staff.displayName,
        amountCents: amount,
        amountInWords: pesosInWords(amount),
        urgent: urgentReason != null,
        urgentReason: urgentReason,
      );
      await printCashSlip(
        ref.read(printerServiceProvider),
        ScaffoldMessenger.of(context),
        l10n,
        folio,
        doc,
      );
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final out = _kind == CashKind.cashOut;
    final reasons = out ? CashReason.forOut : CashReason.forIn;
    final reason = _reason;
    final size = MediaQuery.sizeOf(context);
    final amount = parseCents(_amount.text);
    final tint = out ? AppColors.alertRed : AppColors.successGreen;
    // Caja sin PIN: what the rules say, for the badge and the button.
    ref.watch(cashRulesProvider);
    final cashier = _cashierMode;
    final rules = _rules;
    final check = _check(amount);
    final slip = cashier && out && check == NoPinCheck.free;
    final session = ref.watch(tillSessionProvider);
    return Dialog(
      key: const Key('movement-dialog'),
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      backgroundColor: AppColors.backgroundDeep,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 1060,
        height: size.height < 760 ? size.height - 48 : 720,
        child: Column(
          children: [
            _Header(
              out: out,
              onKind: _setKind,
              onClose: _busy ? null : () => Navigator.of(context).pop(),
              badge: cashier
                  ? NoPinBadge(
                      kind: _kind,
                      reason: reason,
                      rules: rules,
                      usedCents: _usedCents,
                    )
                  : null,
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                      children: [
                        _Label(out ? l10n.cashWhyOut : l10n.cashWhyIn),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 2.8,
                          children: [
                            for (final r in reasons)
                              _ReasonTile(
                                key: Key('movement-reason-${r.json}'),
                                title: cashReasonLabel(l10n, r.json),
                                hint: cashier && isDrop(r)
                                    ? (rules.dropAllowed(r)
                                          ? l10n.npHintDropFree
                                          : l10n.npHintDropPin)
                                    : _reasonHint(l10n, r),
                                hintTone: cashier && isDrop(r)
                                    ? (rules.dropAllowed(r)
                                          ? AppColors.successGreen
                                          : const Color(0xFFB54708))
                                    : null,
                                selected: r == reason,
                                onTap: () => _pick(r),
                              ),
                          ],
                        ),
                        if (reason != null) ...[
                          const SizedBox(height: 18),
                          _Label(_noteLabel(l10n, reason)),
                          TextField(
                            key: const Key('movement-note'),
                            controller: _note,
                            maxLength: 120,
                            textCapitalization: TextCapitalization.sentences,
                            style: const TextStyle(fontSize: 16),
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: _noteHint(l10n, reason),
                            ),
                            onChanged: (_) => setState(() => _error = null),
                          ),
                          _Suggestions(
                            prefix: 'movement-note-suggest',
                            items: _recent.notes,
                            onPick: (v) => setState(() => _note.text = v),
                          ),
                          if (out && reason != CashReason.safeDrop) ...[
                            const SizedBox(height: 14),
                            _Label(
                              cashier && _needsPayee(reason)
                                  ? l10n.npWhoReceived
                                  : reason.needsPayee
                                  ? l10n.cashWhoPaid
                                  : l10n.cashWhoPaidOptional,
                            ),
                            TextField(
                              key: const Key('movement-payee'),
                              controller: _payee,
                              maxLength: 80,
                              textCapitalization: TextCapitalization.words,
                              style: const TextStyle(fontSize: 16),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: l10n.cashWhoHint,
                              ),
                              onChanged: (_) => setState(() => _error = null),
                            ),
                            _Suggestions(
                              prefix: 'movement-payee-suggest',
                              items: _recent.payees,
                              onPick: (v) => setState(() => _payee.text = v),
                            ),
                          ],
                        ],
                        if (cashier && out && reason != null) ...[
                          const SizedBox(height: 16),
                          NoPinNotice(
                            text: check == NoPinCheck.free
                                ? l10n.npSlipNotice
                                : l10n.npOverNotice,
                          ),
                        ] else if (cashier && !out && reason != null) ...[
                          const SizedBox(height: 16),
                          NoPinNotice(
                            text: rules.cashInNoPin
                                ? l10n.npInNotice
                                : l10n.npInPinNotice,
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _error!,
                            key: const Key('movement-error'),
                            style: const TextStyle(
                              color: AppColors.alertRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    width: 340,
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceCard,
                      border: Border(
                        left: BorderSide(color: AppColors.surfaceHighlight),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Label(l10n.cashAmount),
                        TextField(
                          key: const Key('movement-amount'),
                          controller: _amount,
                          autofocus: true,
                          // The keypad below types; a hardware keyboard too.
                          keyboardType: TextInputType.none,
                          textAlign: TextAlign.end,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]'),
                            ),
                          ],
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                          ),
                          decoration: const InputDecoration(prefixText: r'$ '),
                          onChanged: (_) => setState(() => _error = null),
                        ),
                        const SizedBox(height: 12),
                        Expanded(child: _Keypad(onKey: _busy ? null : _key)),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 60,
                          child: FilledButton(
                            key: const Key('movement-save'),
                            style: FilledButton.styleFrom(
                              backgroundColor: tint,
                              textStyle: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: _busy ? null : _save,
                            child: Text(
                              slip && amount != null && amount >= 1
                                  ? l10n.npSaveAndPrint
                                  : amount == null || amount < 1
                                  ? (out ? l10n.cashTakeOut : l10n.cashPutIn)
                                  : (out
                                        ? l10n.cashOutAmount(
                                            formatCents(amount),
                                          )
                                        : l10n.cashInAmount(
                                            formatCents(amount),
                                          )),
                            ),
                          ),
                        ),
                        if (cashier &&
                            session != null &&
                            (check == NoPinCheck.free || !out)) ...[
                          const SizedBox(height: 8),
                          Text(
                            l10n.npOnBehalf(session.staff.displayName),
                            key: const Key('movement-no-pin-by'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _reasonHint(AppLocalizations l10n, CashReason r) => switch (r) {
    CashReason.purchase => l10n.cashHintPurchase,
    CashReason.personPayment => l10n.cashHintPerson,
    CashReason.supplierPayment => l10n.cashHintSupplier,
    CashReason.safeDrop => l10n.cashHintSafeDrop,
    CashReason.bankDrop => l10n.cashHintBankDrop,
    CashReason.changeFund => l10n.cashHintChangeFund,
    CashReason.changeReturn => l10n.cashHintChangeReturn,
    CashReason.other => l10n.cashHintOther,
  };

  String _noteLabel(AppLocalizations l10n, CashReason r) => switch (r) {
    CashReason.purchase => l10n.cashWhatBought,
    CashReason.other => l10n.cashWhatHappened,
    _ => l10n.cashDetailOptional,
  };

  String _noteHint(AppLocalizations l10n, CashReason r) => switch (r) {
    CashReason.purchase => l10n.cashWhatBoughtHint,
    CashReason.personPayment => l10n.cashPersonHint,
    _ => '',
  };
}

class _Header extends StatelessWidget {
  const _Header({
    required this.out,
    required this.onKind,
    required this.onClose,
    this.badge,
  });

  final bool out;
  final ValueChanged<CashKind> onKind;
  final VoidCallback? onClose;

  /// Caja sin PIN: how much of the limit is left.
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    Widget seg(CashKind k, String label, Color color) {
      final on = (k == CashKind.cashOut) == out;
      return Material(
        color: on ? AppColors.surfaceCard : Colors.transparent,
        elevation: on ? 1 : 0,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          key: Key('movement-kind-${k.json}'),
          borderRadius: BorderRadius.circular(9),
          onTap: () => onKind(k),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                color: on ? color : AppColors.textMuted,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.surfaceHighlight)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                seg(CashKind.cashIn, l10n.cashPutIn, AppColors.successGreen),
                seg(CashKind.cashOut, l10n.cashTakeOut, AppColors.alertRed),
              ],
            ),
          ),
          const Spacer(),
          if (badge != null) ...[
            Flexible(child: badge!),
            const SizedBox(width: 12),
          ],
          IconButton.outlined(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: onClose,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
        color: AppColors.textMuted,
      ),
    ),
  );
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    super.key,
    required this.title,
    required this.hint,
    this.hintTone,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String hint;
  final Color? hintTone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.amberGlow : AppColors.surfaceCard,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? AppColors.primaryAmber : AppColors.surfaceHighlight,
        width: selected ? 2 : 1,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: hintTone ?? AppColors.textMuted,
                fontWeight: hintTone == null ? null : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({
    required this.prefix,
    required this.items,
    required this.onPick,
  });

  final String prefix;
  final List<String> items;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox(height: 4);
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l10n.cashUsedBefore,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          for (final (i, s) in items.indexed)
            ActionChip(
              key: Key('$prefix-$i'),
              label: Text(s),
              onPressed: () => onPick(s),
            ),
        ],
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onKey});

  final ValueChanged<String>? onKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0'];
    Widget key(String k, Widget child, {String? label}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Semantics(
          label: label,
          button: true,
          child: OutlinedButton(
            key: Key('movement-key-$k'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: EdgeInsets.zero,
              backgroundColor: AppColors.surfaceCard,
              foregroundColor: AppColors.textPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: onKey == null ? null : () => onKey!(k),
            child: child,
          ),
        ),
      ),
    );
    return Column(
      children: [
        for (var r = 0; r < 4; r++)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < 3; c++)
                  if (r * 3 + c < keys.length)
                    key(keys[r * 3 + c], Text(keys[r * 3 + c]))
                  else
                    key(
                      'back',
                      const Icon(Icons.backspace_outlined),
                      label: l10n.cashKeyBack,
                    ),
              ],
            ),
          ),
      ],
    );
  }
}
