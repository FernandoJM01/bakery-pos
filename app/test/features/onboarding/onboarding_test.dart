import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/onboarding/tour.dart';
import 'package:bakery_pos/core/onboarding/tutorials_api.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/onboarding/presentation/backoffice_home_screen.dart';
import 'package:bakery_pos/features/onboarding/presentation/till_tours.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// The server's tutorials and setup status, in memory.
class _Server extends Interceptor {
  final seen = <String, String>{};
  var failing = false;
  final steps = <Map<String, Object>>[
    {'key': 'business', 'done': true},
    {'key': 'branches', 'done': true},
    {'key': 'products', 'done': true},
    {'key': 'costs', 'done': false, 'missing': 58},
    {'key': 'staff', 'done': true},
    {'key': 'device', 'done': true},
    {'key': 'printer', 'done': false},
    {'key': 'kiosk', 'done': false},
  ];

  @override
  void onRequest(RequestOptions o, RequestInterceptorHandler h) {
    if (failing) {
      return h.reject(DioException(requestOptions: o));
    }
    final path = o.path;
    if (path == '/v1/me/tutorials') {
      return h.resolve(Response(requestOptions: o, data: {'seen': seen}));
    }
    if (path.startsWith('/v1/me/tutorials/')) {
      final key = path.split('/').last;
      if ((o.data as Map)['seen'] == false) {
        seen.remove(key);
      } else {
        seen[key] = '2026-12-22T12:00:00Z';
      }
      final step = key.replaceFirst('setup.', '');
      for (final s in steps) {
        if (s['key'] == step) s['done'] = seen.containsKey(key);
      }
      return h.resolve(Response(requestOptions: o, data: {'seen': seen}));
    }
    if (path == '/v1/setup-status') {
      return h.resolve(
        Response(
          requestOptions: o,
          data: {'steps': steps, 'trained': 4, 'staff': 6},
        ),
      );
    }
    h.reject(DioException(requestOptions: o));
  }
}

Widget _app(Widget home, List<Override> overrides) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    locale: const Locale('es', 'MX'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

void main() {
  late _Server server;
  late Dio dio;

  setUp(() {
    server = _Server();
    dio = Dio()..interceptors.add(server);
  });

  test('M31: the owner starts on Inicio; others keep their first section', () {
    expect(
      getPermittedBackofficeRoutes(['settings.manage', 'reports.branch']).first,
      AppRoutes.backofficeHome,
    );
    expect(
      getPermittedBackofficeRoutes(['reports.branch']),
      isNot(contains(AppRoutes.backofficeHome)),
    );
  });

  testWidgets('M31: a tour goes forward, back, and can be skipped', (
    tester,
  ) async {
    TourEnd? end;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                SizedBox(key: TourTargets.of('test.a'), width: 200, height: 40),
                TextButton(
                  key: const Key('go'),
                  onPressed: () async => end = await showTour(
                    context,
                    header: 'PRUEBA',
                    skipLabel: 'Ahora no',
                    steps: const [
                      TourStep(target: 'test.a', title: 'Uno', body: 'a'),
                      TourStep(target: 'test.none', title: 'Dos', body: 'b'),
                    ],
                  ),
                  child: const SizedBox(width: 40, height: 40),
                ),
              ],
            ),
          ),
        ),
        const [],
      ),
    );
    await tester.tap(find.byKey(const Key('go')));
    await tester.pumpAndSettle();
    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('PRUEBA · PASO 1 DE 2'), findsOneWidget);
    expect(find.byKey(const Key('tour-back')), findsNothing);

    await tester.tap(find.byKey(const Key('tour-next')));
    await tester.pumpAndSettle();
    // A part that isn't on screen: the card alone.
    expect(find.text('Dos'), findsOneWidget);
    expect(find.text('Terminar'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tour-back')));
    await tester.pumpAndSettle();
    expect(find.text('Uno'), findsOneWidget);

    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(end, TourEnd.skipped);
    expect(find.byKey(const Key('tour-card')), findsNothing);
  });

  test('M31: the tablet remembers a tour per person, with or without the '
      'server', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var online = false;
    final t = TillTutorials(
      db: db,
      api: TutorialsApi(dio),
      online: () => online,
    );

    expect(await t.due('ana', Tutorials.tillSale), isTrue);
    await t.markSeen('ana', Tutorials.tillSale);
    expect(await t.due('ana', Tutorials.tillSale), isFalse);
    // Offline: the server never heard.
    expect(server.seen, isEmpty);
    expect(await t.due('luis', Tutorials.tillSale), isTrue);

    // Luis did it on another tablet: the server says so.
    online = true;
    server.seen[Tutorials.tillSale] = '2026-12-21T10:00:00Z';
    expect(await t.due('luis', Tutorials.tillSale), isFalse);

    // Online, a new one reaches the server too.
    server.seen.clear();
    await t.markSeen('rosa', Tutorials.tillSale);
    expect(server.seen.keys, [Tutorials.tillSale]);

    // The server down: the tablet still decides.
    server.failing = true;
    expect(await t.due('pedro', Tutorials.tillSale), isTrue);
  });

  testWidgets('M31: Inicio lists the setup and ticks the tablet steps', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // Already seen: no welcome tour over the list.
    server.seen[Tutorials.webWelcome] = 'x';
    await tester.pumpWidget(
      _app(const BackofficeHomeScreen(), [dioProvider.overrideWithValue(dio)]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pon en marcha tu panadería'), findsOneWidget);
    expect(find.text('5 de 8'), findsOneWidget);
    expect(
      find.text(
        'Falta el costo de 58 presentaciones: su margen no se puede calcular.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('setup-go-costs')), findsOneWidget);
    expect(find.byKey(const Key('setup-go-business')), findsNothing);
    expect(find.text('4 de 6'), findsOneWidget);
    expect(find.byKey(const Key('tour-card')), findsNothing);

    await tester.tap(find.byKey(const Key('setup-mark-printer')));
    await tester.pumpAndSettle();
    expect(server.seen, contains(Tutorials.setupPrinter));
    expect(find.text('6 de 8'), findsOneWidget);
    expect(find.text('Desmarcar'), findsOneWidget);
  });

  testWidgets('M31: the first time, Inicio opens the welcome tour, once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(const BackofficeHomeScreen(), [dioProvider.overrideWithValue(dio)]),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tour-card')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tour-skip')));
    await tester.pumpAndSettle();
    expect(server.seen, contains(Tutorials.webWelcome));
    expect(find.byKey(const Key('tour-card')), findsNothing);
  });
}
