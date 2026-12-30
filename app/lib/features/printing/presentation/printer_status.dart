import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../cash/presentation/printer_dialog.dart';
import '../data/printer_service.dart';
import '../domain/escpos.dart';

String _hhmm(DateTime t) {
  final l = t.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:'
      '${l.minute.toString().padLeft(2, '0')}';
}

/// A short line to see the printer answer: no sale, no drawer.
List<PrintLine> printerProbe(AppLocalizations l10n) => [
  PrintLine(l10n.prTestLine(_hhmm(DateTime.now())), center: true),
  PrintLine(l10n.printerTestCut, center: true),
];

/// What to check, by why the last print failed.
List<String> printerTips(AppLocalizations l10n, String? reason) =>
    switch (reason) {
      'off' => [l10n.prTipBtOff],
      'permission' => [l10n.prTipBtPermission],
      'network' => [l10n.prTipOn, l10n.prTipNetwork, l10n.prTipPaper],
      _ => [l10n.prTipOn, l10n.prTipPaper, l10n.prTipBtNear],
    };

/// The printer in the till's top bar (M31): green when the last print came
/// out, red when it failed, grey with no printer. A tap reconnects and
/// prints a test line, with the shift open and the ticket left as it is.
class PrinterStatusButton extends ConsumerStatefulWidget {
  const PrinterStatusButton({super.key});

  @override
  ConsumerState<PrinterStatusButton> createState() =>
      _PrinterStatusButtonState();
}

class _PrinterStatusButtonState extends ConsumerState<PrinterStatusButton> {
  @override
  void initState() {
    super.initState();
    ref.read(printerServiceProvider).loadHealth();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final printer = ref.watch(printerServiceProvider);
    return ValueListenableBuilder<PrinterHealth>(
      valueListenable: printer.health,
      builder: (context, h, _) {
        final (dot, label) = switch (h.state) {
          PrinterState.ok => (AppColors.successGreen, l10n.prStateOk),
          PrinterState.failed => (AppColors.alertRed, l10n.prStateFailed),
          PrinterState.none => (AppColors.textDisabled, l10n.prStateNone),
          PrinterState.unknown => (null, l10n.printerTitle),
        };
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Tooltip(
            message: label,
            child: OutlinedButton(
              key: const Key('printer-status-button'),
              style: OutlinedButton.styleFrom(
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 40),
                foregroundColor: h.state == PrinterState.failed
                    ? AppColors.alertRed
                    : AppColors.textPrimary,
              ),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const PrinterStatusDialog(),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.print_outlined, size: 22),
                      if (dot != null)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            key: Key('printer-dot-${h.state.name}'),
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: dot,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // The word only where the bar has room (a landscape tablet).
                  if (MediaQuery.sizeOf(context).width >= 1000) ...[
                    const SizedBox(width: 6),
                    Text(label),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class PrinterStatusDialog extends ConsumerStatefulWidget {
  const PrinterStatusDialog({super.key});

  @override
  ConsumerState<PrinterStatusDialog> createState() =>
      _PrinterStatusDialogState();
}

class _PrinterStatusDialogState extends ConsumerState<PrinterStatusDialog> {
  bool _busy = false;
  String? _name;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    final c = await ref.read(printerServiceProvider).config();
    if (!mounted || c == null) return;
    setState(
      () => _name = c.kind == PrinterKind.bluetooth
          ? 'Bluetooth · ${c.btName ?? c.btAddress}'
          : '${c.host}:${c.port}',
    );
  }

  Future<void> _configure() async {
    await showDialog<void>(
      context: context,
      builder: (_) => const PrinterDialog(),
    );
    await ref.read(printerServiceProvider).loadHealth();
    await _loadName();
  }

  Future<void> _reconnect() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    await ref
        .read(printerServiceProvider)
        .reconnectAndPrint(printerProbe(l10n));
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final printer = ref.watch(printerServiceProvider);
    return ValueListenableBuilder<PrinterHealth>(
      valueListenable: printer.health,
      builder: (context, h, _) {
        final none = h.state == PrinterState.none;
        return AlertDialog(
          title: Text(l10n.printerTitle),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_name != null && !none)
                  Text(
                    _name!,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                const SizedBox(height: 12),
                _StatusBox(health: h),
                if (h.state == PrinterState.failed) ...[
                  const SizedBox(height: 8),
                  for (final tip in printerTips(l10n, h.reason))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 6, right: 8),
                            child: Icon(
                              Icons.circle,
                              size: 8,
                              color: AppColors.alertRed,
                            ),
                          ),
                          Expanded(child: Text(tip)),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const Key('printer-status-close'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
            if (none)
              FilledButton(
                key: const Key('printer-status-configure'),
                onPressed: _configure,
                child: Text(l10n.prConfigure),
              )
            else ...[
              TextButton(
                key: const Key('printer-status-change'),
                onPressed: _busy ? null : _configure,
                child: Text(l10n.prChange),
              ),
              FilledButton.icon(
                key: const Key('printer-reconnect-button'),
                onPressed: _busy ? null : _reconnect,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: Text(_busy ? l10n.prReconnecting : l10n.prReconnect),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _StatusBox extends StatelessWidget {
  const _StatusBox({required this.health});
  final PrinterHealth health;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (bg, fg, icon, text) = switch (health.state) {
      PrinterState.ok => (
        AppColors.successGreenBg,
        AppColors.successGreen,
        Icons.check_circle_outline,
        l10n.prLastOk(_hhmm(health.at ?? DateTime.now())),
      ),
      PrinterState.failed => (
        AppColors.alertRedBg,
        AppColors.alertRed,
        Icons.error_outline,
        l10n.prFailedTitle,
      ),
      PrinterState.none => (
        AppColors.surfaceHighlight,
        AppColors.textMuted,
        Icons.print_disabled_outlined,
        l10n.prNoneBody,
      ),
      PrinterState.unknown => (
        AppColors.surfaceHighlight,
        AppColors.textMuted,
        Icons.print_outlined,
        l10n.prNotTried,
      ),
    };
    return Container(
      key: Key('printer-status-${health.state.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: fg)),
          ),
        ],
      ),
    );
  }
}
