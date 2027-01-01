import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_database.dart';
import '../domain/escpos.dart';
import 'bluetooth_printer.dart';

const printerHostKey = 'printer.host';
const printerPortKey = 'printer.port';

/// `network` (default) or `bluetooth` (M27).
const printerKindKey = 'printer.kind';
const printerBtAddressKey = 'printer.bt.address';
const printerBtNameKey = 'printer.bt.name';
const printerCodePageKey = 'printer.codepage';

/// `80` (default) or `58`: the roll in this till's printer (1 Jan 2027).
const printerPaperKey = 'printer.paper';
const defaultPrinterPort = 9100;

/// Sends bytes to a printer; tests replace it.
typedef PrinterTransport = Future<void> Function(
  String host,
  int port,
  Uint8List bytes,
);

/// A plain TCP socket, as ESC/POS network printers take (M4 brief 2).
Future<void> sendOverTcp(String host, int port, Uint8List bytes) async {
  final socket = await Socket.connect(
    host,
    port,
    timeout: const Duration(seconds: 3),
  );
  try {
    socket.add(bytes);
    await socket.flush().timeout(const Duration(seconds: 5));
  } finally {
    socket.destroy();
  }
}

enum PrinterKind { network, bluetooth }

/// How this till's printer last did (M31), for the icon in the top bar.
enum PrinterState { none, unknown, ok, failed }

/// Why a print failed, for what to check: `permission` and `off` (Bluetooth
/// on the tablet), `connect` (the Bluetooth printer did not answer) or
/// `network` (no printer at that address).
class PrinterHealth {
  const PrinterHealth(this.state, {this.at, this.reason});
  final PrinterState state;
  final DateTime? at;
  final String? reason;
}

class PrinterConfig {
  const PrinterConfig(
    this.host,
    this.port, {
    this.kind = PrinterKind.network,
    this.btAddress,
    this.btName,
    this.codePage = EscPos.defaultCodePage,
    this.paper = PaperWidth.mm80,
  });
  final String host;
  final int port;
  final PrinterKind kind;
  final String? btAddress;
  final String? btName;
  final int codePage;
  final PaperWidth paper;
}

/// Prints on this till's printer. A failed print never undoes anything: the
/// caller keeps the document on screen with a retry button (E11).
class PrinterService {
  PrinterService(
    this._db, [
    this._send = sendOverTcp,
    this._bluetooth = const BluetoothPrinter(),
  ]);

  final AppDatabase _db;
  final PrinterTransport _send;
  final BluetoothPrinter _bluetooth;

  /// The last print's outcome on this till; nothing printed yet: unknown.
  final health = ValueNotifier(const PrinterHealth(PrinterState.unknown));

  /// Reads whether a printer is set, before anything is printed.
  Future<void> loadHealth() async {
    if (await config() == null) {
      health.value = const PrinterHealth(PrinterState.none);
    } else if (health.value.state == PrinterState.none) {
      health.value = const PrinterHealth(PrinterState.unknown);
    }
  }

  /// Drops the printer's connection so the next print opens it afresh
  /// (M31). False, with the reason in [health], when it cannot work.
  Future<bool> reconnect() async {
    final c = await config();
    if (c == null) {
      health.value = const PrinterHealth(PrinterState.none);
      return false;
    }
    if (c.kind != PrinterKind.bluetooth) return true;
    try {
      await _bluetooth.reset();
      return true;
    } on BluetoothPrinterException catch (e) {
      _failed(e.code);
    } catch (_) {
      _failed('connect');
    }
    return false;
  }

  /// "Reconectar y probar" (M31): drops the connection, opens it again and
  /// prints [doc]. The sale and the shift are not touched.
  Future<bool> reconnectAndPrint(List<PrintLine> doc) async =>
      await reconnect() && await print(doc);

  void _failed(String reason) => health.value = PrinterHealth(
    PrinterState.failed,
    at: DateTime.now(),
    reason: reason,
  );

  Future<int> _codePage() async =>
      int.tryParse(await _db.getSessionValue(printerCodePageKey) ?? '') ??
      EscPos.defaultCodePage;

  /// The roll this till prints on; 80 mm until someone picks 58.
  Future<PaperWidth> paper() async =>
      PaperWidth.parse(await _db.getSessionValue(printerPaperKey));

  Future<void> savePaper(PaperWidth paper) =>
      _db.setSessionValue(printerPaperKey, paper.wire);

  Future<PrinterConfig?> config() async {
    final codePage = await _codePage();
    final paper = await this.paper();
    if (await _db.getSessionValue(printerKindKey) == 'bluetooth') {
      final address = await _db.getSessionValue(printerBtAddressKey);
      if (address == null || address.isEmpty) return null;
      return PrinterConfig(
        '',
        0,
        kind: PrinterKind.bluetooth,
        btAddress: address,
        btName: await _db.getSessionValue(printerBtNameKey),
        codePage: codePage,
        paper: paper,
      );
    }
    final host = await _db.getSessionValue(printerHostKey);
    if (host == null || host.isEmpty) return null;
    final port = int.tryParse(await _db.getSessionValue(printerPortKey) ?? '');
    return PrinterConfig(
      host,
      port ?? defaultPrinterPort,
      codePage: codePage,
      paper: paper,
    );
  }

  /// A paired Bluetooth printer becomes this till's printer (M27).
  Future<void> saveBluetooth(String address, String name) async {
    health.value = const PrinterHealth(PrinterState.unknown);
    await _db.setSessionValue(printerKindKey, 'bluetooth');
    await _db.setSessionValue(printerBtAddressKey, address);
    await _db.setSessionValue(printerBtNameKey, name);
  }

  Future<void> saveCodePage(int codePage) =>
      _db.setSessionValue(printerCodePageKey, '$codePage');

  Future<void> saveConfig(String host, int port) async {
    health.value = const PrinterHealth(PrinterState.unknown);
    await _db.setSessionValue(printerKindKey, 'network');
    await _db.setSessionValue(printerHostKey, host.trim());
    await _db.setSessionValue(printerPortKey, '$port');
  }

  /// False when no printer is set or it could not be reached.
  Future<bool> print(List<PrintLine> doc, {bool openDrawer = false}) async =>
      _sendBytes(
        EscPos.document(
          doc,
          openDrawer: openDrawer,
          codePageNumber: await _codePage(),
          paper: await paper(),
        ),
      );

  /// Opens the drawer with nothing printed.
  Future<bool> kickDrawer() =>
      _sendBytes(Uint8List.fromList([...EscPos.init, ...EscPos.drawerKick]));

  Future<bool> _sendBytes(Uint8List bytes) async {
    final c = await config();
    if (c == null) {
      health.value = const PrinterHealth(PrinterState.none);
      return false;
    }
    try {
      if (c.kind == PrinterKind.bluetooth) {
        await _bluetooth.send(c.btAddress!, bytes);
      } else {
        await _send(c.host, c.port, bytes);
      }
      health.value = PrinterHealth(PrinterState.ok, at: DateTime.now());
      return true;
    } on BluetoothPrinterException catch (e) {
      _failed(e.code);
      return false;
    } catch (_) {
      _failed(c.kind == PrinterKind.bluetooth ? 'connect' : 'network');
      return false;
    }
  }
}

final printerServiceProvider = Provider<PrinterService>((ref) {
  final service = PrinterService(
    ref.watch(tillDatabaseProvider),
    sendOverTcp,
    ref.watch(bluetoothPrinterProvider),
  );
  ref.onDispose(service.health.dispose);
  return service;
});
