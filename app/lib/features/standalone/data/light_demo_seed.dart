import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/edition/edition.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/storage/secure_storage.dart';
import '../../cash/data/shift_repository.dart';
import '../../printing/domain/business_info.dart';
import '../../sale/data/sale_repository.dart';
import '../domain/pin_hasher.dart';
import 'local_catalog_repository.dart';
import 'local_staff_repository.dart';
import 'standalone_setup.dart';

/// Someone the demo data signs in as.
typedef DemoPerson = ({String name, String role, String pin});

/// Test PINs for the demo bakery. Debug builds only; shown on screen after
/// loading, never used on a real tablet.
const demoPeople = <DemoPerson>[
  (name: 'Rosa Méndez', role: 'OWNER', pin: '1111'),
  (name: 'Carlos Ruiz', role: 'BRANCH_MANAGER', pin: '2222'),
  (name: 'Ana López', role: 'CASHIER', pin: '3333'),
  (name: 'Beto Sánchez', role: 'BAKER', pin: '4444'),
];

const demoBusiness = BusinessInfo(
  tradeName: 'Panadería La Espiga',
  legalName: 'La Espiga Panaderos S.A. de C.V.',
  rfc: 'EPA200101AB1',
  branchAddress: 'Av. Juárez 120, Centro',
  branchPhone: '33 1234 5678',
  footer: '¡Gracias por su compra! Vuelva pronto.',
);

/// Fills a fresh Light tablet with a bakery to try every screen (M27):
/// staff for each role, a catalog, a week of sales with its cortes, and
/// Producción turned on.
class LightDemoSeed {
  LightDemoSeed(this._db, this._storage, [this._hasher = const PinHasher()]);

  final AppDatabase _db;
  final SecureStorageService _storage;
  final PinHasher _hasher;

  Future<void> run({DateTime? now}) async {
    final today = now ?? DateTime.now();
    final owner = demoPeople.first;
    await StandaloneSetup(_db, _storage, _hasher).run(
      business: demoBusiness,
      branchName: 'Centro',
      ownerName: owner.name,
      pin: owner.pin,
    );
    final staffRepo = LocalStaffRepository(_db, _hasher);
    for (final p in demoPeople.skip(1)) {
      await staffRepo.add(name: p.name, role: p.role, pin: p.pin);
    }
    final staff = {for (final s in await _db.getAllStaff()) s.role: s};

    // Producción on, so the Panadero has something to open.
    await _db.setSessionValue(lightProductionKey, 'true');
    await applyLightRoles(
      _db,
      EditionCapabilities.standalone.copyWith(production: true),
    );

    final variants = await _catalog();
    await _sales(today, variants, staff);
  }

  Future<List<(String, String, CatalogVariant, String)>> _catalog() async {
    final repo = LocalCatalogRepository(_db);
    final cats = <String, String>{};
    for (final (name, color) in const [
      ('Pan dulce', '#C2410C'),
      ('Pan salado', '#B45309'),
      ('Pasteles', '#BE185D'),
      ('Galletas', '#A16207'),
      ('Bebidas', '#0F766E'),
    ]) {
      cats[name] = await repo.saveCategory(name: name, color: color);
    }
    const products = <(String, String, List<(String, int)>, String, bool)>[
      (
        'Concha',
        'Pan dulce',
        [('Vainilla', 1200), ('Chocolate', 1400)],
        'iva-0',
        false,
      ),
      ('Cuerno', 'Pan dulce', [('Pieza', 1500)], 'iva-0', false),
      ('Oreja', 'Pan dulce', [('Pieza', 1300)], 'iva-0', false),
      ('Dona glaseada', 'Pan dulce', [('Pieza', 1600)], 'iva-0', true),
      ('Polvorón', 'Pan dulce', [('Pieza', 1000)], 'iva-0', false),
      ('Rol de canela', 'Pan dulce', [('Pieza', 2200)], 'iva-0', false),
      ('Mantecada', 'Pan dulce', [('Pieza', 1100)], 'iva-0', false),
      ('Bolillo', 'Pan salado', [('Pieza', 300)], 'iva-0', false),
      ('Telera', 'Pan salado', [('Pieza', 400)], 'iva-0', false),
      ('Baguette', 'Pan salado', [('Pieza', 3500)], 'iva-0', false),
      (
        'Pan de caja',
        'Pan salado',
        [('Chico', 3800), ('Grande', 5200)],
        'iva-0',
        false,
      ),
      (
        'Pastel tres leches',
        'Pasteles',
        [('Rebanada', 4500), ('Chico', 32000), ('Grande', 52000)],
        'iva-0',
        false,
      ),
      (
        'Pastel de chocolate',
        'Pasteles',
        [('Rebanada', 4800), ('Chico', 35000), ('Grande', 56000)],
        'iva-0',
        false,
      ),
      (
        'Pay de queso',
        'Pasteles',
        [('Rebanada', 4200), ('Entero', 28000)],
        'iva-0',
        false,
      ),
      (
        'Galleta de avena',
        'Galletas',
        [('Pieza', 900), ('Bolsa 6', 4800)],
        'iva-0',
        true,
      ),
      (
        'Galleta chispas',
        'Galletas',
        [('Pieza', 1000), ('Bolsa 6', 5400)],
        'iva-0',
        true,
      ),
      (
        'Café americano',
        'Bebidas',
        [('Chico', 2500), ('Grande', 3500)],
        'iva-16',
        false,
      ),
      (
        'Café con leche',
        'Bebidas',
        [('Chico', 3000), ('Grande', 4000)],
        'iva-16',
        false,
      ),
      ('Chocolate caliente', 'Bebidas', [('Taza', 3200)], 'iva-16', false),
      ('Jugo de naranja', 'Bebidas', [('500 ml', 3500)], 'iva-0', false),
      ('Refresco', 'Bebidas', [('600 ml', 2200)], 'iva-16', true),
    ];
    for (final (name, cat, variants, iva, ieps) in products) {
      await repo.saveProduct(
        name: name,
        categoryId: cats[cat]!,
        ivaRateId: iva,
        iepsRateId: ieps ? 'ieps-8' : null,
        variants: [
          for (final (v, price) in variants)
            VariantDraft(name: v, priceCents: price),
        ],
      );
    }
    final all = await repo.load();
    return [
      for (final p in all.products)
        for (final v in p.variants)
          (
            p.product.name,
            p.product.ivaRateId,
            v,
            cats.entries.firstWhere((e) => e.value == p.product.categoryId).key,
          ),
    ];
  }

