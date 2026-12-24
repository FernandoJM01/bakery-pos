import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../data/local_catalog_repository.dart';
import 'admin_widgets.dart';
import 'product_sheet.dart';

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
    final saved = await showProductSheet(
      context,
      catalog: catalog,
      product: p,
      categoryId: _categoryId,
    );
    if (saved == true) _reload();
  }

  /// The bakery's price list, shipped with the app (M28).
  static const priceListAsset = 'assets/catalog/precios-cliente.json';

  Future<void> _loadPriceList() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final Map<String, dynamic> list;
    try {
      list = jsonDecode(
        await rootBundle.loadString(priceListAsset),
      ) as Map<String, dynamic>;
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.ltPriceListError)));
      return;
    }
    final count = (list['categories'] as List).fold<int>(
      0,
      (a, c) => a + ((c as Map)['products'] as List).length,
    );
    if (!mounted) return;
    final hide = await showDialog<bool>(
      context: context,
      builder: (_) => _PriceListDialog(count: count),
    );
    if (hide == null) return;
    try {
      final r = await ref
          .read(localCatalogRepositoryProvider)
          .loadPriceList(list, hideOthers: hide);
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.ltPriceListDone(r.created, r.updated, r.hidden)),
        ),
      );
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.ltPriceListError)));
    }
    _reload();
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
            TextButton.icon(
              key: const Key('price-list-load'),
              onPressed: _loadPriceList,
              icon: const Icon(Icons.playlist_add),
              label: Text(l10n.ltPriceList),
            ),
            const SizedBox(width: 8),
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

/// Asks before loading the price list; pops whether to hide the rest.
class _PriceListDialog extends StatefulWidget {
  const _PriceListDialog({required this.count});
  final int count;

  @override
  State<_PriceListDialog> createState() => _PriceListDialogState();
}

class _PriceListDialogState extends State<_PriceListDialog> {
  bool _hide = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      key: const Key('price-list-dialog'),
      title: Text(l10n.ltPriceList),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.ltPriceListBody(widget.count)),
            const SizedBox(height: 12),
            CheckboxListTile(
              key: const Key('price-list-hide'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _hide,
              onChanged: (v) => setState(() => _hide = v ?? false),
              title: Text(l10n.ltPriceListHide),
              subtitle: Text(l10n.ltPriceListHideHint),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('price-list-confirm'),
          onPressed: () => Navigator.of(context).pop(_hide),
          child: Text(l10n.ltPriceListLoad),
        ),
      ],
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
