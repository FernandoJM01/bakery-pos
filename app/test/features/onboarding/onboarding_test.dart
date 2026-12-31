import 'package:bakery_pos/core/onboarding/tour.dart';
import 'package:bakery_pos/core/onboarding/tutorials_api.dart';
import 'package:bakery_pos/core/edition/edition.dart';
import 'package:bakery_pos/core/router/app_router.dart';
import 'package:bakery_pos/features/auth/domain/till_auth_state.dart';
import 'package:bakery_pos/features/cash/domain/cash_rules.dart';
import 'package:bakery_pos/features/onboarding/presentation/till_news.dart';
import 'package:bakery_pos/features/staff/presentation/staff_news.dart';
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

  group('Novedades (Caja 1.1.15)', () {
    TillSession who(String role, List<String> perms) => TillSession(
      staff: StaffEntry(
        id: role,
        displayName: 'María',
        role: role,
        offlinePinVerifier: '',
        pinUpdatedAt: DateTime(2026),
      ),
      permissions: perms,
      isOffline: true,
    );
    const cashier = [
      'sale.create',
      'cash.open_shift',
      'cash.close_shift',
      'orders.manage',
      'orders.pickup',
      'stock.waste',
    ];

    test('a cashier on a connected tablet gets all four, each on its '
        'real button', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('es'));
      final items = tillNewsItems(
        l10n,
        session: who('CASHIER', cashier),
        caps: EditionCapabilities.connected,
        rules: CashRules.defaults,
      );
      expect(items.map((i) => i.step.target), [
        'till.merma',
        'till.bags',
        'till.nav.cash',
        'till.nav.orders',
      ]);
      // The owner's limits, not fixed text.
      expect(items[2].line, contains(r'$1,000'));
      expect(items[0].step.note, contains('20 piezas'));
    });

    test('Light has no Pedidos; a manager never needed a PIN for cash; '
        'a baker gets none', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('es'));
      List<String> targets(TillSession s, EditionCapabilities c) => [
        for (final i in tillNewsItems(
          l10n,
          session: s,
          caps: c,
          rules: CashRules.defaults,
        ))
          i.step.target,
      ];
      expect(targets(who('CASHIER', cashier), EditionCapabilities.standalone), [
        'till.merma',
        'till.bags',
        'till.nav.cash',
      ]);
      expect(
        targets(
          who('BRANCH_MANAGER', [...cashier, 'cash.movement']),
          EditionCapabilities.connected,
        ),
        ['till.merma', 'till.bags', 'till.nav.orders'],
      );
      expect(
        targets(
          who('BAKER', ['stock.production_entry', 'stock.waste']),
          EditionCapabilities.connected,
        ),
        isEmpty,
      );
      expect(newsAppliesTo('BAKER'), isFalse);
      expect(newsAppliesTo('CASHIER'), isTrue);
    });

    testWidgets('the welcome card: «Ver dónde están» or «Después»', (
      tester,
    ) async {
      final l10n = await AppLocalizations.delegate.load(const Locale('es'));
      final items = tillNewsItems(
        l10n,
        session: who('CASHIER', cashier),
        caps: EditionCapabilities.standalone,
        rules: CashRules.defaults,
      );
      bool? result;
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              key: const Key('open'),
              onPressed: () async => result = await showDialog<bool>(
                context: context,
                builder: (_) => NewsWelcomeDialog(name: 'María', items: items),
              ),
              child: const Text('abrir'),
            ),
          ),
          const [],
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(
        find.text('Hola, María. La Caja tiene 3 cosas nuevas'),
        findsOneWidget,
      );
      expect(find.text('NOVEDADES · CAJA 1.1.15'), findsOneWidget);
      expect(find.text('Pedidos sin internet'), findsNothing);
      await tester.tap(find.byKey(const Key('news-later')));
      await tester.pumpAndSettle();
      expect(result, isFalse);
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('news-show-me')));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    test("the tablet tells Light's Empleados who has seen it", () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final t = TillTutorials(
        db: db,
        api: TutorialsApi(dio),
        online: () => false,
      );
      expect(await t.seenHere('ana', Tutorials.tillNews), isFalse);
      await t.markSeen('ana', Tutorials.tillNews);
      expect(await t.seenHere('ana', Tutorials.tillNews), isTrue);
      expect(await t.seenHere('luis', Tutorials.tillNews), isFalse);
    });

    test('Empleados shows when, in short Spanish', () {
      expect(shortWhen(DateTime(2026, 12, 31, 8, 5)), '31 dic, 8:05');
    });
  });
}
