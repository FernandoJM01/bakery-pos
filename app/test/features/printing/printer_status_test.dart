import 'dart:typed_data';

import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/printing/data/bluetooth_printer.dart';
import 'package:bakery_pos/features/printing/data/printer_service.dart';
import 'package:bakery_pos/features/printing/domain/escpos.dart';
import 'package:bakery_pos/features/printing/presentation/printer_status.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Bluetooth printer that fails until it is reconnected.
class _FlakyBluetooth extends BluetoothPrinter {
  _FlakyBluetooth({this.off = false});
  final bool off;
  bool linked = false;
  int resets = 0;

  @override
  Future<void> reset() async {
    resets++;
    if (off) throw const BluetoothPrinterException('off');
    linked = true;
  }

  @override
  Future<void> send(String address, Uint8List bytes) async {
    if (!linked) throw const BluetoothPrinterException('connect');
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('M31: the printer remembers how it did', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('no printer: none; a good print: ok; a dead one: failed', () async {
      var dead = false;
      final service = PrinterService(db, (_, _, _) async {
        if (dead) throw Exception('refused');
      });
      await service.loadHealth();
      expect(service.health.value.state, PrinterState.none);

      await service.saveConfig('10.0.0.5', 9100);
      expect(service.health.value.state, PrinterState.unknown);
      expect(await service.print([const PrintLine('x')]), isTrue);
      expect(service.health.value.state, PrinterState.ok);

      dead = true;
      expect(await service.print([const PrintLine('x')]), isFalse);
      expect(service.health.value.state, PrinterState.failed);
      expect(service.health.value.reason, 'network');
    });

    test(
      'reconnecting a Bluetooth printer makes the next print work',
      () async {
        final bt = _FlakyBluetooth();
        final service = PrinterService(db, (_, _, _) async {}, bt);
        await service.saveBluetooth('AA:BB', 'MTP-II');
        expect(await service.print([const PrintLine('x')]), isFalse);
        expect(service.health.value.reason, 'connect');

        expect(await service.reconnectAndPrint([const PrintLine('x')]), isTrue);
        expect(bt.resets, 1);
        expect(service.health.value.state, PrinterState.ok);
      },
    );

    test('Bluetooth off on the tablet is told as such', () async {
      final service = PrinterService(
        db,
        (_, _, _) async {},
        _FlakyBluetooth(off: true),
      );
      await service.saveBluetooth('AA:BB', 'MTP-II');
      expect(await service.reconnectAndPrint([const PrintLine('x')]), isFalse);
      expect(service.health.value.reason, 'off');
    });
  });

  testWidgets('the top-bar button shows red after a failure and the dialog '
      'reconnects and prints', (t) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final bt = _FlakyBluetooth();
    final container = ProviderContainer(
      overrides: [
        tillDatabaseProvider.overrideWithValue(db),
        bluetoothPrinterProvider.overrideWithValue(bt),
      ],
    );
    addTearDown(container.dispose);
    final service = container.read(printerServiceProvider);
    await t.runAsync(() async {
      await service.saveBluetooth('AA:BB', 'MTP-II');
      await service.print([const PrintLine('x')]);
    });

    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: Center(child: PrinterStatusButton())),
        ),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('printer-dot-failed')), findsOneWidget);

    await t.tap(find.byKey(const Key('printer-status-button')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('printer-status-failed')), findsOneWidget);

    await t.runAsync(
      () => t.tap(find.byKey(const Key('printer-reconnect-button'))),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('printer-status-ok')), findsOneWidget);
    expect(bt.resets, 1);
  });
}
