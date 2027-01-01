import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../../printing/data/bluetooth_printer.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/escpos.dart';

/// The code pages offered when accents print wrong (M27).
const printerCodePages = [16, 2, 19];

/// This till's printer: network or Bluetooth, accents and a test print
/// (M11.2, M27).
class PrinterDialog extends ConsumerStatefulWidget {
  const PrinterDialog({super.key});

  @override
  ConsumerState<PrinterDialog> createState() => _PrinterDialogState();
}

class _PrinterDialogState extends ConsumerState<PrinterDialog> {
  final _host = TextEditingController();
  final _port = TextEditingController(text: '$defaultPrinterPort');
  PrinterKind _kind = PrinterKind.network;
  int _codePage = EscPos.defaultCodePage;
  PaperWidth _paper = PaperWidth.mm80;
  String? _btAddress;
  String? _btName;
  List<PairedPrinter>? _paired;
  String? _btError;
  bool _searching = false;
  String? _status;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ref.read(printerServiceProvider).config().then((c) {
      if (c == null || !mounted) return;
      setState(() {
        _kind = c.kind;
        _codePage = c.codePage;
        _paper = c.paper;
        _btAddress = c.btAddress;
        _btName = c.btName;
        if (c.kind == PrinterKind.network) {
          _host.text = c.host;
          _port.text = '${c.port}';
        }
      });
      if (c.kind == PrinterKind.bluetooth) _loadPaired();
    });
  }

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  bool _sending = false;

  int get _portValue => int.tryParse(_port.text) ?? defaultPrinterPort;

  Future<void> _loadPaired() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _searching = true;
      _btError = null;
    });
    try {
      final list = await ref.read(bluetoothPrinterProvider).paired();
      if (!mounted) return;
      setState(() => _paired = list);
    } on BluetoothPrinterException catch (e) {
      if (!mounted) return;
      setState(
        () => _btError = e.code == 'off'
            ? l10n.btOff
            : e.code == 'permission'
            ? l10n.btPermission
            : l10n.btConnect,
      );
    } catch (_) {
      if (mounted) setState(() => _btError = l10n.btUnavailable);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<bool> _persist() async {
    final printer = ref.read(printerServiceProvider);
    await printer.saveCodePage(_codePage);
    await printer.savePaper(_paper);
    if (_kind == PrinterKind.bluetooth) {
      if (_btAddress == null) return false;
      await printer.saveBluetooth(_btAddress!, _btName ?? '');
    } else {
      await printer.saveConfig(_host.text, _portValue);
    }
    return true;
  }

  Future<void> _test() async {
    final l10n = AppLocalizations.of(context)!;
    if (!await _persist()) {
      setState(() {
        _failed = true;
        _status = l10n.btPickFirst;
      });
      return;
    }
    setState(() {
      _failed = false;
      _sending = true;
      _status = l10n.printerSending;
    });
    final ok = await ref.read(printerServiceProvider).print([
      PrintLine(l10n.printerTitle, bold: true, center: true, large: true),
      PrintLine(l10n.printerTestPage),
      PrintLine(l10n.printerTestAccents),
      const PrintLine.rule(),
      PrintLine(l10n.printerTestCut, center: true),
    ]);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _failed = !ok;
      _status = ok
          ? l10n.printerTestOk
          : _kind == PrinterKind.bluetooth
          ? l10n.btConnect
          : l10n.printFailed;
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!await _persist()) {
      setState(() {
        _failed = true;
        _status = l10n.btPickFirst;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  String _codePageLabel(AppLocalizations l10n, int n) => switch (n) {
    16 => l10n.printerCodePage1252,
    2 => l10n.printerCodePage850,
    _ => l10n.printerCodePage858,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.printerTitle),
      content: SizedBox(width: 420, child: _body(context, l10n)),
      actions: [
        // What the test did, always in sight above the buttons: below the
        // list it was off screen and the test seemed to do nothing.
        if (_status != null)
          Container(
            key: const Key('printer-status-box'),
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _failed
                  ? AppColors.alertRed.withValues(alpha: 0.08)
                  : AppColors.surfaceHighlight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                if (_sending)
                  const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Icon(
                      _failed
                          ? Icons.error_outline
                          : Icons.check_circle_outline,
                      size: 18,
                      color: _failed ? AppColors.alertRed : null,
                    ),
                  ),
                Expanded(
                  child: Text(
                    _status!,
                    key: const Key('printer-status'),
                    style: TextStyle(
                      color: _failed ? AppColors.alertRed : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        TextButton(
          key: const Key('printer-test'),
          onPressed: _sending ? null : _test,
          child: Text(l10n.printerTest),
        ),
        FilledButton(
          key: const Key('printer-save'),
          onPressed: _sending ? null : _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<PrinterKind>(
            key: const Key('printer-kind'),
            segments: [
              ButtonSegment(
                value: PrinterKind.network,
                icon: const Icon(Icons.lan_outlined),
                label: Text(l10n.printerNetwork),
              ),
              ButtonSegment(
                value: PrinterKind.bluetooth,
                icon: const Icon(Icons.bluetooth),
                label: Text(l10n.printerBluetooth),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (s) {
              setState(() {
                _kind = s.first;
                _status = null;
              });
              if (_kind == PrinterKind.bluetooth && _paired == null) {
                _loadPaired();
              }
            },
          ),
          const SizedBox(height: AppDimensions.paddingMedium),
          if (_kind == PrinterKind.network) ...[
            TextField(
              key: const Key('printer-host'),
              controller: _host,
              decoration: InputDecoration(labelText: l10n.printerHost),
            ),
            const SizedBox(height: AppDimensions.paddingSmall),
            TextField(
              key: const Key('printer-port'),
              controller: _port,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: l10n.printerPort),
            ),
          ] else ...[
            Text(
              l10n.btHint,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            if (_searching)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_btError != null)
              Text(
                _btError!,
                key: const Key('bt-error'),
                style: const TextStyle(color: AppColors.alertRed),
              )
            else if ((_paired ?? const []).isEmpty)
              Text(
                l10n.btNone,
                key: const Key('bt-none'),
                style: const TextStyle(color: AppColors.textMuted),
              )
            else
              for (final p in _paired!)
                ListTile(
                  key: Key('bt-${p.address}'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _btAddress == p.address
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _btAddress == p.address
                        ? AppColors.primaryAmber
                        : null,
                  ),
                  title: Text(p.name.isEmpty ? p.address : p.name),
                  subtitle: Text(p.address),
                  onTap: () => setState(() {
                    _btAddress = p.address;
                    _btName = p.name;
                  }),
                ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('bt-refresh'),
                onPressed: _searching ? null : _loadPaired,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.btRefresh),
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.paddingSmall),
          Text(
            l10n.printerPaper,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          SegmentedButton<PaperWidth>(
            key: const Key('printer-paper'),
            segments: [
              ButtonSegment(
                value: PaperWidth.mm80,
                label: Text(l10n.printerPaper80),
              ),
              ButtonSegment(
                value: PaperWidth.mm58,
                label: Text(l10n.printerPaper58),
              ),
            ],
            selected: {_paper},
            onSelectionChanged: (s) => setState(() {
              _paper = s.first;
              _status = null;
            }),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              l10n.printerPaperHint,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
          const SizedBox(height: AppDimensions.paddingSmall),
          DropdownButtonFormField<int>(
            key: const Key('printer-codepage'),
            isExpanded: true,
            initialValue: printerCodePages.contains(_codePage)
                ? _codePage
                : EscPos.defaultCodePage,
            decoration: InputDecoration(
              labelText: l10n.printerCodePage,
              helperText: l10n.printerCodePageHint,
            ),
            items: [
              for (final n in printerCodePages)
                DropdownMenuItem(
                  value: n,
                  child: Text(_codePageLabel(l10n, n)),
                ),
            ],
            onChanged: (v) => setState(() => _codePage = v!),
          ),
        ],
      ),
    );
  }
}
