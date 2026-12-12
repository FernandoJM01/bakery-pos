import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../data/local_catalog_repository.dart';
import 'admin_widgets.dart';

/// Productos on a Light tablet (M27): categories, products, presentations
/// and prices.
class LocalProductsTab extends ConsumerStatefulWidget {
  const LocalProductsTab({super.key});

  @override
  ConsumerState<LocalProductsTab> createState() => _LocalProductsTabState();
}

class _LocalProductsTabState extends ConsumerState<LocalProductsTab> {
  AdminCatalog? _catalog;
  String? _categoryId;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final c = await ref.read(localCatalogRepositoryProvider).load();
    ref.invalidate(tillCatalogProvider);
    if (mounted) setState(() => _catalog = c);
  }

  Future<void> _editCategory([CatalogCategory? c]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _CategoryDialog(category: c),
    );
    if (saved == true) _reload();
  }

  Future<void> _editProduct([AdminProduct? p]) async {
    final catalog = _catalog!;
    if (catalog.categories.isEmpty) {
      await _editCategory();
      return;
    }
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ProductEditDialog(
        catalog: catalog,
        product: p,
        categoryId: _categoryId,
      ),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = _catalog;
    if (c == null) return const Center(child: CircularProgressIndicator());
    final names = {for (final k in c.categories) k.id: k.name};
    final q = foldForSearch(_query.trim());
    final shown = [
      for (final p in c.products)
        if ((_categoryId == null || p.product.categoryId == _categoryId) &&
            (q.isEmpty || foldForSearch(p.product.name).contains(q)))
          p,
    ];
    return ListView(
      key: const Key('admin-products'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Row(
          children: [
            SizedBox(
              width: 260,
              child: TextField(
                key: const Key('products-search'),
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.prodSearch,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const Spacer(),
            OutlinedButton.icon(
              key: const Key('category-add'),
              onPressed: () => _editCategory(),
              icon: const Icon(Icons.create_new_folder_outlined),
              label: Text(l10n.ltCategoryAdd),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              key: const Key('product-add'),
              onPressed: () => _editProduct(),
              icon: const Icon(Icons.add),
              label: Text(l10n.ltProductAdd),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              key: const Key('products-cat-all'),
              label: Text(l10n.gridAll),
              selected: _categoryId == null,
              onSelected: (_) => setState(() => _categoryId = null),
            ),
            for (final k in c.categories)
              GestureDetector(
                onLongPress: () => _editCategory(k),
                child: ChoiceChip(
                  key: Key('products-cat-${k.id}'),
                  avatar: CircleAvatar(
                    backgroundColor: tillHexColor(k.color),
                    radius: 7,
                  ),
                  label: Text(k.isActive ? k.name : l10n.ltHiddenName(k.name)),
                  selected: _categoryId == k.id,
                  onSelected: (_) => setState(() => _categoryId = k.id),
                ),
              ),
            if (_categoryId != null)
              TextButton.icon(
                key: const Key('category-edit'),
                onPressed: () => _editCategory(
                  c.categories.firstWhere((k) => k.id == _categoryId),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(l10n.ltCategoryEdit),
              ),
          ],
        ),
        const SizedBox(height: 12),
        AdminPanel(
          title: l10n.ltProductCount(shown.length),
          padding: EdgeInsets.zero,
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    c.products.isEmpty ? l10n.ltNoProducts : l10n.gridNoMatches,
                    key: const Key('products-empty'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                )
              : Column(
                  children: [
                    for (final p in shown)
                      _ProductRow(
                        key: Key('product-${p.product.id}'),
                        item: p,
                        category: names[p.product.categoryId] ?? '',
                        onTap: () => _editProduct(p),
                        onActive: (v) async {
                          await ref
                              .read(localCatalogRepositoryProvider)
                              .setProductActive(p.product.id, v);
                          _reload();
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    super.key,
    required this.item,
    required this.category,
    required this.onTap,
    required this.onActive,
  });

  final AdminProduct item;
  final String category;
  final VoidCallback onTap;
  final ValueChanged<bool> onActive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final p = item.product;
    final variants = [
      for (final v in item.variants)
        if (v.isActive) v,
    ];
    final prices = variants.length == 1
        ? formatCents(variants.single.priceCents)
        : variants
              .map((v) => [v.name, formatCents(v.priceCents)].join(' '))
              .join(' · ');
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.surfaceElevated)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.isActive ? null : AppColors.textMuted,
                    ),
                  ),
                  Text(
                    category,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Text(
                prices,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Tooltip(
              message: p.isActive ? l10n.ltOnSale : l10n.ltHidden,
              child: Switch(
                key: Key('product-active-${p.id}'),
                value: p.isActive,
                onChanged: onActive,
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _CategoryDialog extends ConsumerStatefulWidget {
  const _CategoryDialog({this.category});
  final CatalogCategory? category;

  @override
  ConsumerState<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<_CategoryDialog> {
  late final _name = TextEditingController(text: widget.category?.name);
  late String? _color = widget.category?.color ?? categoryColors.first;
  late bool _active = widget.category?.isActive ?? true;
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      key: const Key('category-dialog'),
      title: Text(
        widget.category == null ? l10n.ltCategoryAdd : l10n.ltCategoryEdit,
      ),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('category-name'),
                controller: _name,
                maxLength: 30,
                decoration: InputDecoration(labelText: l10n.ltCategoryName),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l10n.ltRequired : null,
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in categoryColors)
                    InkWell(
                      key: Key('category-color-$c'),
                      onTap: () => setState(() => _color = c),
                      customBorder: const CircleBorder(),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: tillHexColor(c),
                        child: _color == c
                            ? const Icon(Icons.check, size: 18)
                            : null,
                      ),
                    ),
                ],
              ),
              if (widget.category != null)
                SwitchListTile(
                  key: const Key('category-active'),
                  contentPadding: EdgeInsets.zero,
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                  title: Text(l10n.ltShowInSales),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('category-save'),
          onPressed: () async {
            if (!_form.currentState!.validate()) return;
            await ref
                .read(localCatalogRepositoryProvider)
                .saveCategory(
                  id: widget.category?.id,
                  name: _name.text,
                  color: _color,
                  active: _active,
                );
            if (context.mounted) Navigator.pop(context, true);
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

/// Add or edit a product: name, category, tax and its presentations.
class ProductEditDialog extends ConsumerStatefulWidget {
  const ProductEditDialog({
    super.key,
    required this.catalog,
    this.product,
    this.categoryId,
  });

  final AdminCatalog catalog;
  final AdminProduct? product;
  final String? categoryId;

  @override
  ConsumerState<ProductEditDialog> createState() => _ProductEditDialogState();
}

class _ProductEditDialogState extends ConsumerState<ProductEditDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.product.name);
  late String _categoryId =
      widget.product?.product.categoryId ??
      widget.categoryId ??
      widget.catalog.categories.first.id;
  late String _iva = widget.product?.product.ivaRateId ?? _defaultIva();
  late bool _ieps = widget.product?.product.iepsRateId != null;
  late bool _active = widget.product?.product.isActive ?? true;
  late final List<(VariantDraft, TextEditingController, TextEditingController)>
  _rows = [
    for (final v in widget.product?.variants ?? const <CatalogVariant>[])
      if (v.isActive)
        _row(VariantDraft(id: v.id, name: v.name, priceCents: v.priceCents)),
  ];
  bool _saving = false;

  String _defaultIva() {
    final ivas = widget.catalog.taxes.where((t) => t.kind == 'IVA');
    return ivas.isEmpty ? 'iva-0' : ivas.first.id;
  }

  (VariantDraft, TextEditingController, TextEditingController) _row(
    VariantDraft d,
  ) => (
    d,
    TextEditingController(text: d.name),
    TextEditingController(
      text: d.priceCents == 0 && d.id == null ? '' : centsToInput(d.priceCents),
    ),
  );

  @override
  void initState() {
    super.initState();
    if (_rows.isEmpty) _rows.add(_row(VariantDraft(name: 'Pieza')));
  }

  @override
  void dispose() {
    _name.dispose();
    for (final (_, a, b) in _rows) {
      a.dispose();
      b.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final ieps = widget.catalog.taxes.where((t) => t.kind == 'IEPS');
    await ref
        .read(localCatalogRepositoryProvider)
        .saveProduct(
          id: widget.product?.product.id,
          name: _name.text,
          categoryId: _categoryId,
          ivaRateId: _iva,
          iepsRateId: _ieps && ieps.isNotEmpty ? ieps.first.id : null,
          active: _active,
          variants: [
            for (final (d, name, price) in _rows)
              d
                ..name = name.text
                ..priceCents = parseCents(price.text) ?? 0,
          ],
        );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ivas = [
      for (final t in widget.catalog.taxes)
        if (t.kind == 'IVA') t,
    ];
    final hasIeps = widget.catalog.taxes.any((t) => t.kind == 'IEPS');
    return AlertDialog(
      key: const Key('product-dialog'),
      title: Text(
        widget.product == null ? l10n.ltProductAdd : l10n.ltProductEdit,
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('product-name'),
                  controller: _name,
                  maxLength: 40,
                  decoration: InputDecoration(labelText: l10n.ltProductName),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? l10n.ltRequired : null,
                ),
                DropdownButtonFormField<String>(
                  key: const Key('product-category'),
                  initialValue: _categoryId,
                  decoration: InputDecoration(labelText: l10n.ltCategory),
                  items: [
                    for (final c in widget.catalog.categories)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: const Key('product-iva'),
                        initialValue: ivas.any((t) => t.id == _iva)
                            ? _iva
                            : null,
                        decoration: InputDecoration(labelText: l10n.ltTax),
                        items: [
                          for (final t in ivas)
                            DropdownMenuItem(value: t.id, child: Text(t.name)),
                        ],
                        onChanged: (v) => setState(() => _iva = v!),
                      ),
                    ),
                    if (hasIeps) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: CheckboxListTile(
                          key: const Key('product-ieps'),
                          contentPadding: EdgeInsets.zero,
                          value: _ieps,
                          onChanged: (v) => setState(() => _ieps = v!),
                          title: Text(l10n.ltIeps),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.ltPresentations,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  l10n.ltPresentationsHint,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                for (final (i, (_, name, price)) in _rows.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            key: Key('variant-name-$i'),
                            controller: name,
                            decoration: InputDecoration(
                              labelText: l10n.ltPresentationName,
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            key: Key('variant-price-$i'),
                            controller: price,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.ltPrice,
                              prefixText: r'$ ',
                              isDense: true,
                            ),
                            validator: (v) {
                              final c = parseCents(v ?? '');
                              return c == null || c <= 0
                                  ? l10n.ltPriceRule
                                  : null;
                            },
                          ),
                        ),
                        IconButton(
                          key: Key('variant-remove-$i'),
                          tooltip: l10n.ltStaffRemove,
                          onPressed: _rows.length == 1
                              ? null
                              : () => setState(() => _rows.removeAt(i)),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const Key('variant-add'),
                    onPressed: () =>
                        setState(() => _rows.add(_row(VariantDraft()))),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.ltPresentationAdd),
                  ),
                ),
                SwitchListTile(
                  key: const Key('product-active'),
                  contentPadding: EdgeInsets.zero,
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                  title: Text(l10n.ltShowInSales),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('product-save'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
