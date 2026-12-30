import 'dart:convert';

import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/auth/data/till_auth_service.dart';
import 'package:bakery_pos/features/auth/domain/till_auth_state.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:bakery_pos/features/stock/data/stock_repository.dart';
import 'package:bakery_pos/features/stock/presentation/production_screen.dart';
import 'package:bakery_pos/features/stock/domain/stock_math.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sale/sale_test_data.dart';

class _Session extends TillSessionNotifier {
  _Session(this.value);
  final TillSession value;
  @override
  TillSession? build() => value;
}

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 11, 2, 9);

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> pump(WidgetTester t, List<String> permissions) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() => seedTill(db));
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          tillSessionProvider.overrideWith(
            () => _Session(
              TillSession(
                staff: cashier,
                permissions: permissions,
                isOffline: true,
              ),
            ),
          ),
          saleClockProvider.overrideWithValue(() => now),
          stockRepositoryProvider.overrideWith(
            (ref) => StockRepository(db, null),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ProductionScreen()),
        ),
      ),
    );
    await settle(t);
  }

  Future<Map<String, dynamic>> lastPayload(WidgetTester t) async {
    final rows = await t.runAsync(() => db.select(db.outboxEntries).get());
    return jsonDecode(rows!.last.payload) as Map<String, dynamic>;
  }

  Future<void> tap(WidgetTester t, String key) async {
    await t.ensureVisible(find.byKey(Key(key)));
    await t.pump();
    await t.runAsync(() => t.tap(find.byKey(Key(key))));
    await settle(t);
  }

  testWidgets(
    'F1 / M20: the old pieces per tray show as Charola; 2½ charolas are '
    '45 pieces with the unit and note kept',
    (t) async {
      await pump(t, const ['stock.production_entry']);
      await t.runAsync(
        () =>
            (db.update(db.catalogVariants)
                  ..where((v) => v.id.equals(concha.variantId)))
                .write(const CatalogVariantsCompanion(unitsPerTray: Value(18))),
      );
      await t.pumpWidget(const SizedBox());
      await pump2(t, db, now);

      await tap(t, 'produce-${concha.variantId}');
      expect(find.byKey(const Key('prod-register')), findsOneWidget);
      // Charola is chosen first; 2 then ½ on the keypad.
      await tap(t, 'prod-key-2');
      await tap(t, 'prod-key-half');
      expect(t.widget<Text>(find.byKey(const Key('prod-qty'))).data, '2½');
      expect(find.text('Registrar 2½ charolas · 45 piezas'), findsOneWidget);
      await t.enterText(find.byKey(const Key('prod-note')), 'Orilla quemada');
      await tap(t, 'prod-save');

      final p = await lastPayload(t);
      expect(p['quantity'], 45);
      expect(p['unitName'], 'Charola');
      expect(p['unitPieces'], 18);
      expect(p['unitQty'], 2.5);
      expect(p['note'], 'Orilla quemada');
      expect(p['producedOn'], localDayOf(now));
    },
  );

  testWidgets('M20: 14 loose pieces: Piezas, type 14, save', (t) async {
    await pump(t, const ['stock.production_entry']);
    await tap(t, 'produce-${concha.variantId}');
    // No units set: Pieza is the only one and has no half key.
    expect(find.byKey(const Key('unit-pieza')), findsOneWidget);
    await tap(t, 'prod-key-1');
    await tap(t, 'prod-key-4');
    await tap(t, 'prod-key-half');
    expect(find.text('Registrar 14 piezas'), findsOneWidget);
    await tap(t, 'prod-save');
    final p = await lastPayload(t);
    expect(p['quantity'], 14);
    expect(p.containsKey('unitName'), isFalse);
  });

  testWidgets(
    'M20: the catalog units come first, the default chosen; − and + move by one',
    (t) async {
      await t.runAsync(() => seedTill(db));
      await t.runAsync(
        () => db
            .update(db.catalogProducts)
            .write(
              const CatalogProductsCompanion(
                productionUnitsJson: Value(
                  '[{"name":"Charola","pieces":20,"isDefault":false},'
                  '{"name":"Rejilla","pieces":60,"isDefault":true}]',
                ),
              ),
            ),
      );
      await pump2(t, db, now);
      await tap(t, 'produce-${concha.variantId}');
      expect(find.byKey(const Key('unit-Charola')), findsOneWidget);
      await tap(t, 'qty-plus');
      expect(find.text('Registrar 1 rejilla · 60 piezas'), findsOneWidget);
      await tap(t, 'unit-Charola');
      await tap(t, 'quick-3');
      await tap(t, 'qty-minus');
      expect(find.text('Registrar 2 charolas · 40 piezas'), findsOneWidget);
    },
  );

  testWidgets(
    'M20: Historial lists today; the baker undoes their own entry, then it '
    'shows struck out and the stock goes back',
    (t) async {
      await pump(t, const ['stock.production_entry']);
      await tap(t, 'produce-${concha.variantId}');
      await tap(t, 'quick-12');
      await tap(t, 'prod-save');
      expect(
        find.descendant(
          of: find.byKey(const Key('prod-stat-baked')),
          matching: find.text('12'),
        ),
        findsOneWidget,
      );

      await tap(t, 'tab-history');
      final id = (await t.runAsync(
        () => db.select(db.outboxEntries).getSingle(),
      ))!.id;
      expect(find.byKey(Key('entry-$id')), findsOneWidget);
      expect(find.byKey(const Key('hist-offline')), findsOneWidget);
      expect(find.text('Deshacer · 5 min'), findsOneWidget);
      await tap(t, 'undo-$id');
      final p = await lastPayload(t);
      expect(p['entryId'], id);
      expect(p['pieces'], 12);
      expect(p['variantId'], concha.variantId);
      expect(find.byKey(Key('entry-undone-$id')), findsOneWidget);
      expect(find.byKey(Key('undo-$id')), findsNothing);
      final stock = await t.runAsync(() => StockRepository(db, null).view(now));
      expect(stock![concha.variantId]?.onHand ?? 0, 0);
    },
  );

  testWidgets(
    'M20: after 5 minutes only a manager corrects, and needs a reason',
    (t) async {
      await t.runAsync(() async {
        await seedTill(db);
        await db
            .into(db.outboxEntries)
            .insert(
              OutboxEntriesCompanion.insert(
                id: 'old-entry',
                type: 'stock.produced',
                occurredAt: now.subtract(const Duration(minutes: 10)).toUtc(),
                actorStaffId: Value(cashier.id),
                payload: jsonEncode({
                  'variantId': concha.variantId,
                  'quantity': 20,
                  'producedOn': localDayOf(now),
                  'staffId': cashier.id,
                }),
              ),
            );
      });
      await pump2(t, db, now);
      await tap(t, 'tab-history');
      expect(find.byKey(const Key('undo-old-entry')), findsNothing);
      expect(find.byKey(const Key('correct-old-entry')), findsNothing);

      await t.pumpWidget(const SizedBox());
      await pump2(
        t,
        db,
        now,
        permissions: const ['stock.production_entry', 'stock.count_adjust'],
      );
      await tap(t, 'tab-history');
      await tap(t, 'correct-old-entry');
      expect(
        t
            .widget<FilledButton>(find.byKey(const Key('prod-correct-save')))
            .onPressed,
        isNull,
      );
      await t.enterText(
        find.byKey(const Key('prod-correct-reason')),
        'Se contó doble',
      );
      await t.pump();
      await tap(t, 'prod-correct-save');
      final p = await lastPayload(t);
      expect(p['entryId'], 'old-entry');
      expect(p['reason'], 'Se contó doble');
      expect(find.textContaining('Se contó doble'), findsOneWidget);
    },
  );

  testWidgets('M6.3: a manager confirms the waste list and it empties', (
    t,
  ) async {
    await pump(t, const [
      'stock.production_entry',
      'stock.waste',
      'stock.count_adjust',
    ]);
    await t.runAsync(() async {
      await db
          .update(db.catalogProducts)
          .write(
            const CatalogProductsCompanion(dayOldWasteAfterDays: Value(2)),
          );
      await db
          .into(db.localLots)
          .insert(
            LocalLotsCompanion.insert(
              id: 'old',
              variantId: concha.variantId,
              producedOn: daysBefore(localDayOf(DateTime.now()), 3),
              quantityLeft: 5,
            ),
          );
    });
    await t.pumpWidget(const SizedBox());
    await pump2(
      t,
      db,
      now,
      permissions: const [
        'stock.production_entry',
        'stock.waste',
        'stock.count_adjust',
      ],
    );
    await t.tap(find.byKey(const Key('tab-inventory')));
    await settle(t);
    expect(find.byKey(Key('due-${concha.variantId}')), findsOneWidget);
    await t.runAsync(
      () => t.tap(find.byKey(Key('due-confirm-${concha.variantId}'))),
    );
    await settle(t);
    final row = await t.runAsync(() => db.select(db.outboxEntries).getSingle());
    final p = jsonDecode(row!.payload) as Map<String, dynamic>;
    expect(p['reason'], 'EXPIRED');
    expect(p['lotId'], 'old');
    expect(p['quantity'], 5);
    expect(find.byKey(Key('due-${concha.variantId}')), findsNothing);
    expect(find.byKey(const Key('due-none')), findsOneWidget);
  });
  testWidgets(
    'M21: Registrar merma picks product, reason and pieces on one screen; '
    'over 20 needs a manager',
    (t) async {
      await t.runAsync(() async {
        await seedTill(db);
        await db
            .into(db.localLots)
            .insert(
              LocalLotsCompanion.insert(
                id: 'today',
                variantId: concha.variantId,
                producedOn: localDayOf(now),
                quantityLeft: 30,
              ),
            );
      });
      await pump2(
        t,
        db,
        now,
        permissions: const ['stock.production_entry', 'stock.waste'],
      );
      await tap(t, 'tab-inventory');
      await tap(t, 'waste-open');
      expect(
        t.widget<FilledButton>(find.byKey(const Key('waste-save'))).onPressed,
        isNull,
      );
      await tap(t, 'waste-variant-${concha.variantId}');
      await tap(t, 'waste-reason-BURNT');
      await tap(t, 'waste-key-2');
      await tap(t, 'waste-key-5');
      expect(
        find.text('Más de 20 piezas: pide al gerente que la registre.'),
        findsOneWidget,
      );
      expect(
        t.widget<FilledButton>(find.byKey(const Key('waste-save'))).onPressed,
        isNull,
      );
      await tap(t, 'waste-key-back');
      await tap(t, 'waste-minus');
      expect(t.widget<Text>(find.byKey(const Key('waste-qty'))).data, '1');
      await tap(t, 'waste-key-6');
      await tap(t, 'waste-save');
      final p = await lastPayload(t);
      expect(p['quantity'], 6);
      expect(p['reason'], 'BURNT');
      expect(p['variantId'], concha.variantId);
    },
  );

  testWidgets(
    'Pan frío: Armar bolsas fills whole bags with yesterday\'s bread of any '
    'kind and sends what is left to merma, offline',
    (t) async {
      final yesterday = daysBefore(localDayOf(now), 1);
      await t.runAsync(() async {
        await seedTill(db);
        await (db.update(db.catalogProducts)
              ..where((p) => p.name.equals('Pastel')))
            .write(const CatalogProductsCompanion(packSize: Value(4)));
        for (final (id, v, day, n) in [
          ('c-old', concha.variantId, yesterday, 5),
          ('c-new', concha.variantId, localDayOf(now), 8),
          ('g-old', galletas.variantId, yesterday, 4),
        ]) {
          await db
              .into(db.localLots)
              .insert(
                LocalLotsCompanion.insert(
                  id: id,
                  variantId: v,
                  producedOn: day,
                  quantityLeft: n,
                ),
              );
        }
      });
      await pump2(
        t,
        db,
        now,
        permissions: const ['stock.production_entry', 'stock.waste'],
      );
      await tap(t, 'tab-inventory');
      await tap(t, 'pack-open');
      // 9 old pieces: 2 bags, the last one left out goes to merma.
      expect(t.widget<Text>(find.byKey(const Key('pack-chosen'))).data, '8');
      expect(
        t.widget<Text>(find.byKey(const Key('pack-bags'))).data,
        '2 bolsas',
      );
      expect(find.byKey(const Key('pack-waste')), findsOneWidget);
      // One more makes 9: not a whole bag, so it cannot be saved.
      await tap(t, 'pack-inc-${galletas.variantId}');
      expect(find.byKey(const Key('pack-rest')), findsOneWidget);
      expect(
        t.widget<FilledButton>(find.byKey(const Key('pack-save'))).onPressed,
        isNull,
      );
      await tap(t, 'pack-dec-${galletas.variantId}');
      await tap(t, 'pack-save');
      final rows = await t.runAsync(() => db.select(db.outboxEntries).get());
      expect(rows!.map((r) => r.type), ['stock.packed', 'stock.wasted']);
      final p = jsonDecode(rows.first.payload) as Map<String, dynamic>;
      expect(p['bags'], 2);
      expect(p['packVariantId'], pastel.variantId);
      final w = jsonDecode(rows.last.payload) as Map<String, dynamic>;
      expect(w['variantId'], galletas.variantId);
      expect(w['quantity'], 1);
      expect(w['reason'], 'UNSOLD');
    },
  );

  testWidgets(
    'M21: counting shows the expected, "= N" takes it, and the summary '
    'lists the differences before saving',
    (t) async {
      await t.runAsync(() async {
        await seedTill(db);
        await db
            .into(db.localLots)
            .insert(
              LocalLotsCompanion.insert(
                id: 'today',
                variantId: concha.variantId,
                producedOn: localDayOf(now),
                quantityLeft: 12,
              ),
            );
      });
      await pump2(
        t,
        db,
        now,
        permissions: const ['stock.production_entry', 'stock.count_adjust'],
      );
      await tap(t, 'tab-inventory');
      await tap(t, 'count-open');
      await tap(t, 'count-row-${concha.variantId}');
      expect(find.text('= 12'), findsOneWidget);
      await tap(t, 'count-key-extra');
      expect(
        t.widget<Text>(find.byKey(Key('count-value-${concha.variantId}'))).data,
        '12',
      );
      await tap(t, 'count-key-1');
      await tap(t, 'count-key-0');
      expect(find.text('Faltan 2'), findsOneWidget);
      await tap(t, 'count-review');
      expect(find.byKey(const Key('count-summary')), findsOneWidget);
      expect(find.text('esperado 12 · contado 10'), findsOneWidget);
      await tap(t, 'count-save');
      final p = await lastPayload(t);
      expect(p['lines'], [
        {'variantId': concha.variantId, 'counted': 10},
      ]);
    },
  );

  testWidgets(
    'M26: Frescos is a big number on the card, a tap opens the detail with '
    'the lots, and the table view is remembered',
    (t) async {
      await t.runAsync(() async {
        await seedTill(db);
        await db
            .into(db.localLots)
            .insert(
              LocalLotsCompanion.insert(
                id: 'today',
                variantId: concha.variantId,
                producedOn: localDayOf(now),
                quantityLeft: 12,
              ),
            );
      });
      await pump2(
        t,
        db,
        now,
        permissions: const ['stock.production_entry', 'stock.waste'],
      );
      await tap(t, 'tab-inventory');
      expect(
        find.descendant(
          of: find.byKey(Key('fresh-${concha.variantId}')),
          matching: find.text('12'),
        ),
        findsOneWidget,
      );

      await tap(t, 'stock-${concha.variantId}');
      expect(find.byKey(const Key('stock-detail')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('detail-fresh')),
          matching: find.text('12'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('lot-today')), findsOneWidget);
      await tap(t, 'detail-waste');
      // Merma opens with this product already picked.
      expect(find.byKey(const Key('waste-reason-BURNT')), findsOneWidget);
      await t.tapAt(const Offset(5, 5));
      await settle(t);
      await t.pump(const Duration(seconds: 1));

      await t.tap(find.text('Tabla'));
      await settle(t);
      expect(find.byKey(const Key('inv-table')), findsOneWidget);
      expect(
        t.widget<Text>(find.byKey(Key('row-fresh-${concha.variantId}'))).data,
        '12',
      );
      final saved = await t.runAsync(
        () => db.getSessionValue('inventory.view'),
      );
      expect(saved, 'table');
    },
  );
}

/// Mounts the screen on a database that is already seeded.
Future<void> pump2(
  WidgetTester t,
  AppDatabase db,
  DateTime now, {
  List<String> permissions = const ['stock.production_entry'],
}) async {
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        tillDatabaseProvider.overrideWithValue(db),
        tillSessionProvider.overrideWith(
          () => _Session(
            TillSession(
              staff: cashier,
              permissions: permissions,
              isOffline: true,
            ),
          ),
        ),
        saleClockProvider.overrideWithValue(() => now),
        stockRepositoryProvider.overrideWith(
          (ref) => StockRepository(db, null),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('es', 'MX'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ProductionScreen()),
      ),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await t.pump(const Duration(milliseconds: 300));
  }
}
