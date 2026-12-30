import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../cash/data/shift_repository.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/documents.dart';
import '../../sale/data/sale_repository.dart';
import '../../sale/presentation/receipt_dialog.dart';
import '../../sale/domain/ticket.dart';
import '../../stock/data/stock_repository.dart';
import '../../sync/data/sync_worker.dart';
import '../data/orders_repository.dart';

/// Order tickets changed: the list, today's and the baker's totals reload.
void refreshTickets(WidgetRef ref) => ref
  ..invalidate(todayTicketsProvider)
  ..invalidate(upcomingTicketsProvider)
  ..invalidate(orderTotalsProvider);

/// Sends what was just saved without waiting for the next 15-second cycle,
/// when the server answers; offline it simply waits in the outbox (M33).
void syncSoon(WidgetRef ref) {
  if (!ref.read(syncAutoStartProvider)) return;
  unawaited(ref.read(syncWorkerProvider).syncNow().catchError((_) => false));
}

/// Money moves only in an open shift; says so when there is none.
Future<bool> hasOpenShift(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final shift = await ref.read(shiftRepositoryProvider).current();
  if (shift?.status == 'OPEN') return true;
  messenger.showSnackBar(SnackBar(content: Text(l10n.ordersNoShift)));
  return false;
}

/// Cash toward a customer's orders: recorded offline in the open shift, the
/// drawer opens and the customer takes a slip (M6 brief 4.3).
Future<bool> recordPrepayment(
  BuildContext context,
  WidgetRef ref, {
  required String customerId,
  required String customerName,
  required int balanceCents,
  required int amountCents,
  List<String> orderLines = const [],
}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final session = ref.read(tillSessionProvider);
  if (session == null || !await hasOpenShift(context, ref)) return false;
  final now = ref.read(saleClockProvider)();
  await ref
      .read(ordersRepositoryProvider)
      .prepay(
        customerId: customerId,
        customerName: customerName,
        amountCents: amountCents,
        staffId: session.staff.id,
        now: now,
      );
  refreshTickets(ref);
  final printer = ref.read(printerServiceProvider);
  await printer.print(
    claimDocument(
      l10n,
      branch: ref.read(enrolledBranchNameProvider).value,
      customerName: customerName,
      amountCents: amountCents,
      balanceCents: balanceCents + amountCents,
      at: now,
      cashierName: session.staff.displayName,
      orderLines: orderLines,
    ),
    openDrawer: true,
  );
  messenger.showSnackBar(
    SnackBar(content: Text(l10n.ordersPrepaid(formatCents(amountCents)))),
  );
  return true;
}

/// Entregar: a sale paid from the balance, then the receipt (M6 brief 4.4).
Future<bool> handOverTicket(
  BuildContext context,
  WidgetRef ref,
  TillTicket t,
) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final session = ref.read(tillSessionProvider);
  if (session == null || !await hasOpenShift(context, ref)) return false;
  final SaleReceipt receipt;
  try {
    final balance =
        (await ref
                .read(ordersRepositoryProvider)
                .upcoming(ref.read(saleClockProvider)()))
            .where((x) => x.row.id == t.row.id)
            .firstOrNull
            ?.balanceCents;
    receipt =
        (await ref
                .read(ordersRepositoryProvider)
                .pickUp(
                  ticket: t,
                  cashier: session.staff,
                  now: ref.read(saleClockProvider)(),
                ))
            .withBalance((balance ?? t.balanceCents) - t.row.totalCents);
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.ordersPickupFailed)));
    return false;
  }
  refreshTickets(ref);
  ref.invalidate(stockViewProvider);
  if (!context.mounted) return true;
  final printer = ref.read(printerServiceProvider);
  final hasPrinter = await printer.config() != null;
  final doc = receiptDocument(
    l10n,
    receipt,
    ref.read(enrolledBranchNameProvider).value,
    business: ref.read(businessInfoProvider),
  );
  if (!context.mounted) return true;
  await showDialog<void>(
    context: context,
    builder: (_) => ReceiptDialog(
      receipt: receipt,
      firstPrint: hasPrinter ? printer.print(doc) : null,
      onPrint: hasPrinter ? () => printer.print(doc) : null,
    ),
  );
  return true;
}

/// How much cash, typed or with − and +. Starts at [initialCents].
class AmountDialog extends StatefulWidget {
  const AmountDialog({
    super.key,
    required this.title,
    this.initialCents,
    this.confirmLabel,
  });

  final String title;
  final int? initialCents;
  final String? confirmLabel;

  @override
  State<AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<AmountDialog> {
  late final _amount = TextEditingController(
    text: widget.initialCents == null
        ? ''
        : (widget.initialCents! / 100).toStringAsFixed(2),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _bump(int cents) {
    final now = parseCents(_amount.text) ?? 0;
    final next = (now + cents).clamp(0, 99999900);
    setState(() => _amount.text = (next / 100).toStringAsFixed(2));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cents = parseCents(_amount.text);
    return AlertDialog(
      title: Text(widget.title),
      content: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(
            key: const Key('amount-minus'),
            iconSize: 28,
            icon: const Icon(Icons.remove),
            onPressed: () => _bump(-1000),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 180,
            child: TextField(
              key: const Key('prepay-amount'),
              controller: _amount,
              autofocus: widget.initialCents == null,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.ordersAmount,
                prefixText: r'$ ',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filledTonal(
            key: const Key('amount-plus'),
            iconSize: 28,
            icon: const Icon(Icons.add),
            onPressed: () => _bump(1000),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('prepay-save'),
          onPressed: cents == null || cents < 1
              ? null
              : () => Navigator.of(context).pop(cents),
          child: Text(widget.confirmLabel ?? l10n.commonSave),
        ),
      ],
    );
  }
}
