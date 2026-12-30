import 'package:bakery_pos/core/onboarding/tour.dart';
import 'package:bakery_pos/core/onboarding/tutorials_api.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/auth/presentation/till_home_screen.dart';
import 'package:bakery_pos/features/onboarding/presentation/web_tours.dart';
import 'package:bakery_pos/features/settings/presentation/appearance_settings_screen.dart';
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
      return h.resolve(Response(requestOptions: o, data: {'seen': seen}));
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

  test(
    'M31: the panel tour covers only the sections this person sees',
    () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('es'));
      final steps = webTourSteps(
        Tutorials.webWelcome,
        l10n,
        sections: [
          (AppRoutes.backofficeReports, 'Reportes'),
          (AppRoutes.backofficeStock, 'Inventario'),
        ],
      );
      expect(steps.map((s) => s.target), [
        'web.nav.${AppRoutes.backofficeReports}',
        'web.nav.${AppRoutes.backofficeStock}',
        'web.profile',
      ]);
      expect(steps.first.title, 'Reportes');
      expect(steps.first.body, l10n.tourNavReports);
    },
  );

  test('M31: the tablet palette button opens Apariencia', () {
    expect(
      TillSectionPlaceholder.forRoute(AppRoutes.tillSettings),
      isA<AppearanceSettingsScreen>(),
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
}
