import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/money/money.dart';
import '../../../core/onboarding/tour.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../auth/domain/approval_models.dart';
import '../../cash/data/shift_repository.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/documents.dart';
import '../../stock/data/stock_repository.dart';
import '../../stock/domain/stock_math.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../data/held_ticket_repository.dart';
import '../data/refund_repository.dart';
import '../data/sale_repository.dart';
import '../domain/ticket.dart';
import 'discount_dialog.dart';
import 'held_tickets.dart';
import 'merma_dialog.dart';
import 'option_picker.dart';
import 'payment_dialog.dart';
import 'receipt_dialog.dart';
import 'refund_dialog.dart';

SaleItem saleItemOf(GridProduct p, GridVariant v, {bool dayOld = false}) =>
    SaleItem(
      variantId: v.id,
      productName: p.name,
      variantName: v.name,
      unitPriceCents: dayOld
          ? dayOldPrice(v.priceCents, p.dayOldBp!)
          : v.priceCents,
      dayOld: dayOld,
      fullPriceCents: v.priceCents,
      ivaRateId: p.ivaRateId,
      ivaBp: p.ivaBp,
      iepsRateId: p.iepsRateId,
      iepsBp: p.iepsBp,
    );

/// Asks before throwing away a ticket with lines, and records it
/// (`sale.ticket_discarded`). True when the ticket is now empty.
Future<bool> confirmDiscardTicket(BuildContext context, WidgetRef ref) async {
  final ticket = ref.read(ticketProvider);
  if (ticket.isEmpty) return true;
  final l10n = AppLocalizations.of(context)!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.saleClearTitle),
      content: Text(l10n.saleClearBody(ticket.unitCount)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('ticket-clear-confirm'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.alertRed),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.saleClearConfirm),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  final staffId = ref.read(tillSessionProvider)?.staff.id;
  if (staffId != null) {
    await ref
        .read(saleRepositoryProvider)
        .discardTicket(ticket, staffId, ref.read(saleClockProvider)());
  }
  ref.read(ticketProvider.notifier).clear();
  return true;
}

/// The sale screen (approved wireframe): the product grid on the left, the
/// ticket on the right.
class SaleScreen extends ConsumerWidget {
  const SaleScreen({super.key});

