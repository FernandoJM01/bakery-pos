import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../sale/domain/ticket.dart';
import '../data/shift_repository.dart';
import 'count_form.dart';
import 'cash_panels.dart';
import 'z_report_dialog.dart';

/// Caja (M4 brief 5, redone in M27): opens the shift, moves cash, closes
/// blind, and keeps the Z reports of the shifts this till holds.
class CashScreen extends ConsumerWidget {
  const CashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final shift = ref.watch(currentShiftProvider);
    return ColoredBox(
      color: const Color(0xFFFBF7F2),
      child: shift.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.cashLoadFailed)),
        data: (s) {
          if (s == null) return const ClosedShiftView(child: _OpenShift());
          if (s.status == 'COUNTED') {
            return ClosedShiftView(child: _NoteNeeded(shift: s));
          }
          return OpenShiftView(shift: s);
        },
      ),
    );
  }
}

class _OpenShift extends ConsumerStatefulWidget {
  const _OpenShift();

  @override
  ConsumerState<_OpenShift> createState() => _OpenShiftState();
}

class _OpenShiftState extends ConsumerState<_OpenShift> {
  bool _busy = false;

  /// The usual floats, and the last shift's first (M31).
  List<int> _quick = const [50000, 100000, 150000];

  @override
  void initState() {
    super.initState();
    ref.read(shiftRepositoryProvider).lastFloatCents().then((last) {
      if (!mounted || last == null || last <= 0) return;
      setState(() => _quick = [last, ..._quick.where((c) => c != last)]);
    }, onError: (_) {});
  }

  Future<void> _open(Map<int, int> count, int totalCents) async {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.read(tillSessionProvider);
    if (session == null) return;
    final repo = ref.read(shiftRepositoryProvider);
    setState(() => _busy = true);
    final last = await repo.lastCountedCents();
    final differs = last != null && last != totalCents;
    await repo.open(
      staff: session.staff,
      count: count,
      typedTotalCents: totalCents,
      now: ref.read(saleClockProvider)(),
    );
    ref.invalidate(currentShiftProvider);
    if (!mounted) return;
    setState(() => _busy = false);
    if (differs) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cashFloatDiffers(formatCents(last)))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.cashOpenHint,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppDimensions.paddingMedium),
            CountForm(
              key: const Key('open-count'),
              submitLabel: l10n.cashOpen,
              busy: _busy,
              quickAmountsCents: _quick,
              onSubmit: _open,
            ),
          ],
        ),
      ),
    );
  }
}

/// The blind close (M4.3). The expected amount appears only after the count
/// is confirmed; nothing before that step reads it.
class BlindCloseDialog extends ConsumerStatefulWidget {
  const BlindCloseDialog({super.key, required this.shift});

  final LocalShift shift;

  @override
  ConsumerState<BlindCloseDialog> createState() => _BlindCloseDialogState();
}

class _BlindCloseDialogState extends ConsumerState<BlindCloseDialog> {
  bool _busy = false;
  LocalShift? _result;

  Future<void> _confirm(Map<int, int> count, int totalCents) async {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.read(tillSessionProvider);
    if (session == null) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cashConfirmTitle),
        content: Text(l10n.cashConfirmBody(formatCents(totalCents))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('close-confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _busy = true);
    final done = await ref
        .read(shiftRepositoryProvider)
        .confirmCount(
          shift: widget.shift,
          staff: session.staff,
          count: count,
          typedTotalCents: totalCents,
          now: ref.read(saleClockProvider)(),
        );
    ref
      ..invalidate(currentShiftProvider)
      ..invalidate(closedShiftsProvider);
    if (mounted) setState(() => _result = done);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final result = _result;
    return AlertDialog(
      title: Text(l10n.cashClose),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: result == null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.cashBlindHint),
                    const SizedBox(height: AppDimensions.paddingMedium),
                    CountForm(
                      key: const Key('close-count'),
                      submitLabel: l10n.cashConfirmCount,
                      busy: _busy,
                      onSubmit: _confirm,
                    ),
                  ],
                )
              : _CloseResult(shift: result),
        ),
      ),
      actions: [
        if (result == null)
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          )
        else if (result.status == 'CLOSED')
          FilledButton(
            key: const Key('close-see-z'),
            onPressed: () {
              final navigator = Navigator.of(context);
              navigator.pop();
              showDialog<void>(
                context: navigator.context,
                builder: (_) => ZReportDialog(shift: result),
              );
            },
            child: Text(l10n.cashSeeZ),
          )
        else
          TextButton(
            key: const Key('close-to-note'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonClose),
          ),
      ],
    );
  }
}

class _CloseResult extends StatelessWidget {
  const _CloseResult({required this.shift});

  final LocalShift shift;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    Widget row(String label, int cents, Key key) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
          Text(
            formatCents(cents),
            key: key,
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(
          l10n.cashExpected,
          shift.expectedCents!,
          const Key('close-expected'),
        ),
        row(l10n.cashCounted, shift.countedCents!, const Key('close-counted')),
        row(
          l10n.cashDifference,
          shift.varianceCents!,
          const Key('close-difference'),
        ),
        if (shift.flagged) ...[
          const SizedBox(height: AppDimensions.paddingSmall),
          Text(
            l10n.cashFlagged,
            key: const Key('close-flagged'),
            style: const TextStyle(color: AppColors.alertRed),
          ),
        ],
      ],
    );
  }
}

/// A flagged close waits here for its note, even after an app restart.
class _NoteNeeded extends ConsumerStatefulWidget {
  const _NoteNeeded({required this.shift});

  final LocalShift shift;

  @override
  ConsumerState<_NoteNeeded> createState() => _NoteNeededState();
}

class _NoteNeededState extends ConsumerState<_NoteNeeded> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final note = _note.text.trim();
    if (note.isEmpty) return;
    final repo = ref.read(shiftRepositoryProvider);
    await repo.finishClose(widget.shift.id, note);
    final closed = (await repo.closed(limit: 1)).single;
    if (!mounted) return;
    // Shown from the root: this panel leaves once the shift is closed.
    final navigator = Navigator.of(context, rootNavigator: true);
    ref
      ..invalidate(currentShiftProvider)
      ..invalidate(closedShiftsProvider);
    await showDialog<void>(
      context: navigator.context,
      builder: (_) => ZReportDialog(shift: closed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CloseResult(shift: widget.shift),
            const SizedBox(height: AppDimensions.paddingMedium),
            TextField(
              key: const Key('close-note'),
              controller: _note,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: l10n.cashNoteForDifference,
              ),
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(
              height: AppDimensions.preferredTouchTarget,
              child: FilledButton(
                key: const Key('close-note-save'),
                onPressed: _note.text.trim().isEmpty ? null : _save,
                child: Text(l10n.cashFinishClose),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
