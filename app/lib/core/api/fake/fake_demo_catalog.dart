import 'fake_api_interceptor.dart';

/// One product of the demo bakery: its photo file in the browser demo
/// (`demo-photos/<photo>.jpg`), and its variants with made-up prices.
typedef DemoProduct = ({
  String name,
  String category,
  String photo,
  String? optionKind,
  List<(String, int)> variants,
});

/// A made-up bakery for the demo build (`USE_FAKE_API`): generic Mexican
/// breads with round prices, not any client's price list.
const demoCategories = <(String, String)>[
  ('Pan dulce', '#C2410C'),
  ('Salado', '#B45309'),
  ('Pays y pasteles', '#BE185D'),
];

const demoProducts = <DemoProduct>[
  (
    name: 'Concha',
    category: 'Pan dulce',
    photo: 'concha-vainilla',
    optionKind: 'FLAVOR',
    variants: [('Vainilla', 1200), ('Chocolate', 1200)],
  ),
  (
    name: 'Cuerno',
    category: 'Pan dulce',
    photo: 'cuerno',
    optionKind: null,
    variants: [('Pieza', 1400)],
  ),
  (
    name: 'Oreja',
    category: 'Pan dulce',
    photo: 'oreja',
    optionKind: null,
    variants: [('Pieza', 1300)],
  ),
  (
    name: 'Dona',
    category: 'Pan dulce',
    photo: 'dona',
    optionKind: null,
    variants: [('Pieza', 1400)],
  ),
  (
    name: 'Polvorón',
    category: 'Pan dulce',
    photo: 'polvoron',
    optionKind: null,
    variants: [('Pieza', 1000)],
  ),
  (
    name: 'Mantecada',
    category: 'Pan dulce',
    photo: 'mantecada-vainilla',
    optionKind: null,
    variants: [('Pieza', 1200)],
  ),
  (
    name: 'Beso',
    category: 'Pan dulce',
    photo: 'beso',
    optionKind: null,
    variants: [('Pieza', 1500)],
  ),
  (
    name: 'Trenza de nuez',
    category: 'Pan dulce',
    photo: 'trenza-de-nuez',
    optionKind: null,
    variants: [('Pieza', 2200)],
  ),
  (
    name: 'Muffin',
    category: 'Pan dulce',
    photo: 'muffin-chocolate',
    optionKind: 'FLAVOR',
    variants: [('Chocolate', 1800), ('Vainilla', 1800)],
  ),
  (
    name: 'Tortuga',
    category: 'Pan dulce',
    photo: 'tortuga-chocolate',
    optionKind: null,
    variants: [('Pieza', 1300)],
  ),
  (
    name: 'Trébol',
    category: 'Pan dulce',
    photo: 'trebol',
    optionKind: null,
    variants: [('Pieza', 1100)],
  ),
  (
    name: 'Magdalena',
    category: 'Pan dulce',
    photo: 'magdalena',
    optionKind: null,
    variants: [('Pieza', 1200)],
  ),
  (
    name: 'Rebanada',
    category: 'Pan dulce',
    photo: 'rebanada',
    optionKind: null,
    variants: [('Pieza', 1200)],
  ),
  (
    name: 'Moño',
    category: 'Pan dulce',
    photo: 'mono',
    optionKind: null,
    variants: [('Pieza', 1300)],
  ),
  (
    name: 'Bisquet',
    category: 'Salado',
    photo: 'bisquets',
    optionKind: null,
    variants: [('Pieza', 1500)],
  ),
  (
    name: 'Pan integral',
    category: 'Salado',
    photo: 'integral',
    optionKind: null,
    variants: [('Pieza', 1100)],
  ),
  (
    name: 'Empanada de guisado',
    category: 'Salado',
    photo: 'empanada-de-guisado',
    optionKind: null,
    variants: [('Pieza', 2500)],
  ),
  (
    name: 'Rollito de jamón',
    category: 'Salado',
    photo: 'rollito-de-jamon',
    optionKind: null,
    variants: [('Pieza', 2200)],
  ),
  (
    name: 'Cuerno de ajonjolí',
    category: 'Salado',
    photo: 'cuerno-ajonjoli',
    optionKind: null,
    variants: [('Pieza', 1500)],
  ),
  (
    name: 'Hojaldra',
    category: 'Salado',
    photo: 'hojaldra',
    optionKind: null,
    variants: [('Pieza', 1400)],
  ),
  (
    name: 'Pay de queso',
    category: 'Pays y pasteles',
    photo: 'pay-de-queso',
    optionKind: 'PRESENTATION',
    variants: [('Rebanada', 3500), ('Entero', 28000)],
  ),
  (
    name: 'Pay de elote',
    category: 'Pays y pasteles',
    photo: 'pay-de-elote',
    optionKind: 'PRESENTATION',
    variants: [('Rebanada', 3200), ('Entero', 26000)],
  ),
  (
    name: 'Mil hojas',
    category: 'Pays y pasteles',
    photo: 'mil-hojas',
    optionKind: null,
    variants: [('Pieza', 3800)],
  ),
  (
    name: 'Tarta de fruta',
    category: 'Pays y pasteles',
    photo: 'tarta',
    optionKind: null,
    variants: [('Pieza', 4500)],
  ),
];