  /// Design option A: a tap adds one fresh piece (or one day-old on the
  /// "Día anterior" tab) with no question; a product with several options
  /// still asks which. [quantity] comes from a long press's keypad.
  Future<void> _onProduct(
    BuildContext context,
    WidgetRef ref,
    GridProduct p, {
    required bool dayOld,
    int quantity = 1,
  }) async {
    final notifier = ref.read(ticketProvider.notifier);
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    // Read at once: a tap adds to the ticket with no wait.
    final stock = ref.read(stockViewProvider).value ?? const {};

    // Fresh on the grid's first tab; the variants with day-old pieces on
    // the second (M6.2).
    final options = [
      for (final v in p.variants)
        if (!dayOld)
          saleItemOf(p, v)
        else if (p.dayOldBp != null && (stock[v.id]?.dayOld ?? 0) > 0)
          saleItemOf(p, v, dayOld: true),
    ];
    if (options.isEmpty) return;
    final OptionPick? picked = options.length == 1
        ? [(options.single, quantity)]
        : await showOptionPicker(
            context,
            product: p,
            options: options,
            dayOldStock: {
              for (final v in p.variants) v.id: stock[v.id]?.dayOld ?? 0,
            },
            color: tillHexColor(
              ref
                  .read(tillCatalogProvider)
                  .value
                  ?.categories
                  .where((c) => c.id == p.categoryId)
                  .firstOrNull
                  ?.color,
            ),
          );
    if (picked == null) return;
    for (final (item, count) in picked) {
      for (var i = 0; i < count; i++) {
        notifier.add(item);
      }
    }

    // A warning only: the bread in front of the cashier is more real than
    // any number, so the sale goes on (M5 brief 2).
    final lines = ref.read(ticketProvider).lines;
    for (final (item, _) in picked) {
      final known = stock[item.variantId];
      if (known == null) continue;
      final onTicket = lines
          .where((l) => l.item.variantId == item.variantId)
          .fold(0, (a, l) => a + l.quantity);
      if (onTicket > known.onHand) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.saleStockLow(item.productName))),
        );
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stockView = ref.watch(stockViewProvider).value ?? const {};
    final onTicket = <String, int>{};
    final onTicketDayOld = <String, int>{};
    for (final l in ref.watch(ticketProvider).lines) {
      (l.item.dayOld ? onTicketDayOld : onTicket).update(
        l.item.variantId,
        (q) => q + l.quantity,
        ifAbsent: () => l.quantity,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          key: TourTargets.of('till.grid'),
          child: ProductGridScreen(
            onProductTap: (p, {required dayOld}) =>
                _onProduct(context, ref, p, dayOld: dayOld),
            onProductLongPress: (p, {required dayOld}) async {
              final n = await showQuantityKeypad(
                context,
                productName: p.name,
                dayOld: dayOld,
              );
              if (n != null && n > 0 && context.mounted) {
                await _onProduct(context, ref, p, dayOld: dayOld, quantity: n);
              }
            },
            onTicket: onTicket,
            onTicketDayOld: onTicketDayOld,
            dayOldStock: {
              for (final e in stockView.entries)
                if (e.value.dayOld > 0) e.key: e.value.dayOld,
            },
            bagStock: {
              for (final e in stockView.entries)
                if (e.value.onHand > 0) e.key: e.value.onHand,
            },
          ),
        ),
        const VerticalDivider(width: 1, color: AppColors.surfaceHighlight),
        SizedBox(
          key: TourTargets.of('till.ticket'),
          width: 380,
          child: const TicketPanel(),
        ),
      ],
    );
  }
}

class TicketPanel extends ConsumerWidget {
  const TicketPanel({super.key});

