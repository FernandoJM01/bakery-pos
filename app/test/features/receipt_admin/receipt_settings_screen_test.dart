import 'dart:typed_data';

import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/catalog/data/catalog_admin_service.dart';
import 'package:bakery_pos/features/printing/data/receipt_settings_sync.dart';
import 'package:bakery_pos/features/printing/domain/business_info.dart';
import 'package:bakery_pos/features/printing/presentation/receipt_design_editor.dart';
import 'package:bakery_pos/features/receipt_admin/presentation/receipt_settings_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../admin_test_harness.dart';

final _logo = ReceiptLogo(
  width: 8,
  height: 1,
  data: Uint8List.fromList([0xF0]),
);

Future<FakeApiInterceptor> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1280, 2400);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final api = FakeApiInterceptor();
  final dio = Dio()..interceptors.add(api);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(dio),
        photoPickerProvider.overrideWithValue(
          () async => (bytes: Uint8List.fromList([1, 2, 3]), name: 'logo.png'),
        ),
        logoReaderProvider.overrideWithValue((file, width) async => _logo),
      ],
      child: MaterialApp(
        locale: const Locale('es', 'MX'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ReceiptSettingsScreen(),
      ),
    ),
  );
  await t.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('M28: the owner picks the ink saver, uploads a logo and saves; '
      'the logo is sent once, not on every save', (t) async {
    final api = await _pump(t);
    // Never saved: it starts from what the tills print today.
    expect(find.byKey(const Key('ticket-preview')), findsOneWidget);
    expect(
      t
          .widget<TextFormField>(find.byKey(const Key('tk-trade')))
          .controller!
          .text,
      BusinessInfo.demo.tradeName,
    );

    await tapKey(t, 'tk-design-classic_saver');
    await tapKey(t, 'tk-logo-upload');
    expect(find.byKey(const Key('tk-logo-remove')), findsOneWidget);
    expect(find.byKey(const Key('tk-logo-size')), findsOneWidget);
    await t.enterText(find.byKey(const Key('tk-qr')), 'https://wa.me/1');
    await tapKey(t, 'tk-save');

    expect(api.receiptPuts, hasLength(1));
    final put = api.receiptPuts.single;
    expect(put['design'], 'classic_saver');
    expect(put['qrUrl'], 'https://wa.me/1');
    expect(put['tradeName'], BusinessInfo.demo.tradeName);
    expect((put['logo'] as Map)['width'], 8);
    expect(find.text('Diseño del ticket guardado'), findsOneWidget);

    // A second save leaves the logo out: the server keeps it.
    await tapKey(t, 'tk-design-modern');
    await tapKey(t, 'tk-save');
    expect(api.receiptPuts.last.containsKey('logo'), isFalse);
    expect(api.receiptSettings['logo'], isNotNull);

    // Quitar sends null.
    await tapKey(t, 'tk-logo-remove');
    await tapKey(t, 'tk-save');
    expect(api.receiptPuts.last['logo'], isNull);
    expect(api.receiptPuts.last.containsKey('logo'), isTrue);
  });

  testWidgets('M28: each branch sets its address and phone; its name '
      'follows the company until it has its own', (t) async {
    final api = await _pump(t);
    // Both branches are offered next to the company.
    expect(find.byKey(const Key('tk-scope-company')), findsOneWidget);
    // The company's ticket no longer asks for an address: each branch's.
    expect(find.byKey(const Key('tk-address')), findsNothing);

    final norte = api.branchId2;
    await tapKey(t, 'tk-scope-$norte');
    expect(find.byKey(const Key('tkb-address')), findsOneWidget);
    // The name is the company's, shown in grey.
    expect(find.byKey(const Key('tkb-trade-company')), findsOneWidget);

    await t.enterText(find.byKey(const Key('tkb-address')), '');
    await t.pump();
    expect(find.byKey(const Key('tkb-address-missing')), findsOneWidget);
    await t.enterText(
      find.byKey(const Key('tkb-address')),
      'Av. Hidalgo 210, C.P. 76000',
    );
    await t.enterText(find.byKey(const Key('tkb-phone')), '442 123 4567');
    await t.tap(find.text('Propio').first);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('tkb-trade')), 'Bisquets Norte');
    await t.pump();
    // The preview prints what Norte's tills will print.
    expect(find.byKey(const Key('ticket-preview')), findsOneWidget);
    await tapKey(t, 'tkb-save');

    final put = api.branchReceiptPuts.single;
    expect(put['branchId'], norte);
    expect(put['address'], 'Av. Hidalgo 210, C.P. 76000');
    expect(put['phone'], '442 123 4567');
    expect(put['tradeName'], 'Bisquets Norte');
    expect(put['footer'], isNull);
    expect(put['ownStyle'], isFalse);
    // The company's style: no logo goes up with a branch that uses it.
    expect(put.containsKey('logo'), isFalse);
    expect(find.text('Ticket de Sucursal Norte guardado'), findsOneWidget);
  });

  test('M28: a till takes the saved ticket once and is told "unchanged" '
      'after', () async {
    final api = FakeApiInterceptor()
      ..receiptSettings = {
        'design': 'artisan',
        'tradeName': 'Los Hermanos',
        'legalName': '',
        'rfc': '',
        'address': 'Calle 1',
        'phone': '',
        'footer': 'Gracias',
        'qrUrl': '',
        'logo': _logo.toJson(),
        'updatedAt': '2026-12-19T08:00:00.000Z',
      };
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final c = ProviderContainer(
      overrides: [
        dioProvider.overrideWithValue(Dio()..interceptors.add(api)),
        tillDatabaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(c.dispose);
    final pull = Provider(
      (ref) =>
          () => pullReceiptSettings(ref),
    );

    await c.read(pull)();
    final info = c.read(businessInfoProvider);
    expect(info.design, ReceiptDesign.artisan);
    expect(info.tradeName, 'Los Hermanos');
    expect(info.logo!.data, _logo.data);
    final kept = BusinessInfo.decode(await db.getSessionValue(businessInfoKey));
    expect(kept!.design, ReceiptDesign.artisan);
    expect(
      await db.getSessionValue(receiptUpdatedAtKey),
      '2026-12-19T08:00:00.000Z',
    );

    // Unchanged: 204, and what the till has stays.
    c.read(businessInfoProvider.notifier).set(BusinessInfo.demo);
    await c.read(pull)();
    expect(c.read(businessInfoProvider).design, ReceiptDesign.classic);
  });
}
