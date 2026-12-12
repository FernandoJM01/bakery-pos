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

  Future<void> send(String address, Uint8List bytes) async {
    if (!await PrintBluetoothThermal.connectionStatus) {
      final ok = await PrintBluetoothThermal.connect(
        macPrinterAddress: address,
      );
      if (!ok) throw const BluetoothPrinterException('connect');
    }
    if (!await PrintBluetoothThermal.writeBytes(bytes)) {
      // The printer may have been turned off and on: connect once more.
      await PrintBluetoothThermal.disconnect;
      final ok = await PrintBluetoothThermal.connect(
        macPrinterAddress: address,
      );
      if (!ok || !await PrintBluetoothThermal.writeBytes(bytes)) {
        throw const BluetoothPrinterException('connect');
      }
    }
  }
}

final bluetoothPrinterProvider = Provider<BluetoothPrinter>(
  (_) => const BluetoothPrinter(),
);
