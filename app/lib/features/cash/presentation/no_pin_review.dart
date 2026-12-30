import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../printing/domain/z_document.dart' show cashReasonLabel;
import '../domain/no_pin_item.dart';

/// What the owner decided about a no-PIN movement.
typedef NoPinReview = Future<String?> Function(
  NoPinItem item,
  String outcome,
  String? note,
);

String noPinStateLabel(AppLocalizations l10n, NoPinState s) => switch (s) {
  NoPinState.urgent => l10n.npStateUrgent,
  NoPinState.pending => l10n.npStatePending,
  NoPinState.notice => l10n.npStateNotice,
  NoPinState.reviewed => l10n.npStateReviewed,
  NoPinState.unauthorized => l10n.npStateUnauthorized,
};

(Color, Color) _tone(NoPinState s) => switch (s) {
  NoPinState.urgent => (BoColors.dangerBg, BoColors.danger),
  NoPinState.pending => (BoColors.warningBg, BoColors.warning),
  NoPinState.notice => (BoColors.neutralBg, BoColors.muted),
  NoPinState.reviewed => (BoColors.successBg, BoColors.success),
  NoPinState.unauthorized => (BoColors.dangerBg, BoColors.danger),
};

String _signed(NoPinItem i) =>
    '${i.out ? '−' : '+'}${formatCents(i.amountCents)}';

String _two(int n) => n.toString().padLeft(2, '0');

String _when(DateTime at) {
  final t = at.toLocal();
  return '${_two(t.day)}/${_two(t.month)} ${_two(t.hour)}:${_two(t.minute)}';
}

class NoPinStateChip extends StatelessWidget {
  const NoPinStateChip({super.key, required this.state});

  final NoPinState state;

  @override
  Widget build(BuildContext context) {
    final (bg, ink) = _tone(state);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        noPinStateLabel(AppLocalizations.of(context)!, state),
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
    );
  }
}

/// Turnos › Movimientos sin PIN (back office) and Administrar › Caja ›
/// Por revisar (Light): the list, what needs the owner first, and the
/// detail of the one picked, with «Marcar como revisado» and «No estuvo
/// bien». On a narrow screen the detail opens below the list.
class NoPinReviewPanel extends StatefulWidget {
  const NoPinReviewPanel({
    super.key,
    required this.items,
    required this.onReview,
    this.loading = false,
    this.showBranch = true,
  });

  final List<NoPinItem> items;

  /// Saves the review; returns an error to show, or null.
  final NoPinReview onReview;
  final bool loading;
  final bool showBranch;

  @override
  State<NoPinReviewPanel> createState() => _NoPinReviewPanelState();
}

