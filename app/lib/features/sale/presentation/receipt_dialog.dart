import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../printing/domain/documents.dart';
import '../data/sale_repository.dart';
import '../../printing/data/printer_service.dart';
import '../domain/sale_totals.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// `01/11/2026 14:05`, in the till's local time.
String formatReceiptDate(DateTime at) {
  final t = at.toLocal();
  return '${_two(t.day)}/${_two(t.month)}/${t.year} ${_two(t.hour)}:${_two(t.minute)}';
}

/// Seconds before a printed sale goes back to a new ticket on its own.
const receiptAutoCloseSeconds = 5;

enum _PrintState { none, printing, printed, failed }

/// "Venta registrada" (M19 design): the change in large type, the ticket
/// coming out of the printer, and the ticket itself as it prints. After a
/// good print it returns to a new sale in [receiptAutoCloseSeconds].
class ReceiptDialog extends ConsumerStatefulWidget {
  const ReceiptDialog({
    super.key,
    required this.receipt,
    this.firstPrint,
    this.onPrint,
  });

  final SaleReceipt receipt;

  /// The print started with the sale; false when it failed (E11).
  final Future<bool>? firstPrint;
  final Future<bool> Function()? onPrint;

  @override
  ConsumerState<ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends ConsumerState<ReceiptDialog>
    with SingleTickerProviderStateMixin {
  late _PrintState _print = widget.firstPrint == null
      ? _PrintState.none
      : _PrintState.printing;
  late final AnimationController _feed = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  Timer? _timer;
  int? _countdown;

  @override
  void initState() {
    super.initState();
    if (widget.firstPrint != null) {
      _feed.forward();
      widget.firstPrint!.then(_printed);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _feed.dispose();
    super.dispose();
  }

  void _printed(bool ok) {
    if (!mounted) return;
    setState(() => _print = ok ? _PrintState.printed : _PrintState.failed);
    if (ok) {
      _feed.value = 1;
      _startCountdown();
    } else {
      _feed.stop();
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    _countdown = receiptAutoCloseSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      final left = (_countdown ?? 0) - 1;
      if (left <= 0) {
        t.cancel();
        Navigator.of(context).pop();
      } else {
        setState(() => _countdown = left);
      }
    });
  }

  void _stopCountdown() {
    _timer?.cancel();
    setState(() => _countdown = null);
  }

  Future<void> _reprint() async {
    // After a failed print (M31): reconnect first, then print the same
    // ticket again.
    final reconnect = _print == _PrintState.failed;
    _stopCountdown();
    setState(() => _print = _PrintState.printing);
    _feed.forward(from: 0);
    if (reconnect && !await ref.read(printerServiceProvider).reconnect()) {
      _printed(false);
      return;
    }
    final ok = await widget.onPrint!();
    _printed(ok);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final receipt = widget.receipt;
    final status = _StatusPanel(
      receipt: receipt,
      print: _print,
      feed: _feed,
      countdown: _countdown,
      onReprint: widget.onPrint == null || _print == _PrintState.printing
          ? null
          : _reprint,
      onNewSale: () => Navigator.of(context).pop(),
      onHold: _countdown == null ? null : _stopCountdown,
    );
    return Dialog(
      key: const Key('receipt-dialog'),
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: const Color(0xFFF7F6F4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Semantics(
        label: l10n.receiptTitle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920, maxHeight: 820),
          child: LayoutBuilder(
            builder: (context, c) {
              final paper = SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(child: ReceiptPaper(receipt: receipt)),
              );
              if (c.maxWidth < 720) {
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      status,
                      ReceiptPaper(receipt: receipt),
                      const SizedBox(height: 24),
                    ],
                  ),
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: SingleChildScrollView(child: status)),
                  Container(
                    width: 400,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE9E6E1),
                      borderRadius: BorderRadius.horizontal(
                        right: Radius.circular(24),
                      ),
                    ),
                    child: paper,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({
    required this.receipt,
    required this.print,
    required this.feed,
    required this.countdown,
    required this.onReprint,
    required this.onNewSale,
    required this.onHold,
  });

  final SaleReceipt receipt;
  final _PrintState print;
  final Animation<double> feed;
  final int? countdown;
  final VoidCallback? onReprint;
  final VoidCallback onNewSale;
  final VoidCallback? onHold;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final (statusText, statusColor, statusIcon) = switch (print) {
      _PrintState.printing => (
        l10n.receiptPrinting,
        const Color(0xFF6B655E),
        Icons.print_outlined,
      ),
      _PrintState.printed => (
        l10n.receiptPrinted,
        AppColors.successGreen,
        Icons.check_circle_outline,
      ),
      _PrintState.failed => (
        l10n.printFailed,
        AppColors.alertRed,
        Icons.error_outline,
      ),
      _PrintState.none => (
        l10n.receiptNoPrinter,
        const Color(0xFF6B655E),
        Icons.print_disabled_outlined,
      ),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.successGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l10n.receiptTitle,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            l10n.receiptTotalLabel(formatCents(receipt.totals.totalCents)),
            style: const TextStyle(fontSize: 18, color: Color(0xFF4A4540)),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            decoration: BoxDecoration(
              color: const Color(0xFF1D1B19),
              borderRadius: BorderRadius.circular(20),
            ),
            child: receipt.prepaid
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.receiptPaidFromBalance,
                        key: const Key('receipt-prepaid'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (receipt.balanceAfterCents != null)
                        Text(
                          formatCents(receipt.balanceAfterCents!),
                          key: const Key('receipt-balance'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.receiptChangeToGive,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        formatCents(receipt.changeCents),
                        key: const Key('receipt-change'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 56,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l10n.receiptCashReceived(
                          formatCents(receipt.tenderedCents),
                        ),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6E2DC)),
            ),
            child: Row(
              children: [
                _PrinterArt(feed: feed, active: print == _PrintState.printing),
                const SizedBox(width: 14),
                Expanded(
                  child: Row(
                    children: [
                      Icon(statusIcon, color: statusColor, size: 20),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          statusText,
                          key: print == _PrintState.failed
                              ? const Key('receipt-print-failed')
                              : const Key('receipt-print-status'),
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (onReprint != null)
                  OutlinedButton.icon(
                    key: const Key('receipt-reprint'),
                    icon: const Icon(Icons.refresh),
                    onPressed: onReprint,
                    label: Text(
                      print == _PrintState.failed
                          ? l10n.prReconnectPrint
                          : l10n.printReprint,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 60,
            child: FilledButton(
              key: const Key('receipt-new-sale'),
              style: FilledButton.styleFrom(
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: scheme.primary,
              ),
              onPressed: onNewSale,
              child: Text(
                countdown == null
                    ? l10n.receiptNewSale
                    : l10n.receiptNewSaleIn(countdown!),
              ),
            ),
          ),
          if (onHold != null)
            TextButton(
              key: const Key('receipt-hold'),
              onPressed: onHold,
              child: Text(l10n.receiptStay),
            ),
        ],
      ),
    );
  }
}

/// A small printer with the ticket sliding out while it prints.
class _PrinterArt extends StatelessWidget {
  const _PrinterArt({required this.feed, required this.active});

  final Animation<double> feed;
  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 64,
    height: 56,
    child: AnimatedBuilder(
      animation: feed,
      builder: (context, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          // The paper, coming out of the slot.
          Positioned(
            left: 16,
            right: 16,
            top: 22,
            height: 6 + 26 * feed.value,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFD6D1CA)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < (feed.value * 4).floor(); i++)
                    Container(
                      margin: const EdgeInsets.only(top: 4, left: 4, right: 6),
                      height: 2,
                      color: const Color(0xFFCFC9C1),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 4,
            right: 4,
            top: 0,
            height: 26,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF3B3835),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.bottomRight,
              padding: const EdgeInsets.all(5),
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? const Color(0xFF7BD88F)
                      : const Color(0xFF8A847C),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The ticket on screen, line for line what [receiptDocument] prints.
class ReceiptPaper extends ConsumerWidget {
  const ReceiptPaper({super.key, required this.receipt});

  final SaleReceipt receipt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final business = ref.watch(businessInfoProvider);
    final branch = ref.watch(enrolledBranchNameProvider).value;
    final t = receipt.totals;
    final ticket = receipt.ticket;
    final pieces = ticket.lines.fold(0, (a, l) => a + l.quantity);
    const ink = Color(0xFF26231F);
    const soft = Color(0xFF6B655E);
    const base = TextStyle(fontSize: 13, color: ink, height: 1.35);

    Widget center(String s, {TextStyle style = base, Key? key}) =>
        Text(s, key: key, textAlign: TextAlign.center, style: style);
    Widget row(String left, String right, {Key? key, TextStyle? style}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(left, style: style ?? base)),
              Text(right, key: key, style: style ?? base),
            ],
          ),
        );
    Widget rule() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, c) => Row(
          children: [
            for (var i = 0; i < c.maxWidth ~/ 6; i++)
              Container(
                width: 3,
                height: 1,
                margin: const EdgeInsets.only(right: 3),
                color: const Color(0xFFB5AEA5),
              ),
          ],
        ),
      ),
    );

    return Container(
      key: const Key('receipt'),
      width: 320,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: ink, width: 2),
              ),
              child: const Icon(Icons.bakery_dining_outlined, color: ink),
            ),
          ),
          const SizedBox(height: 8),
          center(
            business.tradeName,
            style: base.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          if (business.showLegalName)
            center(business.legalName, style: base.copyWith(color: soft)),
          if (business.showRfc)
            center(
              l10n.receiptRfc(business.rfc),
              style: base.copyWith(color: soft),
            ),
          const SizedBox(height: 6),
          if (branch != null)
            center(branch, style: base.copyWith(fontWeight: FontWeight.w700)),
          center(business.branchAddress, style: base.copyWith(color: soft)),
          if (business.showPhone)
            center(
              l10n.receiptPhone(business.branchPhone),
              style: base.copyWith(color: soft),
            ),
          rule(),
          center(
            l10n.receiptFolio(receipt.folio),
            key: const Key('receipt-folio'),
            style: base.copyWith(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          center(formatReceiptDate(receipt.occurredAt)),
          center(l10n.receiptCashier(receipt.cashierName)),
          rule(),
          for (final (i, l) in ticket.lines.indexed) ...[
            row(
              l10n.receiptLineQty(l.quantity, receiptLineName(l10n, l.item)),
              formatCents(t.lines[i].grossCents),
              style: base.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              l.item.dayOld && l.item.fullPriceCents != l.item.unitPriceCents
                  ? l10n.receiptUnitDayOld(
                      formatCents(l.item.unitPriceCents),
                      formatCents(l.item.fullPriceCents),
                    )
                  : l10n.receiptUnitPrice(formatCents(l.item.unitPriceCents)),
              style: base.copyWith(color: soft, fontSize: 12),
            ),
            if (l.discount != null)
              row(
                l.discount!.kind == DiscountKind.percent
                    ? l10n.receiptLineDiscountPercent(
                        formatPercentBp(l.discount!.value),
                      )
                    : l10n.saleDiscountButton,
                '−${formatCents(t.lines[i].lineDiscountCents)}',
                key: Key('receipt-line-discount-${i + 1}'),
              ),
            const SizedBox(height: 4),
          ],
          rule(),
          Text(l10n.receiptItems(pieces), style: base.copyWith(color: soft)),
          if (ticket.orderDiscount != null)
            row(
              l10n.saleDiscountTicketLabel,
              '−${formatCents(t.orderDiscountCents)}',
              key: const Key('receipt-ticket-discount'),
            ),
          row(
            l10n.saleTotal,
            formatCents(t.totalCents),
            key: const Key('receipt-total'),
            style: base.copyWith(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          Text(
            l10n.receiptTaxIncluded,
            style: base.copyWith(fontWeight: FontWeight.w600, fontSize: 12),
          ),
          for (final x in t.taxes)
            Text(
              l10n.receiptTaxLine(
                x.kind,
                formatPercentBp(x.rateBp),
                formatCents(x.baseCents),
                formatCents(x.taxCents),
              ),
              style: base.copyWith(color: soft, fontSize: 12),
            ),
          rule(),
          if (receipt.prepaid) ...[
            Text(
              l10n.receiptPaidFromBalance,
              style: base.copyWith(fontWeight: FontWeight.w700),
            ),
            if (receipt.balanceAfterCents != null)
              row(l10n.receiptBalance, formatCents(receipt.balanceAfterCents!)),
          ] else ...[
            row(l10n.receiptCash, formatCents(receipt.tenderedCents)),
            row(
              l10n.receiptChange,
              formatCents(receipt.changeCents),
              style: base.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          rule(),
          SizedBox(
            height: 46,
            child: CustomPaint(painter: _BarsPainter(receipt.folio)),
          ),
          const SizedBox(height: 2),
          center(receipt.folio, style: base.copyWith(fontSize: 11)),
          const SizedBox(height: 10),
          center(
            l10n.receiptThanks,
            style: base.copyWith(fontWeight: FontWeight.w700),
          ),
          center(business.footer, style: base.copyWith(color: soft)),
        ],
      ),
    );
  }
}

/// A barcode look for the folio on screen; the printer draws the real
/// CODE128.
class _BarsPainter extends CustomPainter {
  _BarsPainter(this.data);

  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF26231F);
    final widths = <int>[2, 1, 1, 2];
    for (final c in data.codeUnits) {
      widths.addAll([1 + c % 3, 1 + (c >> 2) % 2, 1 + (c >> 1) % 3, 1]);
    }
    widths.addAll([2, 3, 1, 1, 2]);
    final total = widths.fold(0, (a, b) => a + b);
    final unit = (size.width * 0.86) / total;
    var x = size.width * 0.07;
    for (final (i, w) in widths.indexed) {
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w * unit, size.height), paint);
      }
      x += w * unit;
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.data != data;
}
