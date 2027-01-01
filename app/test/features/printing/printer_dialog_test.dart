import 'dart:typed_data';

import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/cash/presentation/printer_dialog.dart';
import 'package:bakery_pos/features/printing/data/bluetooth_printer.dart';
import 'package:bakery_pos/features/printing/data/printer_service.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Two paired printers; the one that is off never answers.
class _FakeBluetooth extends BluetoothPrinter {
  const _FakeBluetooth();

  @override
  Future<List<PairedPrinter>> paired() async => const [
    PairedPrinter('JPS2610E', '41:42:00:D6:17:7D'),
    PairedPrinter('BlueTooth Printer', '66:32:A8:B8:5E:6A'),
    PairedPrinter('BS-457', 'B0:CB:BD:F7:9B:74'),
    PairedPrinter('BS-FX1415', '12:11:B5:3B:8C:31'),
    PairedPrinter('ATV-1008', '41:42:BD:72:E9:28'),
  ];

  @override
  Future<void> send(String address, Uint8List bytes) async =>
      throw const BluetoothPrinterException('connect');
}

void main() {
  testWidgets('a failed Bluetooth test says so above the buttons, even with '
      'a long list of printers', (t) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    t.view.physicalSize = const Size(1624, 930);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          bluetoothPrinterProvider.overrideWithValue(const _FakeBluetooth()),
        ],
        child: MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: PrinterDialog()),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Bluetooth'));
    await t.pumpAndSettle();
    await t.tap(find.text('BlueTooth Printer'));
    await t.pump();
    await t.runAsync(() => t.tap(find.byKey(const Key('printer-test'))));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pumpAndSettle();

    final status = find.byKey(const Key('printer-status'));
    expect(status, findsOneWidget);
    expect(
      find.text(
        'No se pudo conectar con la impresora. ¿Está encendida y cerca?',
      ),
      findsOneWidget,
    );
    // In sight, not scrolled away below the list.
    final box = t.getRect(status);
    expect(box.bottom, lessThanOrEqualTo(930));
    expect(
      box.top,
      lessThan(t.getTopLeft(find.byKey(const Key('printer-test'))).dy),
    );
  });

  testWidgets('58 mm: the roll is picked in the printer dialog and kept on '
      'this tablet', (t) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    t.view.physicalSize = const Size(1624, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(
      ProviderScope(
        overrides: [tillDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: PrinterDialog()),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Ancho del papel'), findsOneWidget);
    await t.enterText(find.byKey(const Key('printer-host')), '192.168.1.50');
    await t.tap(find.text('58 mm'));
    await t.pump();
    await t.runAsync(() async {
      await t.tap(find.byKey(const Key('printer-save')));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await t.pumpAndSettle();
    expect(await t.runAsync(() => db.getSessionValue(printerPaperKey)), '58');
  });
}
