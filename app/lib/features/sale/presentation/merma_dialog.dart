import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../auth/domain/approval_models.dart';
import '../../auth/presentation/approval_dialog.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/documents.dart';
import '../../stock/data/stock_repository.dart';
import '../../cash/data/cash_rules_store.dart';
import '../../cash/domain/cash_rules.dart';
import '../../stock/presentation/inventory_panel.dart' show wasteReasonLabel;
import '../data/sale_repository.dart';
import '../domain/ticket.dart';
import 'discount_dialog.dart' show approvalRequesterProvider;

/// The reasons Caja › Merma offers, «Para empleado» first (30 Dec 2026).
const mermaReasons = [
  'EMPLOYEE',
  'DEFECTIVE',
  'BURNT',
  'DAMAGED',
  'EXPIRED',
  'UNSOLD',
];

/// Over this value (or 20 pieces) a cashier needs a manager's PIN, unless
/// the owner set other limits in Administración › Caja (CashRules).
const bigMermaCents = 20000;

const _accent = Color(0xFFC2410C);
const _accentInk = Color(0xFF9A3412);
const _accentBg = Color(0xFFFFF7ED);
const _line = Color(0xFFD6D3D1);
const _soft = Color(0xFF57534E);
const _panel = Color(0xFFFAFAF9);

/// What a ticket line is worth at its normal price.
int _lineValue(TicketLine l) => l.item.fullPriceCents * l.quantity;

/// Registrar merma from the ticket: the bread the cashier tapped is not
/// charged, it leaves stock with a reason (and who got it), and a
/// «Comprobante de merma» prints. Saved on the tablet, so it works offline.
/// True when the merma was recorded (the ticket is then empty).
Future<bool> showMermaDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const MermaDialog(),
    ) ??
    false;

class MermaDialog extends ConsumerStatefulWidget {
  const MermaDialog({super.key});

  @override
  ConsumerState<MermaDialog> createState() => _MermaDialogState();
}

