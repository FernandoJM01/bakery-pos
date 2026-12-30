import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/local_database.dart';

/// A presentation being edited: "Pieza $12.00", "Chocolate $14.00".
class VariantDraft {
  VariantDraft({
    this.id,
    this.name = '',
    this.priceCents = 0,
    this.active = true,
  });
  String? id;
  String name;
  int priceCents;
  bool active;
}

/// A product with its presentations, for the Productos tab.
class AdminProduct {
  const AdminProduct(this.product, this.variants);
  final CatalogProduct product;
  final List<CatalogVariant> variants;
}

class AdminCatalog {
  const AdminCatalog(this.categories, this.products, this.taxes);
  final List<CatalogCategory> categories;
  final List<AdminProduct> products;
  final List<CatalogTaxRate> taxes;
}

/// What loading a price list did.
class PriceListResult {
  int created = 0;
  int updated = 0;
  int same = 0;
  int hidden = 0;
}

/// "Pingüino" and "pinguino " are the same name.
String sameName(String name) {
  const from = 'áàäâéèëêíìïîóòöôúùüûñ';
  const to = 'aaaaeeeeiiiioooouuuun';
  final lower = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final b = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

/// "9.50" → 950; anything that is not pesos with at most two decimals → null.
int? priceCents(String price) {
  final m = RegExp(r'^(\d{1,6})(?:\.(\d{1,2}))?$').firstMatch(price.trim());
  if (m == null) return null;
  return int.parse(m[1]!) * 100 + int.parse((m[2] ?? '0').padRight(2, '0'));
}

/// Category colors offered on the tablet; the grid uses them for tiles
/// without a photo.
const categoryColors = [
  '#F3E1C7',
  '#F8D9C4',
  '#E6EDD5',
  '#F6E7A8',
  '#E9DDF1',
  '#D8E8F0',
];

/// Products and prices on a Light tablet (M27). The till reads the same
/// tables, so a change shows in Ventas at once.
class LocalCatalogRepository {
  LocalCatalogRepository(this._db);
  final AppDatabase _db;
  static const _uuid = Uuid();

  Future<AdminCatalog> load() async {
    final cats =
        await (_db.select(_db.catalogCategories)..orderBy([
              (c) => OrderingTerm(expression: c.sortOrder),
              (c) => OrderingTerm(expression: c.name),
            ]))
            .get();
    final products =
        await (_db.select(_db.catalogProducts)..orderBy([
              (p) => OrderingTerm(expression: p.sortOrder),
              (p) => OrderingTerm(expression: p.name),
            ]))
            .get();
    final variants = await (_db.select(
      _db.catalogVariants,
    )..orderBy([(v) => OrderingTerm(expression: v.sortOrder)])).get();
    final taxes =
        await (_db.select(_db.catalogTaxRates)
              ..where((t) => t.isActive.equals(true))
              ..orderBy([(t) => OrderingTerm(expression: t.rateBp)]))
            .get();
    final byProduct = <String, List<CatalogVariant>>{};
    for (final v in variants) {
      byProduct.putIfAbsent(v.productId, () => []).add(v);
    }
    return AdminCatalog(cats, [
      for (final p in products) AdminProduct(p, byProduct[p.id] ?? const []),
    ], taxes);
  }

  Future<String> saveCategory({
    String? id,
    required String name,
    String? color,
    bool active = true,
  }) async {
    if (id != null) {
      await (_db.update(
        _db.catalogCategories,
      )..where((c) => c.id.equals(id))).write(
        CatalogCategoriesCompanion(
          name: Value(name.trim()),
          color: color == null ? const Value.absent() : Value(color),
          isActive: Value(active),
        ),
      );
      return id;
    }
    final count = await _db.select(_db.catalogCategories).get();
    final newId = _uuid.v7();
    await _db
        .into(_db.catalogCategories)
        .insert(
          CatalogCategoriesCompanion.insert(
            id: newId,
            name: name.trim(),
            sortOrder: count.length,
            color: Value(color ?? categoryColors[count.length % 6]),
            isActive: active,
          ),
        );
    return newId;
  }

  /// Creates or updates a product and its presentations. Presentations are
  /// never deleted (past sales point at them); a removed one is turned off.
  Future<String> saveProduct({
    String? id,
    required String name,
    required String categoryId,
    required String ivaRateId,
    String? iepsRateId,
    required List<VariantDraft> variants,
    bool active = true,
    int? packSize,
  }) => _db.transaction(() async {
    final productId = id ?? _uuid.v7();
    if (id == null) {
      final count = await (_db.select(
        _db.catalogProducts,
      )..where((p) => p.categoryId.equals(categoryId))).get();
      await _db
          .into(_db.catalogProducts)
          .insert(
            CatalogProductsCompanion.insert(
              id: productId,
              categoryId: categoryId,
              name: name.trim(),
              unit: 'PIECE',
              ivaRateId: ivaRateId,
              iepsRateId: Value(iepsRateId),
              packSize: Value(packSize),
              sortOrder: count.length,
              isActive: active,
            ),
          );
    } else {
      await (_db.update(
        _db.catalogProducts,
      )..where((p) => p.id.equals(id))).write(
        CatalogProductsCompanion(
          name: Value(name.trim()),
          categoryId: Value(categoryId),
          ivaRateId: Value(ivaRateId),
          iepsRateId: Value(iepsRateId),
          isActive: Value(active),
          packSize: Value(packSize),
        ),
      );
    }
    final kept = <String>{};
    for (final (i, v) in variants.indexed) {
      final vName = v.name.trim().isEmpty ? 'Pieza' : v.name.trim();
      if (v.id == null) {
        final vid = _uuid.v7();
        v.id = vid;
        await _db
            .into(_db.catalogVariants)
            .insert(
              CatalogVariantsCompanion.insert(
                id: vid,
                productId: productId,
                name: vName,
                priceCents: v.priceCents,
                sortOrder: i,
                isActive: v.active,
              ),
            );
      } else {
        await (_db.update(
          _db.catalogVariants,
        )..where((x) => x.id.equals(v.id!))).write(
          CatalogVariantsCompanion(
            name: Value(vName),
            priceCents: Value(v.priceCents),
            sortOrder: Value(i),
            isActive: Value(v.active),
          ),
        );
      }
      kept.add(v.id!);
    }
    await (_db.update(_db.catalogVariants)
          ..where((x) => x.productId.equals(productId) & x.id.isNotIn(kept)))
        .write(const CatalogVariantsCompanion(isActive: Value(false)));
    return productId;
  });

  /// Loads a bakery's price list (assets/catalog/precios-cliente.json, the
  /// same file the server's load-catalog reads): each product a Pieza at its
  /// price, IVA 0%. A product already there (same name in the same
  /// category, accents and case aside) gets its Pieza price instead of a
  /// copy, so loading twice changes nothing. [hideOthers] turns off (never
  /// deletes) the products not on the list.
  Future<PriceListResult> loadPriceList(
    Map<String, dynamic> list, {
    bool hideOthers = false,
  }) => _db.transaction(() async {
    final r = PriceListResult();
    var iva0 =
        (await (_db.select(_db.catalogTaxRates)..where(
                  (t) =>
                      t.kind.equals('IVA') &
                      t.rateBp.equals(0) &
                      t.isActive.equals(true),
                ))
                .get())
            .firstOrNull
            ?.id;
    if (iva0 == null) {
      iva0 = _uuid.v7();
      await _db
          .into(_db.catalogTaxRates)
          .insert(
            CatalogTaxRatesCompanion.insert(
              id: iva0,
              kind: 'IVA',
              name: 'IVA 0%',
              rateBp: 0,
              isActive: true,
            ),
          );
    }
    final onList = <String>{};
    for (final c in (list['categories'] as List).cast<Map<String, dynamic>>()) {
      final name = (c['name'] as String).trim();
      final cats = await _db.select(_db.catalogCategories).get();
      final found = cats.where((x) => sameName(x.name) == sameName(name));
      String categoryId;
      if (found.isEmpty) {
        categoryId = await saveCategory(name: name);
      } else {
        categoryId =
            (found.where((x) => x.isActive).firstOrNull ?? found.first).id;
        await (_db.update(_db.catalogCategories)
              ..where((x) => x.id.equals(categoryId)))
            .write(const CatalogCategoriesCompanion(isActive: Value(true)));
      }
      final products = await (_db.select(
        _db.catalogProducts,
      )..where((p) => p.categoryId.equals(categoryId))).get();
      for (final p in (c['products'] as List).cast<Map<String, dynamic>>()) {
        final pName = (p['name'] as String).trim();
        if (p['variants'] != null) {
          onList.add(
            await _loadFlavors(
              categoryId: categoryId,
              name: pName,
              variants: (p['variants'] as List).cast<Map<String, dynamic>>(),
              ivaRateId: iva0,
              result: r,
            ),
          );
          continue;
        }
        final cents = priceCents(p['price'] as String);
        if (cents == null || cents <= 0) {
          throw FormatException('Bad price for $pName');
        }
        final existing = products
            .where((x) => sameName(x.name) == sameName(pName))
            .firstOrNull;
        if (existing == null) {
          onList.add(
            await saveProduct(
              name: pName,
              categoryId: categoryId,
              ivaRateId: iva0,
              variants: [VariantDraft(name: 'Pieza', priceCents: cents)],
              packSize: p['packSize'] as int?,
            ),
          );
          r.created++;
          continue;
        }
        onList.add(existing.id);
        final variants = await (_db.select(
          _db.catalogVariants,
        )..where((v) => v.productId.equals(existing.id))).get();
        final piece = variants
            .where((v) => sameName(v.name) == sameName('Pieza'))
            .firstOrNull;
        final others = variants.where((v) => v != piece && v.isActive);
        if (piece != null &&
            piece.priceCents == cents &&
            piece.isActive &&
            existing.isActive &&
            (others.isEmpty || !hideOthers)) {
          r.same++;
          continue;
        }
        if (piece == null && !hideOthers) {
          // Flavors or sizes of its own: left as they are.
          r.same++;
          continue;
        }
        if (piece != null) {
          await (_db.update(
            _db.catalogVariants,
          )..where((v) => v.id.equals(piece.id))).write(
            CatalogVariantsCompanion(
              priceCents: Value(cents),
              isActive: const Value(true),
            ),
          );
        } else {
          await _db
              .into(_db.catalogVariants)
              .insert(
                CatalogVariantsCompanion.insert(
                  id: _uuid.v7(),
                  productId: existing.id,
                  name: 'Pieza',
                  priceCents: cents,
                  sortOrder: 0,
                  isActive: true,
                ),
              );
        }
        if (hideOthers) {
          for (final o in others) {
            await (_db.update(_db.catalogVariants)
                  ..where((v) => v.id.equals(o.id)))
                .write(const CatalogVariantsCompanion(isActive: Value(false)));
          }
        }
        await setProductActive(existing.id, true);
        r.updated++;
      }
    }
    if (hideOthers) {
      r.hidden =
          await (_db.update(_db.catalogProducts)
                ..where((p) => p.isActive.equals(true) & p.id.isNotIn(onList)))
              .write(const CatalogProductsCompanion(isActive: Value(false)));
    }
    return r;
  });

  /// A product with flavors: one variant each. Flavors that were products of
  /// their own ("was": "Concha vainilla") move onto it with their piece, so
  /// their sales stay; the emptied products are turned off.
  Future<String> _loadFlavors({
    required String categoryId,
    required String name,
    required List<Map<String, dynamic>> variants,
    required String ivaRateId,
    required PriceListResult result,
  }) async {
    Future<List<CatalogProduct>> inCategory() => (_db.select(
      _db.catalogProducts,
    )..where((p) => p.categoryId.equals(categoryId))).get();
    final products = await inCategory();
    CatalogProduct? byName(String n) =>
        products.where((x) => sameName(x.name) == sameName(n)).firstOrNull;
    final was = {
      for (final v in variants)
        v['name'] as String: v['was'] == null
            ? null
            : byName(v['was'] as String),
    };
    var target = byName(name);
    if (target != null &&
        !target.isActive &&
        was.values.any((x) => x?.isActive ?? false)) {
      target = null;
    }
    target ??= was.values.whereType<CatalogProduct>().firstOrNull;
    if (target == null) {
      result.created++;
      final id = await saveProduct(
        name: name,
        categoryId: categoryId,
        ivaRateId: ivaRateId,
        variants: [
          for (final v in variants)
            VariantDraft(
              name: (v['name'] as String).trim(),
              priceCents: priceCents(v['price'] as String)!,
            ),
        ],
      );
      await (_db.update(_db.catalogProducts)..where((x) => x.id.equals(id)))
          .write(const CatalogProductsCompanion(optionKind: Value('FLAVOR')));
      return id;
    }
    final targetId = target.id;
    Future<String> snapshot() async {
      final row = await (_db.select(
        _db.catalogProducts,
      )..where((x) => x.id.equals(targetId))).getSingle();
      final vs = await (_db.select(
        _db.catalogVariants,
      )..where((x) => x.productId.equals(targetId))).get();
      return [
        row.name,
        row.optionKind,
        row.isActive,
        for (final v in vs..sort((a, b) => a.id.compareTo(b.id)))
          '${v.id}${v.name}${v.priceCents}${v.sortOrder}${v.isActive}',
      ].join('|');
    }

    final before = await snapshot();
    await (_db.update(
      _db.catalogProducts,
    )..where((x) => x.id.equals(targetId))).write(
      CatalogProductsCompanion(
        name: Value(name),
        optionKind: const Value('FLAVOR'),
        isActive: const Value(true),
      ),
    );
    final kept = <String>{};
    for (final (i, v) in variants.indexed) {
      final vName = (v['name'] as String).trim();
      final cents = priceCents(v['price'] as String)!;
      final own = (await (_db.select(
        _db.catalogVariants,
      )..where((x) => x.productId.equals(targetId))).get());
      var pick = own
          .where(
            (x) => !kept.contains(x.id) && sameName(x.name) == sameName(vName),
          )
          .firstOrNull;
      final from = was[v['name']];
      if (pick == null && from != null) {
        final fromVariants =
            await (_db.select(_db.catalogVariants)..where(
                  (x) => x.productId.equals(from.id) & x.isActive.equals(true),
                ))
                .get();
        pick = fromVariants
            .where(
              (x) =>
                  !kept.contains(x.id) &&
                  (fromVariants.length == 1 ||
                      sameName(x.name) == sameName('Pieza')),
            )
            .firstOrNull;
        if (pick != null && from.id != targetId) {
          await setProductActive(from.id, fromVariants.length > 1);
        }
      }
      if (pick == null) {
        final id = _uuid.v7();
        await _db
            .into(_db.catalogVariants)
            .insert(
              CatalogVariantsCompanion.insert(
                id: id,
                productId: targetId,
                name: vName,
                priceCents: cents,
                sortOrder: i,
                isActive: true,
              ),
            );
        kept.add(id);
        continue;
      }
      await (_db.update(
        _db.catalogVariants,
      )..where((x) => x.id.equals(pick!.id))).write(
        CatalogVariantsCompanion(
          productId: Value(targetId),
          name: Value(vName),
          priceCents: Value(cents),
          sortOrder: Value(i),
          isActive: const Value(true),
        ),
      );
      kept.add(pick.id);
    }
    if (await snapshot() == before) {
      result.same++;
    } else {
      result.updated++;
    }
    return targetId;
  }

  Future<void> setProductActive(String id, bool active) =>
      (_db.update(_db.catalogProducts)..where((p) => p.id.equals(id))).write(
        CatalogProductsCompanion(isActive: Value(active)),
      );
}

final localCatalogRepositoryProvider = Provider<LocalCatalogRepository>(
  (ref) => LocalCatalogRepository(ref.watch(tillDatabaseProvider)),
);
