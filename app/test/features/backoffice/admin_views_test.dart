import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/features/backoffice/common/admin_views.dart';
import 'package:bakery_pos/features/branches/presentation/branches_screen.dart';
import 'package:bakery_pos/features/devices/presentation/devices_screen.dart';
import 'package:bakery_pos/features/staff/presentation/staff_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  AdminViewStore store,
) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final dio = Dio()..interceptors.add(FakeApiInterceptor());
  await tester.pumpWidget(
    ProviderScope(
      // A new scope each time, as when the page is opened again.
      key: UniqueKey(),
      overrides: [
        adminViewStoreProvider.overrideWithValue(store),
        dioProvider.overrideWithValue(dio),
        restClientProvider.overrideWithValue(RestClient(dio)),
      ],
      child: MaterialApp(
        locale: const Locale('es', 'MX'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final screens = <String, (Widget, String, String)>{
    'Sucursales': (const BranchesScreen(), 'branch-card-', 'branches-table'),
    'Personal': (const StaffScreen(), 'staff-card-', 'staff-table'),
    'Dispositivos': (const DevicesScreen(), 'device-card-', 'devices-table'),
  };

  for (final MapEntry(key: name, value: (screen, cardPrefix, tableKey))
      in screens.entries) {
    testWidgets(
      '$name opens on cards, switches to the table and remembers it',
      (tester) async {
        final store = MemoryAdminViewStore();
        final cards = find.byWidgetPredicate(
          (w) =>
              w is AdminCard &&
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith(cardPrefix),
        );

        await _pump(tester, screen, store);
        expect(cards, findsWidgets);
        expect(find.byKey(Key(tableKey)), findsNothing);

        // Every card is the same size, whatever its content.
        final sizes = tester
            .widgetList(cards)
            .map((w) => tester.getSize(find.byWidget(w)))
            .toSet();
        expect(sizes, hasLength(1));

        await tester.tap(find.byKey(const Key('view-toggle-table')));
        await tester.pumpAndSettle();
        expect(find.byKey(Key(tableKey)), findsOneWidget);
        expect(cards, findsNothing);

        // Opened again later: still the table.
        await _pump(tester, screen, store);
        expect(find.byKey(Key(tableKey)), findsOneWidget);

        await tester.tap(find.byKey(const Key('view-toggle-cards')));
        await tester.pumpAndSettle();
        await _pump(tester, screen, store);
        expect(cards, findsWidgets);
      },
    );
  }

  test('each section keeps its own choice', () {
    final store = MemoryAdminViewStore({'bo_view_staff': 'table'});
    final container = ProviderContainer(
      overrides: [adminViewStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    expect(container.read(adminViewProvider('staff')), AdminView.table);
    expect(container.read(adminViewProvider('devices')), AdminView.cards);
    container.read(adminViewProvider('devices').notifier).set(AdminView.table);
    expect(store.read('bo_view_devices'), 'table');
  });
}
