import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../data/local_catalog_repository.dart';

/// Opens the product form as a panel from the right (M27). Returns true when
/// at least one product was saved.
Future<bool?> showProductSheet(
  BuildContext context, {
  required AdminCatalog catalog,
  AdminProduct? product,
  String? categoryId,
}) => showGeneralDialog<bool>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.black38,
  transitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (_, _, _) => ProductEditDialog(
    catalog: catalog,
    product: product,
    categoryId: categoryId,
  ),
  transitionBuilder: (_, a, _, child) => SlideTransition(
    position: Tween(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
    child: child,
  ),
);

/// Add or edit a product: name, category, presentations with their prices,
/// taxes, and a preview of the card as Ventas shows it.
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

typedef _Row = (VariantDraft, TextEditingController, TextEditingController);

class _ProductEditDialogState extends ConsumerState<ProductEditDialog> {
  final _form = GlobalKey<FormState>();
  final _nameFocus = FocusNode();
  late final _name = TextEditingController(text: widget.product?.product.name);
  late String _categoryId =
      widget.product?.product.categoryId ??
      widget.categoryId ??
      widget.catalog.categories.first.id;
  late String _iva = widget.product?.product.ivaRateId ?? _defaultIva();
  late bool _ieps = widget.product?.product.iepsRateId != null;
  late bool _active = widget.product?.product.isActive ?? true;

  /// Pan frío bag, 4 pieces unless it already has another size.
  late bool _bag = widget.product?.product.packSize != null;
  late final int _bagSize = widget.product?.product.packSize ?? 4;
  final List<_Row> _rows = [];
  bool _saving = false;
  bool _savedAny = false;

  String _defaultIva() {
    final ivas = widget.catalog.taxes.where((t) => t.kind == 'IVA');
    return ivas.isEmpty ? 'iva-0' : ivas.first.id;
  }

  _Row _row(VariantDraft d) {
    final r = (
      d,
      TextEditingController(text: d.name),
      TextEditingController(
        text: d.priceCents == 0 && d.id == null
            ? ''
            : centsToInput(d.priceCents),
      ),
    );
    // The preview follows what is typed.
    r.$2.addListener(_changed);
    r.$3.addListener(_changed);
    return r;
  }

  void _changed() => setState(() {});

  void _fresh() {
    for (final v in widget.product?.variants ?? const <CatalogVariant>[]) {
      if (v.isActive) {
        _rows.add(
          _row(VariantDraft(id: v.id, name: v.name, priceCents: v.priceCents)),
        );
      }
    }
    if (_rows.isEmpty) _rows.add(_row(VariantDraft(name: 'Pieza')));
  }

  @override
  void initState() {
    super.initState();
    _name.addListener(_changed);
    _fresh();
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    for (final (_, a, b) in _rows) {
      a.dispose();
      b.dispose();
    }
    super.dispose();
  }

  void _suggest(String name) {
    setState(() {
      final empty = _rows.where((r) => r.$2.text.trim().isEmpty);
      if (empty.isNotEmpty) {
        empty.first.$2.text = name;
      } else if (_rows.length == 1 &&
          _rows.first.$2.text == 'Pieza' &&
          _rows.first.$3.text.trim().isEmpty) {
        _rows.first.$2.text = name;
      } else {
        _rows.add(_row(VariantDraft(name: name)));
      }
    });
  }

