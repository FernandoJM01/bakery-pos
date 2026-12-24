import 'package:bakery_pos/core/kiosk/kiosk.dart';
import 'package:bakery_pos/features/kiosk/presentation/kiosk_dialog.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('kiosk-test');
  late List<String> calls;
  late Map<String, bool> state;

  setUp(() {
    calls = [];
    state = {'owner': true, 'enabled': false, 'locked': false};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          switch (call.method) {
            case 'enable':
              state = {...state, 'enabled': state['owner']!, 'locked': true};
            case 'disable':
              state = {...state, 'enabled': false, 'locked': false};
            case 'release':
              state = {'owner': false, 'enabled': false, 'locked': false};
          }
          return state;
        });
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kioskProvider.overrideWithValue(const Kiosk(channel: channel)),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: KioskDialog()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('M28: the owner turns kiosk mode on and off', (tester) async {
    await open(tester);
    expect(find.text('Desactivado.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('kiosk-enable')));
    await tester.pumpAndSettle();
    expect(calls, ['status', 'enable']);
    expect(find.text('Activo: la tableta solo abre esta app.'), findsOneWidget);
    expect(find.byKey(const Key('kiosk-maintenance')), findsOneWidget);

    await tester.tap(find.byKey(const Key('kiosk-disable')));
    await tester.pumpAndSettle();
    expect(calls.last, 'disable');
    expect(find.text('Desactivado.'), findsOneWidget);
  });

  testWidgets('turning kiosk mode off never reads "pinned" on a device owner', (
    tester,
  ) async {
    state = {'owner': true, 'enabled': true, 'locked': true};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          // Android still says "locked" a moment after stopLockTask().
          if (call.method == 'disable') {
            state = {'owner': true, 'enabled': false, 'locked': true};
          }
          return state;
        });
    await open(tester);
    await tester.tap(find.byKey(const Key('kiosk-disable')));
    await tester.pumpAndSettle();
    expect(find.text('Desactivado.'), findsOneWidget);
    expect(find.text('Pantalla fijada en esta app.'), findsNothing);
    expect(find.byKey(const Key('kiosk-enable')), findsOneWidget);
  });

  testWidgets('a tablet that is not prepared offers screen pinning only', (
    tester,
  ) async {
    state = {'owner': false, 'enabled': false, 'locked': false};
    await open(tester);
    expect(find.text('Fijar pantalla'), findsOneWidget);
    expect(find.byKey(const Key('kiosk-release')), findsNothing);
  });

  testWidgets(
    '"Quitar el control" keeps the device owner so it can come back',
    (tester) async {
      state = {'owner': true, 'enabled': true, 'locked': true};
      await open(tester);
      await tester.tap(find.byKey(const Key('kiosk-release')));
      await tester.pumpAndSettle();
      expect(calls, ['status']);
      await tester.tap(find.byKey(const Key('kiosk-release-confirm')));
      await tester.pumpAndSettle();
      expect(calls.last, 'disable');
      expect(find.text('Desactivado.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('kiosk-enable')));
      await tester.pumpAndSettle();
      expect(calls.last, 'enable');
      expect(
        find.text('Activo: la tableta solo abre esta app.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('giving the tablet up for good asks twice', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('kiosk-release')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('kiosk-release-forever')));
    await tester.pumpAndSettle();
    expect(calls, ['status']);
    await tester.tap(find.byKey(const Key('kiosk-release-forever-confirm')));
    await tester.pumpAndSettle();
    expect(calls.last, 'release');
    expect(find.text('Fijar pantalla'), findsOneWidget);
  });
}
