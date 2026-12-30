import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

/// A printer paired with this tablet in Android's Bluetooth settings.
class PairedPrinter {
  const PairedPrinter(this.name, this.address);
  final String name;
  final String address;
}

class BluetoothPrinterException implements Exception {
  const BluetoothPrinterException(this.code);

  /// `permission`, `off` or `connect`.
  final String code;
}

/// Classic Bluetooth (SPP) ESC/POS printers (M27). The ticket bytes are
/// the same as for a network printer; only the way they travel changes.
class BluetoothPrinter {
  const BluetoothPrinter();

  /// Asks Android for the Bluetooth permission when needed.
  Future<List<PairedPrinter>> paired() async {
    if (!await PrintBluetoothThermal.isPermissionBluetoothGranted) {
      throw const BluetoothPrinterException('permission');
    }
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const BluetoothPrinterException('off');
    }
    return [
      for (final d in await PrintBluetoothThermal.pairedBluetooths)
        PairedPrinter(d.name, d.macAdress),
    ];
  }

  /// The printer the open connection goes to: the plugin keeps one link
  /// and reports only whether it is up, not to whom.
  static String? _connectedTo;

  /// A printer that is off or out of reach can keep Android trying for a
  /// long time; past this the test says so instead of waiting in silence.
  static const connectLimit = Duration(seconds: 12);

  Future<void> _connect(String address) async {
    final ok = await PrintBluetoothThermal.connect(macPrinterAddress: address)
        .timeout(connectLimit, onTimeout: () => false);
    if (!ok) {
      _connectedTo = null;
      throw const BluetoothPrinterException('connect');
    }
    _connectedTo = address;
  }

  /// Drops the link so the next print connects afresh ("Reconectar", M31).
  /// Also says why a print cannot work: permission missing or Bluetooth off.
  Future<void> reset() async {
    if (!await PrintBluetoothThermal.isPermissionBluetoothGranted) {
      throw const BluetoothPrinterException('permission');
    }
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const BluetoothPrinterException('off');
    }
    try {
      await PrintBluetoothThermal.disconnect;
    } catch (_) {}
    _connectedTo = null;
  }

  /// The plugin reads a plain list of ints on Android: a Uint8List reaches
  /// it as a byte array, which it turns down without a word, so the printer
  /// connected but nothing was ever written.
  static List<int> _ints(Uint8List bytes) => List<int>.of(bytes);

  Future<void> send(String address, Uint8List bytes) async {
    final up = await PrintBluetoothThermal.connectionStatus;
    if (up && _connectedTo != address) {
      // Still linked to another printer (one picked before): let it go.
      await PrintBluetoothThermal.disconnect;
      _connectedTo = null;
    }
    if (!up || _connectedTo != address) await _connect(address);
    if (!await PrintBluetoothThermal.writeBytes(_ints(bytes))) {
      // The printer may have been turned off and on: connect once more.
      await PrintBluetoothThermal.disconnect;
      _connectedTo = null;
      await _connect(address);
      if (!await PrintBluetoothThermal.writeBytes(_ints(bytes))) {
        throw const BluetoothPrinterException('connect');
      }
    }
  }
}

final bluetoothPrinterProvider = Provider<BluetoothPrinter>(
  (_) => const BluetoothPrinter(),
);
