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

  Future<void> setProductActive(String id, bool active) =>
      (_db.update(_db.catalogProducts)..where((p) => p.id.equals(id))).write(
        CatalogProductsCompanion(isActive: Value(active)),
      );
}

final localCatalogRepositoryProvider = Provider<LocalCatalogRepository>(
  (ref) => LocalCatalogRepository(ref.watch(tillDatabaseProvider)),
);