  Future<void> _save({bool next = false}) async {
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
          packSize: _bag ? _bagSize : null,
          variants: [
            for (final (d, name, price) in _rows)
              d
                ..name = name.text
                ..priceCents = parseCents(price.text) ?? 0,
          ],
        );
    if (!mounted) return;
    if (!next) {
      Navigator.pop(context, true);
      return;
    }
    // Same category and taxes; a clean name and presentations.
    setState(() {
      _savedAny = true;
      _saving = false;
      _name.clear();
      for (final (_, a, b) in _rows) {
        a.dispose();
        b.dispose();
      }
      _rows
        ..clear()
        ..add(_row(VariantDraft(name: 'Pieza')));
    });
    _nameFocus.requestFocus();
  }

  GridProduct _preview() {
    final prices = [for (final (_, _, p) in _rows) parseCents(p.text) ?? 0];
    return GridProduct(
      id: 'preview',
      categoryId: _categoryId,
      name: _name.text.trim().isEmpty ? '—' : _name.text.trim(),
      photoId: null,
      variants: [
        for (final (i, (_, n, _)) in _rows.indexed)
          GridVariant(
            id: 'v$i',
            name: n.text,
            sku: null,
            barcode: null,
            priceCents: prices[i],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isNew = widget.product == null;
    final ivas = [
      for (final t in widget.catalog.taxes)
        if (t.kind == 'IVA') t,
    ];
    final ieps = widget.catalog.taxes.where((t) => t.kind == 'IEPS');
    final color = {
      for (final c in widget.catalog.categories) c.id: c.color,
    }[_categoryId];
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        key: const Key('product-dialog'),
        color: AppColors.backgroundDeep,
        elevation: 16,
        child: SizedBox(
          width: width < 960 ? width : 920,
          height: double.infinity,
          child: Form(
            key: _form,
            child: Column(
              children: [
                _Header(
                  title: isNew ? l10n.ltProductAdd : l10n.ltProductEdit,
                  active: _active,
                  onActive: (v) => setState(() => _active = v),
                  onClose: () => Navigator.pop(context, _savedAny),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _fields(l10n, ivas, ieps.firstOrNull)),
                      if (wide)
                        _Preview(
                          product: _preview(),
                          color: color,
                          rows: [
                            for (final (_, n, p) in _rows)
                              (n.text, parseCents(p.text) ?? 0),
                          ],
                        ),
                    ],
                  ),
                ),
                _Footer(
                  saving: _saving,
                  onSave: () => _save(),
                  onSaveNext: isNew ? () => _save(next: true) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fields(
    AppLocalizations l10n,
    List<CatalogTaxRate> ivas,
    CatalogTaxRate? ieps,
  ) => ListView(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
    children: [
      _Label(l10n.ltProductName),
      TextFormField(
        key: const Key('product-name'),
        controller: _name,
        focusNode: _nameFocus,
        autofocus: widget.product == null,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        decoration: const InputDecoration(counterText: ''),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? l10n.ltRequired : null,
      ),
      const SizedBox(height: 18),
      _Label(l10n.ltCategory),
      Wrap(
        key: const Key('product-category'),
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in widget.catalog.categories)
            ChoiceChip(
              key: Key('product-category-${c.id}'),
              selected: c.id == _categoryId,
              showCheckmark: false,
              avatar: CircleAvatar(
                backgroundColor:
                    tillHexColor(c.color) ?? AppColors.surfaceHighlight,
              ),
              label: Text(c.name),
              labelPadding: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              onSelected: (_) => setState(() => _categoryId = c.id),
            ),
        ],
      ),
      const SizedBox(height: 18),
      _Label(l10n.ltPresentations, hint: l10n.ltPresentationsHint),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceHighlight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, (_, name, price)) in _rows.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: Key('variant-name-$i'),
                        controller: name,
                        style: const TextStyle(fontSize: 17),
                        decoration: InputDecoration(
                          labelText: l10n.ltPresentationName,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 160,
                      child: TextFormField(
                        key: Key('variant-price-$i'),
                        controller: price,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.ltPrice,
                          prefixText: r'$ ',
                        ),
                        validator: (v) {
                          final c = parseCents(v ?? '');
                          return c == null || c <= 0 ? l10n.ltPriceRule : null;
                        },
                      ),
                    ),
                    IconButton(
                      key: Key('variant-remove-$i'),
                      tooltip: l10n.ltStaffRemove,
                      padding: const EdgeInsets.all(12),
                      onPressed: _rows.length == 1
                          ? null
                          : () => setState(() {
                              final r = _rows.removeAt(i);
                              r.$2.dispose();
                              r.$3.dispose();
                            }),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('variant-add'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: AppColors.amberGlow,
                    foregroundColor: AppColors.primaryAmberHover,
                  ),
                  onPressed: () =>
                      setState(() => _rows.add(_row(VariantDraft()))),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.ltPresentationAdd),
                ),
                Text(
                  l10n.ltSuggestions,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
                for (final s in [
                  l10n.ltSugSmall,
                  l10n.ltSugLarge,
                  l10n.ltSugSlice,
                ])
                  ActionChip(
                    key: Key('variant-suggest-$s'),
                    label: Text(s),
                    onPressed: () => _suggest(s),
                  ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Label(l10n.ltTax),
                SegmentedButton<String>(
                  key: const Key('product-iva'),
                  showSelectedIcon: false,
                  style: _segStyle,
                  segments: [
                    for (final t in ivas)
                      ButtonSegment(value: t.id, label: Text(t.name)),
                  ],
                  selected: {if (ivas.any((t) => t.id == _iva)) _iva},
                  emptySelectionAllowed: true,
                  onSelectionChanged: (s) {
                    if (s.isNotEmpty) setState(() => _iva = s.first);
                  },
                ),
                const SizedBox(height: 6),
                _Hint(l10n.ltIvaHint),
              ],
            ),
          ),
          if (ieps != null) ...[
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Label(l10n.ltIepsTitle),
                  SegmentedButton<bool>(
                    key: const Key('product-ieps'),
                    showSelectedIcon: false,
                    style: _segStyle,
                    segments: [
                      ButtonSegment(value: false, label: Text(l10n.ltIepsNo)),
                      ButtonSegment(value: true, label: Text(ieps.name)),
                    ],
                    selected: {_ieps},
                    onSelectionChanged: (s) => setState(() => _ieps = s.first),
                  ),
                  const SizedBox(height: 6),
                  _Hint(l10n.ltIepsHint),
                ],
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.catalogBagOn),
                const SizedBox(height: 4),
                _Hint(l10n.ltBagHint(_bagSize)),
              ],
            ),
          ),
          Switch(
            key: const Key('product-bag'),
            value: _bag,
            onChanged: (v) => setState(() => _bag = v),
          ),
        ],
      ),
    ],
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.hint});

  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: AppColors.textMuted,
          ),
        ),
        if (hint != null) _Hint(hint!),
      ],
    ),
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.active,
    required this.onActive,
    required this.onClose,
  });

  final String title;
  final bool active;
  final ValueChanged<bool> onActive;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.surfaceHighlight)),
      ),
      child: Row(
        children: [
          IconButton.outlined(
            key: const Key('product-close'),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: onClose,
            icon: const Icon(Icons.close),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            l10n.ltShowInSales,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 10),
          Switch(
            key: const Key('product-active'),
            value: active,
            onChanged: onActive,
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.saving,
    required this.onSave,
    required this.onSaveNext,
  });

  final bool saving;
  final VoidCallback onSave;
  final VoidCallback? onSaveNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.surfaceHighlight)),
      ),
      child: Row(
        children: [
          Expanded(child: _Hint(l10n.ltPriceLater)),
          if (onSaveNext != null) ...[
            OutlinedButton(
              key: const Key('product-save-next'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: saving ? null : onSaveNext,
              child: Text(l10n.ltSaveNext),
            ),
            const SizedBox(width: 10),
          ],
          FilledButton(
            key: const Key('product-save'),
            style: FilledButton.styleFrom(minimumSize: const Size(140, 52)),
            onPressed: saving ? null : onSave,
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }
}

/// How the card will look in Ventas, and the choices a tap offers.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.product,
    required this.color,
    required this.rows,
  });

  final GridProduct product;
  final String? color;
  final List<(String, int)> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: 300,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(left: BorderSide(color: AppColors.surfaceHighlight)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Label(l10n.ltPreview),
            Center(
              child: SizedBox(
                width: 190,
                height: 220,
                child: IgnorePointer(
                  child: ProductTile(
                    product: product,
                    color: color,
                    showPhoto: true,
                  ),
                ),
              ),
            ),
            if (rows.length > 1) ...[
              const SizedBox(height: 18),
              _Label(l10n.ltPreviewTap),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.surfaceHighlight),
                ),
                child: Column(
                  children: [
                    for (final (i, (n, c)) in rows.indexed)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: i == 0
                            ? null
                            : const BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: AppColors.surfaceElevated,
                                  ),
                                ),
                              ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(n, overflow: TextOverflow.ellipsis),
                            ),
                            Text(
                              formatCents(c),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            _Hint(rows.length > 1 ? l10n.ltPreviewHint : l10n.ltPreviewOne),
          ],
        ),
      ),
    );
  }
}

final _segStyle = SegmentedButton.styleFrom(
  minimumSize: const Size(0, 48),
  selectedBackgroundColor: AppColors.amberGlow,
  selectedForegroundColor: AppColors.primaryAmberHover,
  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
);