  /// Days of sales before today: five weeks, so ¿Cómo vamos? and
  /// Producción vs venta have normal days to compare with (M28).
  static const days = 35;

  Future<void> _record(
    String id,
    String type,
    DateTime at,
    String staffId,
    Map<String, Object?> payload,
  ) => _db
      .into(_db.outboxEntries)
      .insert(
        OutboxEntriesCompanion.insert(
          id: id,
          type: type,
          occurredAt: at.toUtc(),
          actorStaffId: Value(staffId),
          payload: jsonEncode(payload),
        ),
      );

  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// [days] before [today], 7:00 to 20:00, each day closed with its corte.
  /// Bread is baked at 6:30; most days some is left and thrown out at
  /// closing, some days a product runs out (M28).
  Future<void> _sales(
    DateTime today,
    List<(String, String, CatalogVariant, String)> variants,
    Map<String, StaffEntry> staff,
  ) async {
    final rnd = Random(27);
    var folio = 0;
    var z = 0;
    final cashiers = [
      staff['CASHIER']!,
      staff['BRANCH_MANAGER']!,
      staff['OWNER']!,
    ];
    // Bread sells more than cakes.
    int weight(String cat) => switch (cat) {
      'Pan salado' => 6,
      'Pan dulce' => 6,
      'Bebidas' => 3,
      'Galletas' => 2,
      _ => 1,
    };
    final pool = [
      for (final v in variants)
        for (var i = 0; i < weight(v.$4); i++) v,
    ];
    final baker = staff['BAKER']!;
    bool bread(String cat) => cat == 'Pan dulce' || cat == 'Pan salado';
    final soldSum = <String, int>{};
    for (var d = days; d >= 1; d--) {
      final day = DateTime(today.year, today.month, today.day - d);
      final sold = <String, int>{};
      final shiftId = 'demo-shift-$d';
      final opener = cashiers[d % 2];
      final openedAt = day.add(const Duration(hours: 7));
      final closedAt = day.add(const Duration(hours: 20));
      const float = 50000;
      var cash = 0;
      final tickets = 28 + rnd.nextInt(18);
      for (var t = 0; t < tickets; t++) {
        folio++;
        final at = openedAt.add(
          Duration(minutes: (t * 780 / tickets).round() + rnd.nextInt(15)),
        );
        final cashier = cashiers[rnd.nextInt(10) < 7 ? 0 : 1];
        final id = 'demo-sale-$folio';
        var total = 0;
        final lines = <LocalSaleLinesCompanion>[];
        final count = 1 + rnd.nextInt(3);
        for (var l = 0; l < count; l++) {
          final (name, iva, v, cat) = pool[rnd.nextInt(pool.length)];
          final qty = cat == 'Pan salado'
              ? 2 + rnd.nextInt(10)
              : (cat == 'Pasteles' && v.priceCents > 10000)
              ? 1
              : 1 + rnd.nextInt(4);
          final cents = v.priceCents * qty;
          total += cents;
          if (bread(cat)) sold[v.id] = (sold[v.id] ?? 0) + qty;
          final ivaBp = iva == 'iva-16' ? 1600 : 0;
          final base = (cents * 10000 / (10000 + ivaBp)).round();
          lines.add(
            LocalSaleLinesCompanion.insert(
              saleId: id,
              lineNo: l + 1,
              variantId: v.id,
              productName: name,
              variantName: v.name,
              quantity: qty,
              unitPriceCents: v.priceCents,
              grossCents: cents,
              lineDiscountCents: 0,
              orderDiscountCents: 0,
              netCents: cents,
              ivaRateId: iva,
              ivaBp: ivaBp,
              iepsBp: 0,
              baseCents: base,
              iepsCents: 0,
              ivaCents: cents - base,
            ),
          );
        }
        final voided = rnd.nextInt(40) == 0;
        if (!voided) cash += total;
        final tendered = ((total + 4999) ~/ 5000) * 5000;
        await _db
            .into(_db.localSales)
            .insert(
              LocalSalesCompanion.insert(
                id: id,
                folio: formatFolio(standaloneFolioPrefix, folio),
                folioNumber: folio,
                shiftId: Value(shiftId),
                cashierStaffId: cashier.id,
                cashierName: cashier.displayName,
                occurredAt: at.toUtc(),
                grossCents: total,
                discountCents: 0,
                totalCents: total,
                tenderedCents: tendered,
                changeCents: tendered - total,
                status: Value(voided ? 'VOIDED' : 'COMPLETED'),
              ),
            );
        await _db.batch((b) => b.insertAll(_db.localSaleLines, lines));
        if (voided) {
          for (final l in lines) {
            if (sold.containsKey(l.variantId.value)) {
              sold[l.variantId.value] =
                  sold[l.variantId.value]! - l.quantity.value;
            }
          }
        } else {
          // What the sale took from the shelf, as a till records it.
          await _record(id, 'sale.completed', at, cashier.id, {
            'folio': formatFolio(standaloneFolioPrefix, folio),
            'lines': [
              for (final l in lines)
                {
                  'lineNo': l.lineNo.value,
                  'variantId': l.variantId.value,
                  'quantity': l.quantity.value,
                  'dayOld': false,
                },
            ],
          });
        }
      }
      // Baked in the morning: what sold, plus some left over; about one
      // product in four ran out that day.
      final bakedAt = day.add(const Duration(hours: 6, minutes: 30));
      for (final MapEntry(key: v, value: q) in sold.entries) {
        if (q <= 0) continue;
        soldSum[v] = (soldSum[v] ?? 0) + q;
        final left = rnd.nextInt(4) == 0 ? 0 : 1 + (q * rnd.nextInt(25) ~/ 100);
        final entry = 'demo-bake-$d-$v';
        await _record(entry, 'stock.produced', bakedAt, baker.id, {
          'variantId': v,
          'quantity': q + left,
          'producedOn': _ymd(day),
          'staffId': baker.id,
        });
        if (left > 0) {
          await _record(
            'demo-waste-$d-$v',
            'stock.wasted',
            closedAt,
            baker.id,
            {
              'variantId': v,
              'quantity': left,
              'reason': 'UNSOLD',
              'lotId': entry,
              'staffId': baker.id,
            },
          );
        }
      }
      z++;
      final expected = float + cash;
      final variance = [0, 0, 0, -500, 1000, 0, -200][d % 7];
      await _db
          .into(_db.localShifts)
          .insert(
            LocalShiftsCompanion.insert(
              id: shiftId,
              status: 'CLOSED',
              openedAt: openedAt.toUtc(),
              openedByStaffId: opener.id,
              openedByName: opener.displayName,
              floatCents: float,
              zNumber: Value(z),
              closedAt: Value(closedAt.toUtc()),
              closedByStaffId: Value(opener.id),
              closedByName: Value(opener.displayName),
              expectedCents: Value(expected),
              countedCents: Value(expected + variance),
              varianceCents: Value(variance),
            ),
          );
    }
    // Today's first batch, a day's average of each bread.
    final morning = DateTime(today.year, today.month, today.day, 6, 30);
    if (!morning.isAfter(today)) {
      for (final MapEntry(key: v, value: q) in soldSum.entries) {
        await _record('demo-bake-0-$v', 'stock.produced', morning, baker.id, {
          'variantId': v,
          'quantity': (q / days).ceil(),
          'producedOn': _ymd(today),
          'staffId': baker.id,
        });
      }
    }
    await _db.batch((b) {
      b.insertAllOnConflictUpdate(_db.syncStateEntries, [
        SyncStateEntriesCompanion.insert(key: folioNumberKey, intValue: folio),
        SyncStateEntriesCompanion.insert(key: zNumberKey, intValue: z),
      ]);
    });
  }
}

final lightDemoSeedProvider = Provider<LightDemoSeed>(
  (ref) => LightDemoSeed(
    ref.watch(tillDatabaseProvider),
    ref.watch(secureStorageProvider),
  ),
);