  Future<void> _pay(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(saleRepositoryProvider);
    final session = ref.read(tillSessionProvider);
    if (session == null || ref.read(ticketProvider).isEmpty) return;
    if (await ref.read(tillDatabaseProvider).openShiftId() == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saleNoShift)));
      return;
    }
    if (!context.mounted) return;
    var ticket = ref.read(ticketProvider).withoutApprovalsBy(session.staff.id);
    final prefix = await repo.folioPrefix();
    if (!context.mounted) return;
    if (prefix == null || prefix.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saleNoFolio)));
      return;
    }
    final limit = await repo.discountLimitBp();
    if (!context.mounted) return;
    if (ticket.needsApproval(limit) &&
        !session.hasPermission('sale.discount_over_limit')) {
      final result = await ref.read(approvalRequesterProvider)(
        context,
        action: 'sale.discount_over_limit',
      );
      if (!context.mounted) return;
      if (result == null) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.saleDiscountApprovalNeeded)),
        );
        return;
      }
      ticket = ticket.approvedBy(switch (result) {
        OnlineApprovalResult r => r.approverStaffId,
        OfflineApprovalResult r => r.approverStaffId,
      }, limit);
      ref.read(ticketProvider.notifier).restore(ticket);
    }
    final toPay = ticket;
    final receipt = await showDialog<SaleReceipt>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PaymentDialog(
        totalCents: toPay.totals.totalCents,
        onFinish: (tendered) => repo.completeSale(
          ticket: toPay,
          cashier: session.staff,
          tenderedCents: tendered,
          now: ref.read(saleClockProvider)(),
        ),
      ),
    );
    if (receipt == null || !context.mounted) return;
    ref.read(ticketProvider.notifier).clear();
    ref.invalidate(stockViewProvider);
    final branch = ref.read(enrolledBranchNameProvider).value;
    final doc = receiptDocument(
      l10n,
      receipt,
      branch,
      business: ref.read(businessInfoProvider),
    );
    final printer = ref.read(printerServiceProvider);
    // A cash sale opens the drawer with its ticket. Printing never holds up
    // the sale: the receipt stays on screen with a button to try again.
    final hasPrinter = await printer.config() != null;
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReceiptDialog(
        receipt: receipt,
        firstPrint: hasPrinter ? printer.print(doc, openDrawer: true) : null,
        onPrint: hasPrinter ? () => printer.print(doc) : null,
      ),
    );
  }

  Future<void> _refund(
    BuildContext context,
    WidgetRef ref,
    RefundKind kind,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    if (await ref.read(tillDatabaseProvider).openShiftId() == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saleNoShift)));
      return;
    }
    if (!context.mounted) return;
    final result = await showRefundFlow(context, kind);
    if (result != null && context.mounted) {
      // The money comes out of the drawer.
      await ref.read(printerServiceProvider).kickDrawer();
      if (context.mounted) await showRefundDone(context, kind, result);
    }
  }

  Future<void> _ticketDiscount(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final ticket = ref.read(ticketProvider);
    final choice = await showDiscountDialog(
      context,
      title: l10n.saleDiscountTicketTitle,
      baseCents: ticket.totals.afterLineCents,
      current: ticket.orderDiscount,
    );
    if (choice != null) {
      ref.read(ticketProvider.notifier).setOrderDiscount(choice.discount);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ticket = ref.watch(ticketProvider);
    final totals = ticket.totals;
    final heldCount = ref.watch(heldTicketsProvider).value?.length ?? 0;
    final shift = ref.watch(currentShiftProvider);
    final noShift =
        shift.hasValue &&
        (shift.value == null || shift.value!.status != 'OPEN');
    final mayWaste =
        ref.watch(tillSessionProvider)?.hasPermission('stock.waste') == true;

    return Material(
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (noShift)
              MaterialBanner(
                key: const Key('no-shift-banner'),
                content: Text(l10n.saleNoShift),
                actions: [
                  TextButton(
                    key: const Key('no-shift-open'),
                    onPressed: () => context.go(AppRoutes.tillCash),
                    child: Text(l10n.saleOpenShift),
                  ),
                ],
              ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.saleTicketTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('ticket-clear'),
                  tooltip: l10n.saleClear,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: ticket.isEmpty
                      ? null
                      : () => confirmDiscardTicket(context, ref),
                ),
              ],
            ),
            Row(
              children: [
                OutlinedButton.icon(
                  key: const Key('ticket-hold'),
                  icon: const Icon(Icons.pause_circle_outline),
                  label: Text(l10n.saleHold),
                  onPressed: ticket.isEmpty
                      ? null
                      : () => holdCurrentTicket(context, ref),
                ),
                const SizedBox(width: AppDimensions.paddingSmall),
                Expanded(
                  child: TextButton(
                    key: const Key('held-open'),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const HeldTicketsDialog(),
                    ),
                    child: Text(l10n.saleHeldOpen(heldCount)),
                  ),
                ),
                PopupMenuButton<RefundKind>(
                  key: const Key('sale-menu'),
                  tooltip: l10n.saleMenu,
                  onSelected: (kind) => _refund(context, ref, kind),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      key: const Key('menu-refund'),
                      value: RefundKind.refund,
                      child: Text(l10n.saleMenuRefund),
                    ),
                    PopupMenuItem(
                      key: const Key('menu-void'),
                      value: RefundKind.voidSale,
                      child: Text(l10n.saleMenuVoid),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ticket.isEmpty
                  ? Center(
                      child: Text(
                        l10n.saleTicketEmpty,
                        key: const Key('ticket-empty'),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      key: const Key('ticket-lines'),
                      itemCount: ticket.lines.length,
                      itemBuilder: (context, i) => _LineTile(
                        index: i,
                        line: ticket.lines[i],
                        lineGross: totals.lines[i].grossCents,
                        lineDiscount: totals.lines[i].lineDiscountCents,
                      ),
                    ),
            ),
            const Divider(),
            if (totals.discountCents > 0) ...[
              _Amount(l10n.saleSubtotal, formatCents(totals.grossCents)),
              _Amount(
                l10n.saleDiscounts,
                '−${formatCents(totals.discountCents)}',
                valueKey: const Key('ticket-discounts'),
              ),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.saleTotal,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                Text(
                  formatCents(totals.totalCents),
                  key: const Key('ticket-total'),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.paddingMedium),
            Row(
              children: [
                SizedBox(
                  key: TourTargets.of('till.discount'),
                  height: AppDimensions.preferredTouchTarget,
                  child: OutlinedButton.icon(
                    key: const Key('ticket-discount'),
                    icon: const Icon(Icons.percent),
                    label: Text(l10n.saleDiscountButton),
                    onPressed: ticket.isEmpty
                        ? null
                        : () => _ticketDiscount(context, ref),
                  ),
                ),
                if (mayWaste) ...[
                  const SizedBox(width: AppDimensions.paddingSmall),
                  SizedBox(
                    key: TourTargets.of('till.merma'),
                    height: AppDimensions.preferredTouchTarget,
                    child: OutlinedButton(
                      key: const Key('ticket-merma'),
                      onPressed: ticket.isEmpty
                          ? null
                          : () => showMermaDialog(context),
                      child: Text(l10n.mermaButton),
                    ),
                  ),
                ],
                const SizedBox(width: AppDimensions.paddingSmall),
                Expanded(
                  child: SizedBox(
                    key: TourTargets.of('till.pay'),
                    height: AppDimensions.largeTouchTarget,
                    child: FilledButton(
                      key: const Key('ticket-pay'),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: ticket.isEmpty || noShift
                          ? null
                          : () => _pay(context, ref),
                      child: Text(
                        l10n.salePay,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.label, this.value, {this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, key: valueKey),
      ],
    ),
  );
}

class _LineTile extends ConsumerWidget {
  const _LineTile({
    required this.index,
    required this.line,
    required this.lineGross,
    required this.lineDiscount,
  });

  final int index;
  final TicketLine line;
  final int lineGross;
  final int lineDiscount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      key: Key('ticket-line-${index + 1}'),
      contentPadding: EdgeInsets.zero,
      minVerticalPadding: AppDimensions.paddingSmall,
      leading: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          line.quantity.toString(),
          style: TextStyle(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
      ),
      title: Text(
        (line.item.variantName.isEmpty
                ? line.item.productName
                : l10n.saleLineTitle(
                    line.item.productName,
                    line.item.variantName,
                  )) +
            (line.item.dayOld ? l10n.saleDayOldTag : ''),
      ),
      subtitle: Text(
        [
          l10n.saleLineQuantityPrice(
            line.quantity,
            formatCents(line.item.unitPriceCents),
          ),
          if (lineDiscount > 0) '−${formatCents(lineDiscount)}',
        ].join('   '),
      ),
      trailing: Text(
        formatCents(lineGross - lineDiscount),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => LineDialog(index: index),
      ),
    );
  }
}

/// Change a line's quantity, remove it, or give it a discount.
class LineDialog extends ConsumerWidget {
  const LineDialog({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final ticket = ref.watch(ticketProvider);
    if (index >= ticket.lines.length) {
      // The line was removed; close on the next frame.
      // Only if this dialog is still on top: when Quitar already closed it,
      // a second pop would close the sale screen and exit the app.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          Navigator.of(context).pop();
        }
      });
      return const SizedBox.shrink();
    }
    final line = ticket.lines[index];
    final staffId = ref.watch(tillSessionProvider)?.staff.id ?? '';
    final notifier = ref.read(ticketProvider.notifier);

    return AlertDialog(
      title: Text(
        l10n.saleLineTitle(line.item.productName, line.item.variantName),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                key: const Key('line-minus'),
                iconSize: 32,
                icon: const Icon(Icons.remove),
                onPressed: () => notifier.setQuantity(
                  index,
                  line.quantity - 1,
                  staffId: staffId,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.paddingLarge,
                ),
                child: Text(
                  line.quantity.toString(),
                  key: const Key('line-quantity'),
                  style: Theme.of(context).textTheme.displaySmall,
                ),
              ),
              IconButton.filledTonal(
                key: const Key('line-plus'),
                iconSize: 32,
                icon: const Icon(Icons.add),
                onPressed: () => notifier.setQuantity(
                  index,
                  line.quantity + 1,
                  staffId: staffId,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.paddingMedium),
          OutlinedButton.icon(
            key: const Key('line-discount'),
            icon: const Icon(Icons.percent),
            label: Text(l10n.saleLineDiscount),
            onPressed: () async {
              final choice = await showDiscountDialog(
                context,
                title: l10n.saleDiscountLineTitle(line.item.productName),
                baseCents: line.item.unitPriceCents * line.quantity,
                current: line.discount,
              );
              if (choice != null) {
                notifier.setLineDiscount(index, choice.discount);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('line-remove'),
          style: TextButton.styleFrom(foregroundColor: AppColors.alertRed),
          onPressed: () {
            Navigator.of(context).pop();
            notifier.remove(index, staffId: staffId);
          },
          child: Text(l10n.saleLineRemove),
        ),
        FilledButton(
          key: const Key('line-done'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.saleLineDone),
        ),
      ],
    );
  }
}

/// How many to add, typed on a big keypad (a long press on a card).
Future<int?> showQuantityKeypad(
  BuildContext context, {
  required String productName,
  required bool dayOld,
}) => showDialog<int>(
  context: context,
  builder: (_) => _QuantityKeypad(productName: productName, dayOld: dayOld),
);

class _QuantityKeypad extends StatefulWidget {
  const _QuantityKeypad({required this.productName, required this.dayOld});

  final String productName;
  final bool dayOld;

  @override
  State<_QuantityKeypad> createState() => _QuantityKeypadState();
}

class _QuantityKeypadState extends State<_QuantityKeypad> {
  String _digits = '';

  int get _value => int.tryParse(_digits) ?? 0;

  void _press(String d) {
    if (_digits.length >= 3) return;
    setState(() => _digits = _digits == '0' ? d : _digits + d);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    Widget key(String label, VoidCallback? onTap, {Key? k, Widget? child}) =>
        SizedBox(
          width: 88,
          height: 64,
          child: ElevatedButton(
            key: k,
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: const Color(0xFFF2F0EC),
              foregroundColor: const Color(0xFF1D1B19),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child:
                child ??
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
          ),
        );
    return Dialog(
      key: const Key('qty-keypad'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.dayOld
                  ? l10n.saleQtyTitleDayOld(widget.productName)
                  : l10n.saleQtyTitle(widget.productName),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              _value.toString(),
              key: const Key('qty-value'),
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final row in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
            ]) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, d) in row.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    key(d, () => _press(d), k: Key('qty-$d')),
                  ],
                ],
              ),
              const SizedBox(height: 10),
            ],
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                key(
                  '',
                  _digits.isEmpty
                      ? null
                      : () => setState(
                          () => _digits = _digits.substring(
                            0,
                            _digits.length - 1,
                          ),
                        ),
                  k: const Key('qty-back'),
                  child: Icon(
                    Icons.backspace_outlined,
                    semanticLabel: l10n.saleQtyBackspace,
                  ),
                ),
                const SizedBox(width: 10),
                key('0', () => _press('0'), k: const Key('qty-0')),
                const SizedBox(width: 10),
                SizedBox(
                  width: 88,
                  height: 64,
                  child: FilledButton(
                    key: const Key('qty-add'),
                    onPressed: _value > 0
                        ? () => Navigator.of(context).pop(_value)
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Icon(
                      Icons.check,
                      size: 30,
                      semanticLabel: l10n.commonConfirm,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonCancel),
            ),
          ],
        ),
      ),
    );
  }
}
