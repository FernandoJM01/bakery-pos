import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/edition/edition.dart';
import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../auth/domain/till_auth_state.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/documents.dart';
import '../../printing/domain/escpos.dart';
import '../../sale/data/sale_repository.dart';
import '../../sale/domain/ticket.dart';
import '../../sale/presentation/discount_dialog.dart';
import '../data/shift_live.dart';
import '../data/shift_repository.dart';
import '../domain/cash_totals.dart';
import 'cash_screen.dart';
import 'movement_dialog.dart';
import 'printer_dialog.dart';
import 'z_report_dialog.dart';

/// Ink for the dark band and its muted words.
const _ink = Color(0xFF1C1917);
const _inkMuted = Color(0xFFA8A29E);
const _paper = Color(0xFFFFFEFB);
const _side = Color(0xFFEFE9E1);

String _hm(DateTime t) {
  final l = t.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:'
      '${l.minute.toString().padLeft(2, '0')}';
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
}

/// Who may see what the drawer should hold. A cashier counts blind (M4.3),
/// so only a manager sees the expected amount and the live corte.
bool seesExpected(TillSession? s) => s?.hasPermission('reports.branch') == true;

/// The till's folio prefix, for labels such as T1-Z0007.
final _folioPrefixProvider = FutureProvider.autoDispose<String>(
  (ref) async => await ref.read(saleRepositoryProvider).folioPrefix() ?? '',
);

/// The open shift's Caja (M27): the day on the left, the drawer, actions
/// and movements in the middle, the corte X and past cortes on the right.
class OpenShiftView extends ConsumerWidget {
  const OpenShiftView({super.key, required this.shift});

  final LocalShift shift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(shiftLiveProvider).value;
    final manager = seesExpected(ref.watch(tillSessionProvider));
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 1100;
        final middle = _Middle(shift: shift, live: live, manager: manager);
        if (!wide) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _DayPanel(shift: shift, live: live, manager: manager),
              const SizedBox(height: 12),
              SizedBox(height: 760, child: middle),
              const SizedBox(height: 12),
              SizedBox(
                height: 640,
                child: _RightPanel(live: live, manager: manager),
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 250,
              child: _DayPanel(shift: shift, live: live, manager: manager),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
                child: middle,
              ),
            ),
            SizedBox(
              width: 300,
              child: _RightPanel(live: live, manager: manager),
            ),
          ],
        );
      },
    );
  }
}

/// No shift open: the float count, with the past cortes beside it.
class ClosedShiftView extends StatelessWidget {
  const ClosedShiftView({super.key, required this.child});

  /// The count to open, or the note a flagged close still needs.
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth < 1100) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Upright tablets set up the printer here too.
            const _PrinterRow(),
            const SizedBox(height: 8),
            child,
            const SizedBox(height: 12),
            const SizedBox(height: 480, child: PastShiftsCard()),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
              children: [
                const _PrinterRow(),
                const SizedBox(height: 14),
                child,
              ],
            ),
          ),
          Container(
            width: 340,
            color: _side,
            padding: const EdgeInsets.all(18),
            child: const PastShiftsCard(),
          ),
        ],
      );
    },
  );
}

class _PrinterRow extends StatelessWidget {
  const _PrinterRow();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('printer-open'),
        icon: const Icon(Icons.print_outlined),
        label: Text(l10n.printerTitle),
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const PrinterDialog(),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- left

class _DayPanel extends ConsumerWidget {
  const _DayPanel({
    required this.shift,
    required this.live,
    required this.manager,
  });

