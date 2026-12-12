import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/models/customer_order.dart';
import '../../../core/api/generated/models/order_end.dart';
import '../../../core/api/generated/models/order_kind.dart';
import '../../../core/api/generated/models/order_status.dart';
import '../../../core/api/generated/models/v1_orders_order_id_pause_request_body.dart';
import '../../../core/api/generated/models/v1_orders_order_id_skips_request_body.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../sale/domain/ticket.dart';
import '../data/orders_repository.dart';
import 'order_actions.dart';
import 'order_wizard.dart';

String _two(int n) => n.toString().padLeft(2, '0');
String isoDay(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whether a standing order is due on [day], skips and pauses included;
/// the same rule as the server's `isDue` (M6 brief 4.1).
bool orderDueOn(CustomerOrder o, DateTime day, {bool countSkips = true}) {
  final d = isoDay(day);
  if (o.status == OrderStatus.ended) return false;
  if (d.compareTo(o.startDate) < 0) return false;
  if (o.kind == OrderKind.oneOff) {
    if (d != o.startDate) return false;
  } else {
    if (o.endDate != null && d.compareTo(o.endDate!) > 0) return false;
    if (o.weekdays & (1 << (day.weekday - 1)) == 0) return false;
  }
  if (countSkips && o.skips.contains(d)) return false;
  final from = o.pausedFrom;
  if (from != null &&
      d.compareTo(from) >= 0 &&
      (o.pausedUntil == null || d.compareTo(o.pausedUntil!) <= 0)) {
    return false;
  }
  return true;
}

enum _Choice { edit, skip, pause, cancel }

/// **Cambiar pedido** (M26): one place to change the pieces or the time
/// from a date, skip a day, pause, or cancel, so the cashier doesn't have
/// to guess which button does what. Needs the server.
Future<bool> showOrderChange(BuildContext context, CustomerOrder order) async {
  final r = await showDialog<Object>(
    context: context,
    builder: (_) => OrderChangeDialog(order: order),
  );
  if (r == _Choice.edit && context.mounted) {
    return startOrder(context, order: order);
  }
  return r == true;
}

class OrderChangeDialog extends ConsumerStatefulWidget {
  const OrderChangeDialog({super.key, required this.order});

  final CustomerOrder order;

  @override
  ConsumerState<OrderChangeDialog> createState() => _OrderChangeState();
}

class _OrderChangeState extends ConsumerState<OrderChangeDialog> {
  _Choice _choice = _Choice.edit;
  final Set<String> _skipDays = {};
  final Set<String> _unskipDays = {};
  late DateTime _pauseFrom;
  DateTime? _pauseUntil;
  bool _pauseOpenEnded = false;
  String? _reason;
  final _reasonText = TextEditingController();
  int? _balance;
  bool _busy = false;
  String? _error;

  CustomerOrder get o => widget.order;
  bool get _standing => o.kind == OrderKind.standing;

  @override
  void initState() {
    super.initState();
    final now = ref.read(saleClockProvider)();
    _pauseFrom = _day(now).add(const Duration(days: 1));
    _pauseUntil = _pauseFrom.add(const Duration(days: 6));
    ref
        .read(restClientProvider)
        .orders
        .getCustomer(customerId: o.customerId)
        .then((c) {
          if (mounted) setState(() => _balance = c.balanceCents);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _reasonText.dispose();
    super.dispose();
  }

  String _dayLabel(AppLocalizations l10n, DateTime d) {
    final now = ref.read(saleClockProvider)();
    return '${shortDay(l10n, d, now)} · ${d.day}/${_two(d.month)}';
  }

  Future<void> _run(Future<void> Function() call) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await call();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = l10n.pdNeedsServer;
        });
      }
      return;
    }
    try {
      await ref.read(ordersRepositoryProvider).pull();
    } catch (_) {}
    if (!mounted) return;
    refreshTickets(ref);
    Navigator.of(context).pop(true);
  }

  Future<void> _confirm() async {
    final l10n = AppLocalizations.of(context)!;
    final api = ref.read(restClientProvider).orders;
    switch (_choice) {
      case _Choice.edit:
        Navigator.of(context).pop(_Choice.edit);
      case _Choice.skip:
        if (_skipDays.isEmpty && _unskipDays.isEmpty) {
          setState(() => _error = l10n.ocPickDays);
          return;
        }
        await _run(() async {
          for (final d in _skipDays) {
            await api.skipOrderDate(
              orderId: o.id,
              body: V1OrdersOrderIdSkipsRequestBody(date: d),
            );
          }
          for (final d in _unskipDays) {
            await api.unskipOrderDate(orderId: o.id, date: d);
          }
        });
      case _Choice.pause:
        if (o.status == OrderStatus.paused) {
          await _run(() => api.resumeOrder(orderId: o.id));
          return;
        }
        await _run(
          () => api.pauseOrder(
            orderId: o.id,
            body: V1OrdersOrderIdPauseRequestBody(
              from: isoDay(_pauseFrom),
              until: _pauseOpenEnded || _pauseUntil == null
                  ? null
                  : isoDay(_pauseUntil!),
            ),
          ),
        );
      case _Choice.cancel:
        final text = _reasonText.text.trim();
        final reason = _reason == null
            ? null
            : _reason == l10n.ocReasonOther
            ? (text.isEmpty ? null : text)
            : (text.isEmpty ? _reason : '$_reason: $text');
        if (reason == null) {
          setState(() => _error = l10n.ocReasonNeeded);
          return;
        }
        await _run(
          () => api.endOrder(
            orderId: o.id,
            body: OrderEnd(reason: reason),
          ),
        );
    }
  }

  Widget _option(
    _Choice c,
    IconData icon,
    String title,
    String sub, {
    bool danger = false,
  }) {
    final on = _choice == c;
    final color = danger ? AppColors.alertRed : AppColors.primaryAmberHover;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        key: Key('change-${c.name}'),
        color: on
            ? (danger ? AppColors.alertRedBg : AppColors.amberGlow)
            : AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: on
                ? color
                : (danger
                      ? AppColors.alertRed.withValues(alpha: .3)
                      : AppColors.surfaceHighlight),
            width: on ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() {
            _choice = c;
            _error = null;
          }),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: danger || on ? color : null),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: danger || on ? color : null,
                        ),
                      ),
                      Text(
                        sub,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(
    String label, {
    required bool on,
    required VoidCallback onTap,
    Key? key,
    bool strike = false,
  }) => Material(
    key: key,
    color: on ? AppColors.primaryAmber : AppColors.surfaceCard,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: on ? AppColors.primaryAmber : AppColors.surfaceHighlight,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: on ? Colors.white : AppColors.textPrimary,
            decoration: strike ? TextDecoration.lineThrough : null,
          ),
        ),
      ),
    ),
  );

  Widget _detail(AppLocalizations l10n) {
    final now = ref.read(saleClockProvider)();
    final today = _day(now);
    switch (_choice) {
      case _Choice.edit:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.ocEditTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            for (final l in o.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  l10n.ordersLine(
                    l.variantName.isEmpty || l.variantName == 'Pieza'
                        ? l.productName
                        : '${l.productName} · ${l.variantName}',
                    l.quantity,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            _hint(_standing ? l10n.ocEditHintStanding : l10n.ocEditHintOnce),
          ],
        );
      case _Choice.skip:
        final days = <DateTime>[];
        for (var i = 0; days.length < 10 && i < 60; i++) {
          final d = today.add(Duration(days: i));
          if (orderDueOn(o, d, countSkips: false)) days.add(d);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.ocSkipTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.ocSkipHint,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in days)
                  () {
                    final iso = isoDay(d);
                    final was = o.skips.contains(iso);
                    final on = was
                        ? !_unskipDays.contains(iso)
                        : _skipDays.contains(iso);
                    return _pill(
                      _dayLabel(l10n, d),
                      key: Key('skip-$iso'),
                      on: on,
                      strike: on,
                      onTap: () => setState(() {
                        _error = null;
                        if (was) {
                          _unskipDays.contains(iso)
                              ? _unskipDays.remove(iso)
                              : _unskipDays.add(iso);
                        } else {
                          _skipDays.contains(iso)
                              ? _skipDays.remove(iso)
                              : _skipDays.add(iso);
                        }
                      }),
                    );
                  }(),
              ],
            ),
            const SizedBox(height: 12),
            _hint(l10n.ocSkipNoCharge),
          ],
        );
      case _Choice.pause:
        if (o.status == OrderStatus.paused) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.ocPausedTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              _hint(
                o.pausedUntil == null
                    ? l10n.ocPausedOpen(o.pausedFrom ?? '')
                    : l10n.ocPausedRange(o.pausedFrom ?? '', o.pausedUntil!),
              ),
            ],
          );
        }
        final froms = [
          for (var i = 0; i < 4; i++) today.add(Duration(days: i)),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.ocPauseTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.ocPauseFrom,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in froms)
                  _pill(
                    _dayLabel(l10n, d),
                    key: Key('pause-from-${isoDay(d)}'),
                    on: _pauseFrom == d,
                    onTap: () => setState(() {
                      _pauseFrom = d;
                      if (_pauseUntil != null && _pauseUntil!.isBefore(d)) {
                        _pauseUntil = d;
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              l10n.ocPauseUntil,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _pill(
                  _pauseUntil == null
                      ? l10n.pdOtherDate
                      : _dayLabel(l10n, _pauseUntil!),
                  key: const Key('pause-until'),
                  on: !_pauseOpenEnded,
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _pauseUntil ?? _pauseFrom,
                      firstDate: _pauseFrom,
                      lastDate: DateTime(today.year + 1, today.month),
                    );
                    setState(() {
                      _pauseOpenEnded = false;
                      if (d != null) _pauseUntil = d;
                    });
                  },
                ),
                _pill(
                  l10n.ocPauseOpen,
                  key: const Key('pause-open'),
                  on: _pauseOpenEnded,
                  onTap: () => setState(() => _pauseOpenEnded = true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _hint(
              _pauseOpenEnded || _pauseUntil == null
                  ? l10n.ocPauseSummaryOpen(_dayLabel(l10n, _pauseFrom))
                  : l10n.ocPauseSummary(
                      _dayLabel(l10n, _pauseFrom),
                      _dayLabel(
                        l10n,
                        _pauseUntil!.add(const Duration(days: 1)),
                      ),
                    ),
            ),
          ],
        );
      case _Choice.cancel:
        final reasons = [
          l10n.ocReasonNoLonger,
          l10n.ocReasonClosed,
          l10n.ocReasonMistake,
          l10n.ocReasonOther,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.ocCancelTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.alertRed,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.ocCancelHint,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, r) in reasons.indexed)
                  _pill(
                    r,
                    key: Key('cancel-reason-$i'),
                    on: _reason == r,
                    onTap: () => setState(() {
                      _reason = r;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('cancel-note'),
              controller: _reasonText,
              maxLength: 150,
              decoration: InputDecoration(
                hintText: l10n.ocReasonHint,
                border: const OutlineInputBorder(),
              ),
            ),
            if ((_balance ?? 0) > 0)
              _hint(l10n.ocCancelBalance(formatCents(_balance!))),
          ],
        );
    }
  }

  Widget _hint(String text) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 4),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.amberGlow,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.primaryAmberHover,
        fontSize: 14.5,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final letters = l10n.ordersWeekdayLetters.split(',');
    final schedule = _standing
        ? l10n.pdWeekly(
            [
              for (var i = 0; i < 7; i++)
                if (o.weekdays & (1 << i) != 0) letters[i],
            ].join(' '),
          )
        : l10n.pdOnce;
    final confirm = switch (_choice) {
      _Choice.edit => l10n.ocEditOpen,
      _Choice.skip => l10n.ocSkipSave,
      _Choice.pause =>
        o.status == OrderStatus.paused ? l10n.ocResume : l10n.ocPauseSave,
      _Choice.cancel => l10n.ocCancelSave,
    };
    return Dialog(
      key: const Key('order-change'),
      insetPadding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 940, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 320,
                child: ListView(
                  children: [
                    Text(
                      o.customerName,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      [schedule, o.pickupTime].join(' · '),
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    if (o.status == OrderStatus.paused)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          l10n.ocIsPaused,
                          style: const TextStyle(
                            color: AppColors.warningOrange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.ocWhat.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .4,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _option(
                      _Choice.edit,
                      Icons.edit_outlined,
                      l10n.ocEdit,
                      _standing ? l10n.ocEditSub : l10n.ocEditSubOnce,
                    ),
                    if (_standing) ...[
                      _option(
                        _Choice.skip,
                        Icons.event_busy_outlined,
                        l10n.ocSkip,
                        l10n.ocSkipSub,
                      ),
                      _option(
                        _Choice.pause,
                        o.status == OrderStatus.paused
                            ? Icons.play_arrow_outlined
                            : Icons.pause_outlined,
                        o.status == OrderStatus.paused
                            ? l10n.ocResume
                            : l10n.ocPause,
                        l10n.ocPauseSub,
                      ),
                    ],
                    _option(
                      _Choice.cancel,
                      Icons.close,
                      l10n.ocCancel,
                      l10n.ocCancelSub,
                      danger: true,
                    ),
                  ],
                ),
              ),
              const VerticalDivider(
                width: 40,
                color: AppColors.surfaceHighlight,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(child: _detail(l10n)),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _error!,
                          key: const Key('change-error'),
                          style: const TextStyle(color: AppColors.alertRed),
                        ),
                      ),
                    Row(
                      children: [
                        OutlinedButton(
                          key: const Key('change-close'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(130, 50),
                          ),
                          onPressed: () => Navigator.of(context).pop(false),
                          child: Text(l10n.commonClose),
                        ),
                        const Spacer(),
                        SizedBox(
                          height: 52,
                          width: 270,
                          child: FilledButton(
                            key: const Key('change-confirm'),
                            style: _choice == _Choice.cancel
                                ? FilledButton.styleFrom(
                                    backgroundColor: AppColors.alertRed,
                                  )
                                : null,
                            onPressed: _busy ? null : _confirm,
                            child: Text(
                              confirm,
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                      ],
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
}
