import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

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

class PrinterConfig {
  const PrinterConfig(
    this.host,
    this.port, {
    this.kind = PrinterKind.network,
    this.btAddress,
    this.btName,
    this.codePage = EscPos.defaultCodePage,
  });
  final String host;
  final int port;
  final PrinterKind kind;
  final String? btAddress;
  final String? btName;
  final int codePage;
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

  Future<int> _codePage() async =>
      int.tryParse(await _db.getSessionValue(printerCodePageKey) ?? '') ??
      EscPos.defaultCodePage;

  Future<PrinterConfig?> config() async {
    final codePage = await _codePage();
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
      );
    }
    final host = await _db.getSessionValue(printerHostKey);
    if (host == null || host.isEmpty) return null;
    final port = int.tryParse(await _db.getSessionValue(printerPortKey) ?? '');
    return PrinterConfig(host, port ?? defaultPrinterPort, codePage: codePage);
  }

  /// A paired Bluetooth printer becomes this till's printer (M27).
  Future<void> saveBluetooth(String address, String name) async {
    await _db.setSessionValue(printerKindKey, 'bluetooth');
    await _db.setSessionValue(printerBtAddressKey, address);
    await _db.setSessionValue(printerBtNameKey, name);
  }

  Future<void> saveCodePage(int codePage) =>
      _db.setSessionValue(printerCodePageKey, '$codePage');

  Future<void> saveConfig(String host, int port) async {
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
        ),
      );

  /// Opens the drawer with nothing printed.
  Future<bool> kickDrawer() =>
      _sendBytes(Uint8List.fromList([...EscPos.init, ...EscPos.drawerKick]));

  Future<bool> _sendBytes(Uint8List bytes) async {
    final c = await config();
    if (c == null) return false;
    try {
      if (c.kind == PrinterKind.bluetooth) {
        await _bluetooth.send(c.btAddress!, bytes);
      } else {
        await _send(c.host, c.port, bytes);
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}

final printerServiceProvider = Provider<PrinterService>(
  (ref) => PrinterService(
    ref.watch(tillDatabaseProvider),
    sendOverTcp,
    ref.watch(bluetoothPrinterProvider),
  ),
);