  final LocalShift shift;
  final ShiftLive? live;
  final bool manager;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final now = ref.watch(saleClockProvider)();
    final open = now.difference(shift.openedAt);
    final light = !ref.watch(capabilitiesProvider).usesServer;
    final drop = live?.suggestedDropCents;
    final dropped =
        live?.events.any((e) => e.reason == CashReason.safeDrop.json) ?? false;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(right: BorderSide(color: AppColors.surfaceHighlight)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primaryAmber,
                foregroundColor: Colors.white,
                child: Text(
                  _initials(shift.openedByName),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.cashShiftOf(shift.openedByName),
                      key: const Key('shift-open'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.cashOpenFor(open.inHours, open.inMinutes % 60),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _Caption(l10n.cashDayTitle),
          const SizedBox(height: 14),
          _Step(
            state: _StepState.done,
            title: l10n.cashStepOpen,
            detail: l10n.cashStepOpenDetail(
              _hm(shift.openedAt),
              formatCents(shift.floatCents),
            ),
          ),
          _Step(
            state: _StepState.now,
            number: 2,
            title: l10n.cashStepSell,
            detail: live == null
                ? ''
                : live!.lastSaleAt == null
                ? l10n.cashStepSellNone
                : l10n.cashStepSellDetail(
                    live!.tickets,
                    _hm(live!.lastSaleAt!),
                  ),
          ),
          _Step(
            key: const Key('step-safe-drop'),
            state: dropped
                ? _StepState.done
                : drop != null
                ? _StepState.alert
                : _StepState.later,
            number: 3,
            title: l10n.cashStepDrop,
            detail: dropped
                ? l10n.cashStepDropDone
                : drop == null
                ? l10n.cashStepDropLater(formatCents(safeDropThresholdCents))
                : manager
                ? l10n.cashStepDropNow(formatCents(safeDropThresholdCents))
                : l10n.cashStepDropTell,
          ),
          _Step(
            state: _StepState.later,
            number: 4,
            title: l10n.cashStepClose,
            detail: l10n.cashStepCloseDetail,
            last: !light,
          ),
          if (light)
            _Step(
              state: _StepState.later,
              number: 5,
              title: l10n.cashStepBackup,
              detail: l10n.cashStepBackupDetail,
              last: true,
            ),
          const Spacer(),
          Material(
            color: AppColors.backgroundDeep,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: const Key('printer-open'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => const PrinterDialog(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.print_outlined, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.printerTitle,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
      color: AppColors.textMuted,
    ),
  );
}

enum _StepState { done, now, alert, later }

class _Step extends StatelessWidget {
  const _Step({
    super.key,
    required this.state,
    required this.title,
    required this.detail,
    this.number = 1,
    this.last = false,
  });

  final _StepState state;
  final int number;
  final String title;
  final String detail;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (state) {
      _StepState.done => (AppColors.successGreenBg, AppColors.successGreen),
      _StepState.now => (AppColors.primaryAmber, Colors.white),
      _StepState.alert => (const Color(0xFFFFFAEB), const Color(0xFFB54708)),
      _StepState.later => (AppColors.surfaceElevated, AppColors.textMuted),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  boxShadow: state == _StepState.now
                      ? const [
                          BoxShadow(color: Color(0xFFFFE4D5), spreadRadius: 5),
                        ]
                      : null,
                ),
                child: switch (state) {
                  _StepState.done => Icon(Icons.check, size: 18, color: fg),
                  _StepState.alert => Icon(
                    Icons.priority_high,
                    size: 18,
                    color: fg,
                  ),
                  _ => Text(
                    number.toString(),
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                },
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: AppColors.surfaceHighlight,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 6, bottom: last ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: state == _StepState.alert
                          ? const Color(0xFFB54708)
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (detail.isNotEmpty)
                    Text(
                      detail,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------- middle

class _Middle extends ConsumerWidget {
  const _Middle({
    required this.shift,
    required this.live,
    required this.manager,
  });

  final LocalShift shift;
  final ShiftLive? live;
  final bool manager;

  Future<void> _move(
    BuildContext context,
    WidgetRef ref,
    CashKind kind, {
    CashReason? reason,
    int? amountCents,
  }) async {
    await showDialog<bool>(
      context: context,
      builder: (_) => MovementDialog(
        shift: shift,
        kind: kind,
        reason: reason,
        amountCents: amountCents,
      ),
    );
    ref.invalidate(shiftLiveProvider);
  }

  Future<void> _drawer(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final session = ref.read(tillSessionProvider);
    if (session == null) return;
    String? approver;
    if (!session.hasPermission('cash.open_drawer_no_sale')) {
      final result = await ref.read(approvalRequesterProvider)(
        context,
        action: 'cash.open_drawer_no_sale',
      );
      if (result == null) return;
      approver = approverOf(result);
    }
    await ref
        .read(tillDatabaseProvider)
        .recordDrawerOpened(
          staffId: session.staff.id,
          approverStaffId: approver,
          at: ref.read(saleClockProvider)().toUtc(),
        );
    ref.invalidate(shiftLiveProvider);
    final ok = await ref.read(printerServiceProvider).kickDrawer();
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.printFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final drop = live?.suggestedDropCents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DrawerBand(
          live: live,
          floatCents: shift.floatCents,
          manager: manager,
          onDrop: drop == null || !manager
              ? null
              : () => _move(
                  context,
                  ref,
                  CashKind.cashOut,
                  reason: CashReason.safeDrop,
                  amountCents: drop,
                ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 4.2,
          children: [
            _Action(
              key: const Key('cash-in'),
              icon: Icons.arrow_upward,
              tint: AppColors.successGreen,
              tintBg: AppColors.successGreenBg,
              title: l10n.cashPutIn,
              hint: l10n.cashPutInHint,
              onTap: () => _move(context, ref, CashKind.cashIn),
            ),
            _Action(
              key: const Key('cash-out'),
              icon: Icons.arrow_downward,
              tint: AppColors.alertRed,
              tintBg: AppColors.alertRedBg,
              title: l10n.cashTakeOut,
              hint: l10n.cashTakeOutHint,
              onTap: () => _move(context, ref, CashKind.cashOut),
            ),
            _Action(
              key: const Key('cash-drawer'),
              icon: Icons.point_of_sale,
              tint: AppColors.textPrimary,
              tintBg: AppColors.surfaceElevated,
              title: l10n.cashOpenDrawer,
              hint: l10n.cashOpenDrawerHint,
              onTap: () => _drawer(context, ref),
            ),
            _Action(
              key: const Key('cash-close'),
              icon: Icons.lock_outline,
              tint: Colors.white,
              tintBg: Colors.white24,
              filled: true,
              title: l10n.cashClose,
              hint: l10n.cashCloseHint,
              onTap: () async {
                await showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => BlindCloseDialog(shift: shift),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(child: _Movements(events: live?.events)),
      ],
    );
  }
}

class _DrawerBand extends StatelessWidget {
  const _DrawerBand({
    required this.live,
    required this.floatCents,
    required this.manager,
    required this.onDrop,
  });

  final ShiftLive? live;
  final int floatCents;
  final bool manager;
  final VoidCallback? onDrop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final l = live;
    Widget part(String label, int cents, {Color? color, Key? key}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11.5, color: _inkMuted)),
        Text(
          formatCents(cents),
          key: key,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color ?? Colors.white,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
    Widget op(String s) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Text(s, style: const TextStyle(color: Color(0xFF78716C))),
    );
    const plus = '+';
    const minus = '−';
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      manager ? l10n.cashShouldHave : l10n.cashBlindTitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFFD6D3D1),
                      ),
                    ),
                    if (manager && l != null)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatCents(l.expectedCents),
                          key: const Key('live-expected'),
                          style: const TextStyle(
                            fontSize: 54,
                            height: 1.1,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.5,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          l10n.cashBlindHint2,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (onDrop != null)
                FilledButton(
                  key: const Key('cash-suggest-drop'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFFAEB),
                    foregroundColor: const Color(0xFF7A2E0E),
                    minimumSize: const Size(0, 44),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: onDrop,
                  child: Text(
                    l10n.cashDropSuggested(formatCents(l!.suggestedDropCents!)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (l != null)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              runSpacing: 8,
              children: [
                part(l10n.cashFloat, floatCents),
                if (manager) ...[
                  op(plus),
                  part(l10n.cashSalesCash, l.cashTakenCents),
                ],
                op(plus),
                part(
                  l10n.cashIns,
                  l.cashInCents,
                  color: const Color(0xFF86EFAC),
                ),
                op(minus),
                part(
                  l10n.cashOuts,
                  l.cashOutCents,
                  color: const Color(0xFFFCA5A5),
                ),
              ],
            ),
          if (manager && l != null && l.expectedCents > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    for (final (cents, color) in [
                      (floatCents, const Color(0xFF78716C)),
                      (l.cashTakenCents, AppColors.primaryAmber),
                      (l.cashInCents, const Color(0xFF22C55E)),
                    ])
                      if (cents > 0)
                        Expanded(
                          flex: cents,
                          child: Container(
                            color: color,
                            margin: const EdgeInsets.only(right: 3),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    super.key,
    required this.icon,
    required this.tint,
    required this.tintBg,
    required this.title,
    required this.hint,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final Color tint;
  final Color tintBg;
  final String title;
  final String hint;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) => Material(
    color: filled ? AppColors.primaryAmber : AppColors.surfaceCard,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: filled
          ? BorderSide.none
          : const BorderSide(color: AppColors.surfaceHighlight),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tintBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: filled ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: filled
                          ? const Color(0xFFFFE4D5)
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Movements extends StatelessWidget {
  const _Movements({required this.events});

  final List<ShiftEvent>? events;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const head = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.textMuted,
    );
    Widget row(List<Widget> cells) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 56, child: cells[0]),
        SizedBox(width: 82, child: cells[1]),
        Expanded(child: cells[2]),
        SizedBox(width: 110, child: cells[3]),
        SizedBox(
          width: 96,
          child: Align(alignment: Alignment.topRight, child: cells[4]),
        ),
      ],
    );
    final list = events ?? const <ShiftEvent>[];
    return Container(
      key: const Key('cash-movements'),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.surfaceHighlight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              l10n.cashMovementsTitle,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.surfaceHighlight),
              ),
            ),
            child: row([
              Text(l10n.cashColTime, style: head),
              Text(l10n.cashColKind, style: head),
              Text(l10n.cashColWhat, style: head),
              Text(l10n.cashColWho, style: head),
              Text(l10n.cashColAmount, style: head),
            ]),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text(
                      l10n.cashNoMovements,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      color: AppColors.surfaceElevated,
                    ),
                    itemBuilder: (context, i) {
                      final e = list[i];
                      final (tag, tagBg, tagFg) = switch (e.kind) {
                        'IN' => (
                          l10n.cashKindIn,
                          AppColors.successGreenBg,
                          AppColors.successGreen,
                        ),
                        'OUT' => (
                          l10n.cashKindOut,
                          AppColors.alertRedBg,
                          AppColors.alertRed,
                        ),
                        _ => (
                          l10n.cashKindDrawer,
                          AppColors.surfaceElevated,
                          AppColors.textMuted,
                        ),
                      };
                      final detail = [
                        if (e.note != null) e.note!,
                        if (e.payee != null) e.payee!,
                      ].join(' · ');
                      return Padding(
                        key: Key('cash-event-$i'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: row([
                          Text(
                            _hm(e.at),
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                          Align(
                            alignment: Alignment.topLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tagBg,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                tag,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: tagFg,
                                ),
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.reason == null
                                    ? l10n.cashDrawerNoSale
                                    : cashReasonLabel(l10n, e.reason!),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (detail.isNotEmpty)
                                Text(
                                  detail,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.staffName,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              if (e.approverName != null)
                                Text(
                                  l10n.cashApprovedBy(e.approverName!),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              // Caja sin PIN: what the owner will look at.
                              if (e.noPin)
                                Text(
                                  [
                                    e.urgent ? l10n.npTagUrgent : l10n.npTag,
                                    ?e.slipFolio,
                                  ].join(' · '),
                                  key: Key('cash-event-no-pin-$i'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: e.urgent
                                        ? AppColors.alertRed
                                        : const Color(0xFFB54708),
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            e.amountCents == null
                                ? '—'
                                : e.kind == 'OUT'
                                ? '−${formatCents(e.amountCents!)}'
                                : '+${formatCents(e.amountCents!)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: e.kind == 'OUT'
                                  ? AppColors.alertRed
                                  : e.kind == 'IN'
                                  ? AppColors.successGreen
                                  : AppColors.textMuted,
                            ),
                          ),
                        ]),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- right

class _RightPanel extends StatelessWidget {
  const _RightPanel({required this.live, required this.manager});

  final ShiftLive? live;
  final bool manager;

  @override
  Widget build(BuildContext context) => Container(
    color: _side,
    padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (manager && live != null) ...[
          _CorteX(live: live!),
          const SizedBox(height: 14),
        ],
        const Expanded(child: PastShiftsCard()),
      ],
    ),
  );
}

class _CorteX extends ConsumerWidget {
  const _CorteX({required this.live});

  final ShiftLive live;

  List<PrintLine> _lines(
    AppLocalizations l10n,
    BusinessInfo business,
    DateTime now,
  ) => [
    PrintLine(business.tradeName, bold: true, center: true),
    PrintLine(l10n.cashCorteX, center: true),
    PrintLine(formatPrintDate(now), center: true),
    const PrintLine.rule(),
    PrintLine(l10n.hiTickets, right: live.tickets.toString()),
    PrintLine(l10n.cashXCash, right: formatCents(live.cashSalesCents)),
    if (live.prepaidSalesCents > 0)
      PrintLine(l10n.cashXPrepaid, right: formatCents(live.prepaidSalesCents)),
    if (live.prepaymentsCents > 0)
      PrintLine(l10n.cashXDeposits, right: formatCents(live.prepaymentsCents)),
    const PrintLine.rule(),
    PrintLine(l10n.cashIns, right: formatCents(live.cashInCents)),
    PrintLine(l10n.cashOuts, right: '−${formatCents(live.cashOutCents)}'),
    if (live.refundCents > 0)
      PrintLine(l10n.hiReturned, right: '−${formatCents(live.refundCents)}'),
    if (live.voidCount > 0)
      PrintLine(l10n.hiVoided, right: live.voidCount.toString()),
    const PrintLine.rule(),
    PrintLine(l10n.cashXTotal, right: formatCents(live.netCents), bold: true),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final lines = _lines(
      l10n,
      ref.watch(businessInfoProvider),
      ref.watch(saleClockProvider)(),
    );
    const mono = TextStyle(
      fontFamily: 'monospace',
      fontSize: 13,
      color: Color(0xFF292524),
      height: 1.5,
    );
    return Column(
      key: const Key('corte-x'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.cashCorteXLive,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              key: const Key('corte-x-print'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final ok = await ref.read(printerServiceProvider).print(lines);
                if (!ok) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.printFailed)),
                  );
                }
              },
              child: Text(l10n.cashPrint),
            ),
          ],
        ),
        PhysicalShape(
          color: _paper,
          elevation: 3,
          shadowColor: Colors.black26,
          clipper: const _TornBottom(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final l in lines)
                  if (l.left.isEmpty && l.right == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 5),
                      child: _Dashes(),
                    )
                  else if (l.center)
                    Text(
                      l.left,
                      textAlign: TextAlign.center,
                      style: mono.copyWith(
                        fontWeight: l.bold ? FontWeight.w700 : null,
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.left,
                            style: mono.copyWith(
                              fontWeight: l.bold ? FontWeight.w700 : null,
                            ),
                          ),
                        ),
                        Text(
                          l.right ?? '',
                          style: mono.copyWith(fontWeight: FontWeight.w700),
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

class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Row(
      children: [
        for (var i = 0; i < c.maxWidth ~/ 8; i++)
          Container(
            width: 5,
            height: 1.5,
            margin: const EdgeInsets.only(right: 3),
            color: const Color(0xFFD6D3D1),
          ),
      ],
    ),
  );
}

/// The zigzag edge where a ticket is torn off the printer.
class _TornBottom extends CustomClipper<Path> {
  const _TornBottom();

  @override
  Path getClip(Size size) {
    const tooth = 8.0;
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - tooth);
    var x = size.width;
    var down = true;
    while (x > 0) {
      x -= tooth;
      p.lineTo(x < 0 ? 0 : x, down ? size.height : size.height - tooth);
      down = !down;
    }
    return p..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Cortes anteriores: each closed shift with how it came out; a tap shows
/// the Z to see or reprint.
class PastShiftsCard extends ConsumerWidget {
  const PastShiftsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final shifts = ref.watch(closedShiftsProvider).value ?? const [];
    final prefix = ref.watch(_folioPrefixProvider).value ?? '';
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.surfaceElevated),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.cashPastShifts,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.cashPastHint,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: shifts.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        l10n.cashNoPastShifts,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: shifts.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      color: AppColors.surfaceElevated,
                    ),
                    itemBuilder: (context, i) {
                      final s = shifts[i];
                      final v = s.varianceCents ?? 0;
                      final (label, bg, fg) = v == 0
                          ? (
                              l10n.cashBalanced,
                              AppColors.successGreenBg,
                              AppColors.successGreen,
                            )
                          : v < 0
                          ? (
                              l10n.cashShort(formatCents(-v)),
                              AppColors.alertRedBg,
                              AppColors.alertRed,
                            )
                          : (
                              l10n.cashOver(formatCents(v)),
                              AppColors.amberGlow,
                              AppColors.primaryAmberHover,
                            );
                      return InkWell(
                        key: Key('past-shift-${s.zNumber}'),
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => ZReportDialog(shift: s),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      formatZLabel(prefix, s.zNumber ?? 0),
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      l10n.cashPastWhen(
                                        formatPrintDate(s.closedAt!),
                                        s.closedByName ?? s.openedByName,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: fg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