class _NoPinReviewPanelState extends State<NoPinReviewPanel> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final items = sortNoPin(widget.items);
    final selected =
        items.where((i) => i.id == _selectedId).firstOrNull ??
        items.where((i) => i.state.open).firstOrNull;
    final list = _Card(
      child: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: widget.loading
                    ? const CircularProgressIndicator()
                    : Text(
                        l10n.npEmpty,
                        key: const Key('no-pin-empty'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: BoColors.muted),
                      ),
              ),
            )
          : ListView(
              key: const Key('no-pin-list'),
              children: [
                for (final i in items)
                  _Row(
                    item: i,
                    selected: i.id == selected?.id,
                    showBranch: widget.showBranch,
                    onTap: () => setState(() => _selectedId = i.id),
                  ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    l10n.npListHint,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: BoColors.muted,
                    ),
                  ),
                ),
              ],
            ),
    );
    final detail = _Card(
      child: selected == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l10n.npPickOne,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: BoColors.muted),
                ),
              ),
            )
          : _Detail(
              key: ValueKey('no-pin-detail-${selected.id}-${selected.state}'),
              item: selected,
              onReview: widget.onReview,
            ),
    );
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 820) {
          return ListView(
            children: [
              SizedBox(height: 360, child: list),
              const SizedBox(height: 12),
              if (selected != null) detail,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: list),
            const SizedBox(width: 16),
            SizedBox(width: 400, child: detail),
          ],
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: BoColors.surface,
      border: Border.all(color: BoColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.item,
    required this.selected,
    required this.showBranch,
    required this.onTap,
  });

  final NoPinItem item;
  final bool selected;
  final bool showBranch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final i = item;
    final what = [
      cashReasonLabel(l10n, i.reason),
      if (i.note != null && i.note!.isNotEmpty) i.note!,
    ].join(' · ');
    final who = [
      if (i.payee != null && i.payee!.isNotEmpty) i.payee!,
      i.staffName,
      if (showBranch && i.branchName != null) i.branchName!,
    ].join(' · ');
    return Material(
      color: selected
          ? BoColors.accentSoft
          : i.state == NoPinState.urgent
          ? const Color(0xFFFFFBFA)
          : BoColors.surface,
      child: InkWell(
        key: Key('no-pin-row-${i.id}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: BoColors.divider)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 116,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: NoPinStateChip(state: i.state),
                ),
              ),
              SizedBox(
                width: 84,
                child: Text(
                  _when(i.occurredAt),
                  style: const TextStyle(color: BoColors.muted, fontSize: 13),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      what,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: BoColors.ink,
                      ),
                    ),
                    Text(
                      who,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: BoColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _signed(i),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: i.out ? BoColors.danger : BoColors.success,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatefulWidget {
  const _Detail({super.key, required this.item, required this.onReview});

  final NoPinItem item;
  final NoPinReview onReview;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  late final _note = TextEditingController(text: widget.item.reviewNote);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _review(String outcome) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final note = _note.text.trim();
    final error = await widget.onReview(
      widget.item,
      outcome,
      note.isEmpty ? null : note,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final i = widget.item;
    final done = !i.state.open && i.state != NoPinState.notice;
    final rows = <(String, String)>[
      (l10n.npDetailReason, cashReasonLabel(l10n, i.reason)),
      if (i.note != null && i.note!.isNotEmpty) (l10n.npDetailWhat, i.note!),
      if (i.payee != null && i.payee!.isNotEmpty)
        (l10n.npDetailReceived, i.payee!),
      (l10n.npDetailGiven, i.staffName),
      (
        l10n.npDetailWhen,
        [
          _when(i.occurredAt),
          if (i.shiftOpenedAt != null)
            l10n.npDetailShift(_when(i.shiftOpenedAt!)),
        ].join(' · '),
      ),
      if (i.urgent && i.urgentReason != null)
        (l10n.npDetailWhyUrgent, i.urgentReason!),
      if (i.outsideRules) (l10n.npDetailRules, l10n.npDetailOutside),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              NoPinStateChip(state: i.state),
              Text(
                [
                  if (i.slipFolio != null) l10n.npDetailFolio(i.slipFolio!),
                  ?i.branchName,
                ].join(' · '),
                style: const TextStyle(color: BoColors.muted, fontSize: 13.5),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _signed(i),
            key: const Key('no-pin-detail-amount'),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: BoColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          for (final (k, v) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      k,
                      style: const TextStyle(color: BoColors.muted),
                    ),
                  ),
                  Expanded(
                    child: Text(v, style: const TextStyle(color: BoColors.ink)),
                  ),
                ],
              ),
            ),
          if (done) ...[
            const SizedBox(height: 8),
            Text(
              l10n.npReviewedBy(
                i.reviewedByName ?? '—',
                i.reviewedAt == null ? '' : _when(i.reviewedAt!),
              ),
              style: const TextStyle(color: BoColors.muted),
            ),
            if (i.reviewNote != null && i.reviewNote!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.npQuoted(i.reviewNote!),
                  style: const TextStyle(color: BoColors.body),
                ),
              ),
          ] else ...[
            const SizedBox(height: 10),
            TextField(
              key: const Key('no-pin-note'),
              controller: _note,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: l10n.npOwnerNote,
                counterText: '',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 52,
              child: FilledButton(
                key: const Key('no-pin-reviewed'),
                style: FilledButton.styleFrom(
                  backgroundColor: BoColors.accent,
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: _busy ? null : () => _review('REVIEWED'),
                child: Text(l10n.npMarkReviewed),
              ),
            ),
            if (i.out) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  key: const Key('no-pin-unauthorized'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BoColors.danger,
                    side: const BorderSide(color: Color(0xFFFECDCA)),
                  ),
                  onPressed: _busy ? null : () => _review('UNAUTHORIZED'),
                  child: Text(l10n.npMarkUnauthorized),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              l10n.npStaysInHistory,
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              key: const Key('no-pin-error'),
              style: const TextStyle(
                color: BoColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