/// The photo id of demo product [index]: a fixed id, so the browser demo
/// can map it to its file.
String demoPhotoId(int index) =>
    '0192e2b0-0700-7000-8000-${(index + 1).toString().padLeft(12, '0')}';

/// Photo id → file name, for the browser demo's photo cache.
final Map<String, String> demoPhotoFiles = {
  for (var i = 0; i < demoProducts.length; i++)
    demoPhotoId(i): demoProducts[i].photo,
};

extension FakeDemoCatalog on FakeApiInterceptor {
  /// A made-up business for the demo ticket (same as the Light demo).
  void seedDemoBusiness() {
    receiptSettings = {
      ...receiptSettings,
      'tradeName': 'Panadería La Espiga',
      'address': 'Av. Juárez 100, Centro',
      'footer': 'Conserve su ticket para cualquier aclaración',
      'updatedAt': '2026-12-01T00:00:00.000Z',
    };
  }

  /// Horno on in the demo branch, with two made-up dish fees.
  void seedDemoOven() {
    final c = catalog;
    if (c.ovenRules.isNotEmpty) return;
    final iva16 = c.taxRates.firstWhere((t) => t['name'] == 'IVA 16%')['id'];
    for (final (i, (name, base, perKg)) in const [
      ('Charola de pierna', 6000, 2000),
      ('Pavo', 8000, 2500),
    ].indexed) {
      c.handle('POST', '/v1/oven/fees', const {}, {
        'name': name,
        'baseCents': base,
        'perKgCents': perKg,
        'ivaRateId': iva16,
        'sortOrder': i,
      });
    }
    c.ovenEnabled = true;
  }

  /// Fills the fake catalog with [demoProducts], through the same routes
  /// the back office uses.
  void seedDemoCatalog() {
    final c = catalog;
    if (c.products.isNotEmpty) return;
    final iva0 = c.taxRates.firstWhere((t) => t['name'] == 'IVA 0%')['id'];
    final categoryIds = <String, String>{};
    for (final (i, (name, color)) in demoCategories.indexed) {
      final reply = c.handle('POST', '/v1/categories', const {}, {
        'name': name,
        'color': color,
        'sortOrder': i,
      });
      categoryIds[name] = (reply!.body as Map)['id'] as String;
    }
    for (final (i, p) in demoProducts.indexed) {
      c.handle('POST', '/v1/products', const {}, {
        'categoryId': categoryIds[p.category],
        'name': p.name,
        'unit': 'PIECE',
        'photoId': demoPhotoId(i),
        'optionKind': p.optionKind,
        'ivaRateId': iva0,
        'sortOrder': i,
        'variants': [
          for (final (j, (name, cents)) in p.variants.indexed)
            {'name': name, 'priceCents': cents, 'sortOrder': j},
        ],
      });
    }
  }
}