class _MermaDialogState extends ConsumerState<MermaDialog> {
  String? _reason;
  StaffEntry? _recipient;
  bool _other = false;
  bool _print = true;
  bool _saving = false;
  List<StaffEntry> _staff = const [];
  final _otherName = TextEditingController();
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    final all = await ref.read(tillDatabaseProvider).getAllStaff();
    all.sort((a, b) => a.displayName.compareTo(b.displayName));
    if (mounted) setState(() => _staff = all);
  }

  @override
  void dispose() {
    _otherName.dispose();
    _note.dispose();
    super.dispose();
  }

  String? get _recipientName => _reason != 'EMPLOYEE'
      ? null
      : _other
      ? _otherName.text.trim()
      : _recipient?.displayName;

  bool get _ready =>
      _reason != null &&
      (_reason != 'EMPLOYEE' || (_recipientName ?? '').isNotEmpty);

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.read(tillSessionProvider);
    final ticket = ref.read(ticketProvider);
    if (session == null || ticket.isEmpty || !_ready) return;
    final pieces = ticket.unitCount;
    final value = ticket.lines.fold(0, (a, l) => a + _lineValue(l));
    String? approvedBy;
    String? approverName;
    // The owner's limits from Administración › Caja (30 Dec 2026).
    final rules = await ref.read(cashRulesProvider.future);
    if (!mounted) return;
    if ((pieces > rules.mermaPieceLimit ||
            value > rules.mermaValueLimitCents) &&
        !approverRoles.contains(session.staff.role)) {
      final result = await ref.read(approvalRequesterProvider)(
        context,
        action: 'stock.waste',
        reference: 'merma',
      );
      if (result == null || !mounted) return;
      approvedBy = switch (result) {
        OnlineApprovalResult r => r.approverStaffId,
        OfflineApprovalResult r => r.approverStaffId,
      };
      approverName = _staff
          .where((s) => s.id == approvedBy)
          .firstOrNull
          ?.displayName;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final now = ref.read(saleClockProvider)();
    final prefix = await ref.read(saleRepositoryProvider).folioPrefix();
    final note = _note.text.trim();
    final slip = await ref
        .read(stockRepositoryProvider)
        .wasteSlip(
          lines: [
            for (final l in ticket.lines)
              WasteSlipLine(variantId: l.item.variantId, quantity: l.quantity),
          ],
          reason: _reason!,
          staffId: session.staff.id,
          now: now,
          recipientStaffId: _reason == 'EMPLOYEE' && !_other
              ? _recipient?.id
              : null,
          recipientName: _recipientName,
          note: note,
          approvedBy: approvedBy,
          folioPrefix: prefix,
        );
    ref.read(ticketProvider.notifier).clear();
    ref.invalidate(stockViewProvider);
    var printed = true;
    if (_print) {
      try {
        printed = await ref
            .read(printerServiceProvider)
            .print(
              mermaSlipDocument(
                l10n,
                branch: ref.read(enrolledBranchNameProvider).value,
                business: ref.read(businessInfoProvider),
                folio: slip.folio,
                at: now,
                recordedBy: session.staff.displayName,
                reason: wasteReasonLabel(l10n, _reason!),
                recipient: _recipientName,
                note: note,
                approvedBy: approverName,
                lines: [
                  for (final l in ticket.lines)
                    MermaSlipLine(
                      name: receiptLineName(l10n, l.item),
                      quantity: l.quantity,
                      valueCents: _lineValue(l),
                    ),
                ],
                signatures: _reason == 'EMPLOYEE',
              ),
            );
      } on Object {
        printed = false;
      }
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          printed
              ? l10n.mermaSaved(slip.folio)
              : l10n.mermaPrintFailed(slip.folio),
        ),
      ),
    );
    navigator.pop(true);
  }

  Widget _choice({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    double height = 56,
    double radius = 10,
    bool dashed = false,
  }) => SizedBox(
    height: height,
    child: OutlinedButton(
      key: key,
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? _accentBg : Colors.white,
        foregroundColor: selected ? _accentInk : const Color(0xFF1C1917),
        side: BorderSide(
          color: selected ? _accent : (dashed ? _soft : _line),
          width: selected ? 2 : 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ticket = ref.watch(ticketProvider);
    final value = ticket.lines.fold(0, (a, l) => a + _lineValue(l));
    final rules = ref.watch(cashRulesProvider).value ?? CashRules.defaults;
    const label = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: _soft,
    );
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.mermaTitle,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(l10n.mermaSubtitle, style: const TextStyle(color: _soft)),
        const SizedBox(height: 18),
        Text(l10n.mermaWhy, style: label),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, c) {
            final w = (c.maxWidth - 16) / 3;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in mermaReasons)
                  SizedBox(
                    width: w,
                    child: _choice(
                      key: Key('merma-reason-$r'),
                      label: wasteReasonLabel(l10n, r),
                      selected: _reason == r,
                      onTap: () => setState(() => _reason = r),
                    ),
                  ),
              ],
            );
          },
        ),
        if (_reason == 'EMPLOYEE') ...[
          const SizedBox(height: 18),
          Text(l10n.mermaWho, style: label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _staff)
                _choice(
                  key: Key('merma-who-${s.id}'),
                  label: s.displayName,
                  selected: !_other && _recipient?.id == s.id,
                  onTap: () => setState(() {
                    _other = false;
                    _recipient = s;
                  }),
                  height: 44,
                  radius: 22,
                ),
              _choice(
                key: const Key('merma-who-other'),
                label: l10n.mermaOther,
                selected: _other,
                onTap: () => setState(() => _other = true),
                height: 44,
                radius: 22,
                dashed: true,
              ),
            ],
          ),
          if (_other) ...[
            const SizedBox(height: 8),
            TextField(
              key: const Key('merma-other-name'),
              controller: _otherName,
              maxLength: 60,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.mermaOtherName,
                counterText: '',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ],
        const SizedBox(height: 18),
        TextField(
          key: const Key('merma-note'),
          controller: _note,
          maxLength: 200,
          decoration: InputDecoration(
            labelText: l10n.mermaNote,
            hintText: l10n.mermaNoteHint,
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _panel,
            border: Border.all(color: const Color(0xFFE7E5E4)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.mermaBigHint(
                  rules.mermaPieceLimit,
                  formatCents(rules.mermaValueLimitCents),
                ),
                style: const TextStyle(fontSize: 13, color: _soft),
              ),
              Text(
                l10n.mermaOffline,
                style: const TextStyle(fontSize: 13, color: _soft),
              ),
            ],
          ),
        ),
      ],
    );
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.mermaLines, style: label),
        const SizedBox(height: 8),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final l in ticket.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.mermaLine(
                            l.quantity,
                            receiptLineName(l10n, l.item),
                          ),
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                      Text(
                        formatCents(_lineValue(l)),
                        style: const TextStyle(color: _soft),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const Divider(),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.mermaValue,
                style: const TextStyle(color: _soft),
              ),
            ),
            Text(
              formatCents(value),
              key: const Key('merma-value'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l10n.mermaCharged,
          style: const TextStyle(fontSize: 13, color: _soft),
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          key: const Key('merma-print'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _print,
          onChanged: (v) => setState(() => _print = v ?? true),
          title: Text(l10n.mermaPrint),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 56,
          child: FilledButton(
            key: const Key('merma-save'),
            onPressed: _ready && !_saving ? _save : null,
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(
                    _reason == null
                        ? l10n.mermaPickReason
                        : _ready
                        ? l10n.mermaSave
                        : l10n.mermaPickWho,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: OutlinedButton(
            key: const Key('merma-back'),
            onPressed: _saving ? null : () => Navigator.of(context).pop(false),
            child: Text(l10n.mermaBack),
          ),
        ),
      ],
    );
    return Dialog(
      key: const Key('merma-dialog'),
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900, maxHeight: 680),
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 720;
            if (!wide) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    form,
                    const SizedBox(height: 20),
                    SizedBox(height: 420, child: side),
                  ],
                ),
              );
            }
            return SizedBox(
              height: c.maxHeight.isFinite ? c.maxHeight : 680,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                      child: form,
                    ),
                  ),
                  Material(
                    color: _panel,
                    shape: const Border(
                      left: BorderSide(color: Color(0xFFE7E5E4)),
                    ),
                    child: Container(
                      width: 320,
                      padding: const EdgeInsets.all(24),
                      child: side,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
