import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/catalog_writes.dart';
import 'package:bakery_pos/core/api/generated/models/branch.dart';
import 'package:bakery_pos/core/api/generated/models/branch_price_set.dart';
import 'package:bakery_pos/core/api/generated/models/product.dart';
import 'package:bakery_pos/core/api/generated/models/product_create.dart';
import 'package:bakery_pos/core/api/generated/models/product_option_kind.dart';
import 'package:bakery_pos/core/api/generated/models/product_unit.dart';
import 'package:bakery_pos/core/api/generated/models/production_unit_input.dart';
import 'package:bakery_pos/core/api/generated/models/tax_kind.dart';
import 'package:bakery_pos/core/api/generated/models/tax_rate.dart';
import 'package:bakery_pos/core/api/generated/models/variant.dart';
import 'package:bakery_pos/core/api/generated/models/variant_create.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/money/tax_split.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/features/catalog/data/catalog_admin_service.dart';
import 'package:bakery_pos/features/catalog/presentation/catalog_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One editable variant row. [original] is null for a new row.
class _VariantRow {
  _VariantRow([this.original])
    : name = TextEditingController(text: original?.name),
      price = TextEditingController(
        text: original == null ? '' : centsToInput(original.priceCents),
      ),
      sku = TextEditingController(text: original?.sku),
      barcode = TextEditingController(text: original?.barcode),
      cost = TextEditingController(
        text: original?.costCents == null
            ? ''
            : centsToInput(original!.costCents!),
      ),
      tray = TextEditingController(text: original?.unitsPerTray?.toString()),
      photoId = original?.photoId;

  final Variant? original;

  /// Own picture: the saved one, or [picked] to upload on save.
  String? photoId;
  PickedPhoto? picked;
  final TextEditingController name;
  final TextEditingController price;
  final TextEditingController sku;
  final TextEditingController barcode;
  final TextEditingController cost;
  final TextEditingController tray;
  final branchPrices = <String, TextEditingController>{};

  TextEditingController branchPrice(String branchId) =>
      branchPrices.putIfAbsent(branchId, () {
        final bp = original?.branchPrices
            .where((b) => b.branchId == branchId)
            .firstOrNull;
        return TextEditingController(
          text: bp == null ? '' : centsToInput(bp.priceCents),
        );
      });

  void dispose() {
    for (final c in [
      name,
      price,
      sku,
      barcode,
      cost,
      tray,
      ...branchPrices.values,
    ]) {
      c.dispose();
    }
  }
}

String? _blankToNull(String s) => s.trim().isEmpty ? null : s.trim();

/// Create or edit a product with its variants, photo, taxes, day-old rule and
/// branch prices, all in one dialog (M2 brief 4.1).
/// One way the bakers count this product when it comes out (M20).
class _BakeUnitRow {
  _BakeUnitRow({String name = '', int? pieces, this.isDefault = false})
    : name = TextEditingController(text: name),
      pieces = TextEditingController(text: pieces?.toString() ?? '');

  final TextEditingController name;
  final TextEditingController pieces;
  bool isDefault;

  void dispose() {
    name.dispose();
    pieces.dispose();
  }
}

class ProductFormDialog extends ConsumerStatefulWidget {
  const ProductFormDialog({super.key, this.product});

  final Product? product;

  @override
  ConsumerState<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends ConsumerState<ProductFormDialog> {
  final _form = GlobalKey<FormState>();
  late final Product? _p = widget.product;
  late final _name = TextEditingController(text: _p?.name);
  late final _description = TextEditingController(text: _p?.description);
  late final _discountDays = TextEditingController(
    text: _p?.dayOldDiscountAfterDays?.toString(),
  );
  late final _discountPercent = TextEditingController(
    text: _p?.dayOldDiscountBp == null
        ? ''
        : formatBasisPoints(_p!.dayOldDiscountBp!),
  );
  late final _wasteDays = TextEditingController(
    text: _p?.dayOldWasteAfterDays?.toString(),
  );

  /// Pan frío bag: on, and how many day-old pieces go in one.
  late bool _bag = _p?.packSize != null;
  late final _packSize = TextEditingController(
    text: (_p?.packSize ?? 4).toString(),
  );
  late String? _categoryId = _p?.categoryId;
  late ProductUnit _unit = _p?.unit ?? ProductUnit.piece;
  late String? _ivaId = _p?.ivaRateId;
  late String? _iepsId = _p?.iepsRateId;
  late bool _active = _p?.isActive ?? true;
  late String? _photoId = _p?.photoId;
  late ProductOptionKind? _optionKind =
      _p?.optionKind == ProductOptionKind.$unknown ? null : _p?.optionKind;
  PickedPhoto? _picked;
  late final List<_VariantRow> _rows = _p == null
      ? [_VariantRow()]
      : [
          for (final v in _p.variants)
            if (v.isActive) _VariantRow(v),
        ];
  final _removed = <Variant>[];
  late final List<_BakeUnitRow> _bakeUnits = [
    for (final u in _p?.productionUnits ?? const [])
      _BakeUnitRow(name: u.name, pieces: u.pieces, isDefault: u.isDefault),
  ];
  bool _unitsToCategory = false;
  String? _error;
  bool _saving = false;
  bool _dirty = false;

  /// Rows whose details (barcode, tray, branch prices) are open. New rows
  /// start open, since they need filling in.
  late final _open = <_VariantRow>{
    for (final r in _rows)
      if (r.original == null) r,
  };

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _discountDays,
      _discountPercent,
      _wasteDays,
    ]) {
      c.dispose();
    }
    for (final r in _rows) {
      r.dispose();
    }
    for (final u in _bakeUnits) {
      u.dispose();
    }
    super.dispose();
  }

  /// The units to send, or null when one is wrong: a name, 2 to 1000
  /// pieces, not "pieza" (always there) and no name twice. Blank rows are
  /// left out.
  List<ProductionUnitInput>? _unitsInput() {
    final out = <ProductionUnitInput>[];
    final seen = <String>{};
    for (final u in _bakeUnits) {
      final name = u.name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
      final pieces = int.tryParse(u.pieces.text.trim());
      if (name.isEmpty && u.pieces.text.trim().isEmpty) continue;
      final key = name.toLowerCase();
      if (name.isEmpty ||
          pieces == null ||
          pieces < 2 ||
          pieces > 1000 ||
          key == 'pieza' ||
          key == 'piezas' ||
          !seen.add(key)) {
        return null;
      }
      out.add(
        ProductionUnitInput(name: name, pieces: pieces, isDefault: u.isDefault),
      );
    }
    if (out.isNotEmpty && !out.any((u) => u.isDefault == true)) {
      final first = out.first;
      out[0] = ProductionUnitInput(
        name: first.name,
        pieces: first.pieces,
        isDefault: true,
      );
    }
    return out;
  }

  int? _int(TextEditingController c) =>
      c.text.trim().isEmpty ? null : int.tryParse(c.text.trim());

  /// Day-old rule as the contract wants it, or a message for the form.
  ({int? days, int? bp, int? waste, String? error}) _dayOld(
    AppLocalizations l10n,
  ) {
    final days = _int(_discountDays);
    final bp = _discountPercent.text.trim().isEmpty
        ? null
        : parsePercentBp(_discountPercent.text);
    final waste = _int(_wasteDays);
    String? error;
    if ((days == null) != (bp == null)) error = l10n.catalogDayOldPair;
    if (days != null && waste != null && waste <= days) {
      error = l10n.catalogDayOldWasteAfter;
    }
    return (days: days, bp: bp, waste: waste, error: error);
  }

  String _conflictMessage(AppLocalizations l10n, Object e) {
    if (apiErrorCode(e) != 'CONFLICT') return commonAdminError(l10n, e);
    final data = e is DioException ? e.response?.data : null;
    final field = data is Map && data['details'] is Map
        ? (data['details'] as Map)['field']
        : null;
    return switch (field) {
      'sku' => l10n.catalogSkuInUse,
      'barcode' => l10n.catalogBarcodeInUse,
      _ => l10n.catalogNeedsActiveVariant,
    };
  }

  Future<void> _pickPhoto() async {
    final photo = await ref.read(photoPickerProvider)();
    if (photo != null) {
      setState(() {
        _picked = photo;
        _dirty = true;
      });
    }
  }

  Future<void> _save(List<Branch> branches) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (_rows.isEmpty) return setState(() => _error = l10n.catalogNeedsVariant);
    final dayOld = _dayOld(l10n);
    if (dayOld.error != null) return setState(() => _error = dayOld.error);
    final units = _unitsInput();
    if (units == null) return setState(() => _error = l10n.catalogUnitsInvalid);
    final packSize = _bag ? _int(_packSize) : null;
    if (_bag && (packSize == null || packSize < 2 || packSize > 50)) {
      return setState(() => _error = l10n.catalogBagInvalid);
    }

    setState(() => _saving = true);
    final api = ref.read(restClientProvider).catalog;
    final writes = ref.read(catalogWritesProvider);
    try {
      var photoId = _photoId;
      if (_picked != null) {
        try {
          photoId = (await writes.uploadPhoto(
            _picked!.bytes,
            _picked!.name,
          )).id;
        } catch (_) {
          setState(() {
            _saving = false;
            _error = l10n.catalogPhotoUploadFailed;
          });
          return;
        }
      }
      // Variant photos go up first; a failed one stops before any change.
      for (final r in _rows) {
        final picked = r.picked;
        if (picked == null) continue;
        try {
          r.photoId = (await writes.uploadPhoto(picked.bytes, picked.name)).id;
          r.picked = null;
        } catch (_) {
          setState(() {
            _saving = false;
            _error = l10n.catalogPhotoUploadFailed;
          });
          return;
        }
      }
      final fields = <String, Object?>{
        'categoryId': _categoryId,
        'name': _name.text.trim(),
        'description': _blankToNull(_description.text),
        'unit': _unit.json,
        'photoId': photoId,
        'optionKind': _optionKind?.json,
        'ivaRateId': _ivaId,
        'iepsRateId': _iepsId,
        'dayOldDiscountAfterDays': dayOld.days,
        'dayOldDiscountBp': dayOld.bp,
        'dayOldWasteAfterDays': dayOld.waste,
        'packSize': packSize,
        'productionUnits': [for (final u in units) u.toJson()],
      };

      final saved = <(_VariantRow, String)>[];
      final p = _p;
      if (p == null) {
        final created = await api.createProduct(
          body: ProductCreate(
            categoryId: _categoryId!,
            name: _name.text.trim(),
            description: _blankToNull(_description.text),
            unit: _unit,
            photoId: photoId,
            optionKind: _optionKind,
            ivaRateId: _ivaId!,
            iepsRateId: _iepsId,
            dayOldDiscountAfterDays: dayOld.days,
            dayOldDiscountBp: dayOld.bp,
            dayOldWasteAfterDays: dayOld.waste,
            packSize: packSize,
            productionUnits: units,
            variants: [
              for (final (i, r) in _rows.indexed)
                VariantCreate(
                  name: r.name.text.trim(),
                  photoId: r.photoId,
                  priceCents: parseCents(r.price.text)!,
                  sku: _blankToNull(r.sku.text),
                  barcode: _blankToNull(r.barcode.text),
                  sortOrder: i,
                ),
            ],
          ),
        );
        for (final (i, v) in created.variants.indexed) {
          saved.add((_rows[i], v.id));
        }
        await _saveCostAndTray(writes, saved);
      } else {
        // New variants first, so the product never drops to zero active ones.
        for (final (i, r) in _rows.indexed) {
          final body = <String, Object?>{
            'name': r.name.text.trim(),
            'photoId': r.photoId,
            'priceCents': parseCents(r.price.text),
            'sku': _blankToNull(r.sku.text),
            'barcode': _blankToNull(r.barcode.text),
            'sortOrder': i,
          };
          final original = r.original;
          if (original == null) {
            final v = await api.createVariant(
              productId: p.id,
              body: VariantCreate(
                name: body['name']! as String,
                photoId: r.photoId,
                priceCents: body['priceCents']! as int,
                sku: body['sku'] as String?,
                barcode: body['barcode'] as String?,
                sortOrder: i,
              ),
            );
            saved.add((r, v.id));
            await _saveCostAndTray(writes, [(r, v.id)]);
          } else {
            await writes.patchVariant(original.id, {
              ...body,
              'costCents': parseCents(r.cost.text),
              'unitsPerTray': int.tryParse(r.tray.text),
            });
            saved.add((r, original.id));
          }
        }
        for (final v in _removed) {
          await writes.patchVariant(v.id, {'isActive': false});
        }
        await writes.patchProduct(p.id, {...fields, 'isActive': _active});
      }
      if (_unitsToCategory && _categoryId != null) {
        final same = await api.listProducts(
          categoryId: _categoryId,
          includeInactive: true,
          limit: 200,
        );
        for (final other in same.items) {
          if (other.id == _p?.id || other.name == _name.text.trim()) continue;
          await writes.patchProduct(other.id, {
            'productionUnits': fields['productionUnits'],
          });
        }
      }

      for (final (row, variantId) in saved) {
        for (final b in branches) {
          final text = row.branchPrice(b.id).text;
          final had =
              row.original?.branchPrices.any((x) => x.branchId == b.id) ??
              false;
          final cents = parseCents(text);
          if (cents != null) {
            await api.setBranchPrice(
              variantId: variantId,
              branchId: b.id,
              body: BranchPriceSet(priceCents: cents),
            );
          } else if (had) {
            await api.removeBranchPrice(variantId: variantId, branchId: b.id);
          }
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = _conflictMessage(l10n, e);
      });
    }
  }

  /// Creating a variant takes no cost or tray size; they follow in a patch.
  Future<void> _saveCostAndTray(
    CatalogWrites writes,
    List<(_VariantRow, String)> rows,
  ) async {
    for (final (r, id) in rows) {
      final cost = parseCents(r.cost.text);
      final tray = int.tryParse(r.tray.text.trim());
      if (cost == null && tray == null) continue;
      await writes.patchVariant(id, {'costCents': cost, 'unitsPerTray': tray});
    }
  }

  String? _priceValidator(
    String? v,
    AppLocalizations l10n, {
    bool optional = false,
  }) {
    if (optional && (v ?? '').trim().isEmpty) return null;
    final c = parseCents(v ?? '');
    return c == null || c <= 0 ? l10n.catalogPriceInvalid : null;
  }

  // ---- Layout (approved mockup, 11 Dec 2026) -----------------------------

  InputDecoration _dec({String? hint, String? suffix}) => InputDecoration(
    hintText: hint,
    suffixText: suffix,
    isDense: true,
    filled: true,
    fillColor: BoColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: BoColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFDDDAD5)),
    ),
  );

  /// A label above its field, as in the mockup.
  Widget _labeled(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: BoColors.muted,
        ),
      ),
      const SizedBox(height: 6),
      field,
    ],
  );

  Widget _card({
    required String title,
    String? hint,
    Widget? trailing,
    required List<Widget> children,
  }) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: BoColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: BoColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final heading = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: BoColors.ink,
                  ),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    hint,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: BoColors.muted,
                    ),
                  ),
                ],
              ],
            );
            // On a narrow screen the control goes under the title.
            if (trailing != null && c.maxWidth < 420) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, const SizedBox(height: 12), trailing],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: heading),
                ?trailing,
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    ),
  );

  Widget _photoBox(double radius, {IconData empty = Icons.bakery_dining}) {
    final baseUrl = ref.watch(serverBaseUrlProvider);
    final Widget image;
    if (_picked != null) {
      image = Image.memory(_picked!.bytes, fit: BoxFit.cover);
    } else if (_photoId != null) {
      image = Image.network(
        photoUrl(baseUrl, _photoId!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.image_not_supported, color: BoColors.muted),
      );
    } else {
      image = Icon(empty, color: const Color(0xFFB08968));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: const Color(0xFFF3EBE3),
        child: SizedBox.expand(child: image),
      ),
    );
  }

  Widget _photoCard(AppLocalizations l10n) {
    final has = _picked != null || _photoId != null;
    return _card(
      title: l10n.catalogPhoto,
      children: [
        AspectRatio(aspectRatio: 4 / 3, child: _photoBox(10)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('photo-choose-button'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  foregroundColor: BoColors.ink,
                  side: const BorderSide(color: Color(0xFFDDDAD5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: Text(
                  has ? l10n.catalogPhotoChange : l10n.catalogPhotoChoose,
                ),
                onPressed: _pickPhoto,
              ),
            ),
            if (has) ...[
              const SizedBox(width: 8),
              TextButton(
                key: const Key('photo-remove-button'),
                style: TextButton.styleFrom(
                  foregroundColor: BoColors.danger,
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () => setState(() {
                  _picked = null;
                  _photoId = null;
                  _dirty = true;
                }),
                child: Text(l10n.catalogPhotoRemoveShort),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          l10n.catalogPhotoHint,
          style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
        ),
      ],
    );
  }

  /// IVA or IEPS as a row of buttons; the key sits on the whole row.
  Widget _taxChoice<T>({
    required Key key,
    required String label,
    required List<(T, String)> options,
    required T value,
    required ValueChanged<T> onPick,
    String? error,
  }) {
    return _labeled(
      label,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: key,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EFEC),
              borderRadius: BorderRadius.circular(8),
              border: error == null ? null : Border.all(color: BoColors.danger),
            ),
            child: Wrap(
              spacing: 3,
              runSpacing: 3,
              children: [
                for (final (v, text) in options)
                  _Segment(
                    text: text,
                    selected: v == value,
                    width: options.length <= 3
                        ? null
                        : 120, // many rates wrap instead of squeezing
                    count: options.length,
                    onTap: () => onPick(v),
                  ),
              ],
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                error,
                style: const TextStyle(fontSize: 12, color: BoColors.danger),
              ),
            ),
        ],
      ),
    );
  }

  Widget _taxCard(
    AppLocalizations l10n,
    Iterable<TaxRate> ivas,
    Iterable<TaxRate> iepss,
  ) {
    return _card(
      title: l10n.catalogTabTaxes,
      hint: l10n.catalogTaxesHint,
      children: [
        _taxChoice<String?>(
          key: const Key('product-iva-field'),
          label: l10n.catalogIva,
          options: [for (final t in ivas) (t.id, t.name)],
          value: _ivaId,
          error: _ivaMissing ? l10n.catalogRequired : null,
          onPick: (v) => setState(() {
            _ivaId = v;
            _ivaMissing = false;
            _dirty = true;
          }),
        ),
        const SizedBox(height: 16),
        _taxChoice<String?>(
          key: const Key('product-ieps-field'),
          label: l10n.catalogIeps,
          options: [
            (null, l10n.catalogNoIeps),
            for (final t in iepss) (t.id, t.name),
          ],
          value: _iepsId,
          onPick: (v) => setState(() {
            _iepsId = v;
            _dirty = true;
          }),
        ),
      ],
    );
  }

  String _unitLabel(AppLocalizations l10n) => switch (_unit) {
    ProductUnit.kg => l10n.catalogUnitKg,
    ProductUnit.package => l10n.catalogUnitPackage,
    _ => l10n.catalogBakeUnitPiece,
  };

  Widget _tillPreview(AppLocalizations l10n) {
    final cents = _rows.isEmpty ? null : parseCents(_rows.first.price.text);
    final name = _name.text.trim();
    return _card(
      title: l10n.catalogTillPreview,
      children: [
        Container(
          key: const Key('product-till-preview'),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: BoColors.border),
          ),
          child: Row(
            children: [
              SizedBox(width: 56, height: 56, child: _photoBox(8)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? l10n.catalogUntitledProduct : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: BoColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.catalogProductSubtitle(
                        cents == null ? '—' : formatCents(cents),
                        _unitLabel(l10n),
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: BoColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _generalCard(
    AppLocalizations l10n,
    List<dynamic> categories,
    bool Function(bool, String, String?) usable,
  ) {
    final category = _labeled(
      l10n.catalogProductCategory,
      DropdownButtonFormField<String>(
        key: const Key('product-category-field'),
        isExpanded: true,
        initialValue: _categoryId,
        decoration: _dec(),
        items: [
          for (final c in categories)
            if (usable(c.isActive as bool, c.id as String, _categoryId))
              DropdownMenuItem(
                value: c.id as String,
                child: Text(c.name as String),
              ),
        ],
        validator: (v) => v == null ? l10n.catalogRequired : null,
        onChanged: (v) => setState(() => _categoryId = v),
      ),
    );
    final unit = _labeled(
      l10n.catalogProductUnit,
      DropdownButtonFormField<ProductUnit>(
        key: const Key('product-unit-field'),
        isExpanded: true,
        initialValue: _unit,
        decoration: _dec(),
        items: [
          DropdownMenuItem(
            value: ProductUnit.piece,
            child: Text(l10n.catalogUnitPiece),
          ),
          DropdownMenuItem(
            value: ProductUnit.kg,
            child: Text(l10n.catalogUnitKg),
          ),
          DropdownMenuItem(
            value: ProductUnit.package,
            child: Text(l10n.catalogUnitPackage),
          ),
        ],
        onChanged: (v) => setState(() => _unit = v ?? ProductUnit.piece),
      ),
    );
    return _card(
      title: l10n.catalogGeneral,
      children: [
        _labeled(
          l10n.catalogProductName,
          TextFormField(
            key: const Key('product-name-field'),
            controller: _name,
            decoration: _dec(),
            onChanged: (_) => setState(() {}),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? l10n.catalogRequired : null,
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) => c.maxWidth < 420
              ? Column(children: [category, const SizedBox(height: 16), unit])
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: category),
                    const SizedBox(width: 16),
                    Expanded(child: unit),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        _labeled(
          l10n.catalogProductDescription,
          TextFormField(
            key: const Key('product-description-field'),
            controller: _description,
            minLines: 2,
            maxLines: 3,
            decoration: _dec(),
          ),
        ),
      ],
    );
  }

  /// A small picture for one variant (the chocolate concha). Tap to choose,
  /// the cross to go back to the product photo.
  Widget _variantPhoto(AppLocalizations l10n, _VariantRow r, int index) {
    final baseUrl = ref.watch(serverBaseUrlProvider);
    final picked = r.picked;
    final id = r.photoId;
    final Widget image = picked != null
        ? Image.memory(picked.bytes, fit: BoxFit.cover)
        : id != null
        ? Image.network(
            photoUrl(baseUrl, id),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.image_not_supported),
          )
        : const Icon(
            Icons.add_a_photo_outlined,
            size: 18,
            color: BoColors.muted,
          );
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Tooltip(
              message: l10n.catalogVariantPhoto,
              child: Material(
                color: BoColors.header,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: Color(0xFFDDDAD5)),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: Key('variant-photo-$index'),
                  onTap: () async {
                    final photo = await ref.read(photoPickerProvider)();
                    if (photo != null) {
                      setState(() {
                        r.picked = photo;
                        _dirty = true;
                      });
                    }
                  },
                  child: image,
                ),
              ),
            ),
          ),
          if (picked != null || id != null)
            Positioned(
              top: -8,
              right: -8,
              child: IconButton.filledTonal(
                key: Key('variant-photo-remove-$index'),
                tooltip: l10n.catalogPhotoRemove,
                iconSize: 14,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 24,
                  height: 24,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.close),
                onPressed: () => setState(() {
                  r.picked = null;
                  r.photoId = null;
                  _dirty = true;
                }),
              ),
            ),
        ],
      ),
    );
  }

  static const _colPrice = 104.0;
  static const _colMargin = 72.0;
  static const _colActions = 40.0;

  Widget _tableHeader(AppLocalizations l10n) {
    const style = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: BoColors.muted,
      letterSpacing: .4,
    );
    return Container(
      color: BoColors.header,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 44 + 12),
          Expanded(
            flex: 5,
            child: Text(
              optionKindLabel(_optionKind, l10n).toUpperCase(),
              style: style,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: _colPrice,
            child: Text(l10n.catalogVariantPrice.toUpperCase(), style: style),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: _colPrice,
            child: Text(l10n.catalogCostShort.toUpperCase(), style: style),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: _colMargin,
            child: Text(l10n.catalogMargin.toUpperCase(), style: style),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(l10n.catalogVariantSku.toUpperCase(), style: style),
          ),
          const SizedBox(width: _colActions + 12),
        ],
      ),
    );
  }

  Widget _marginChip(AppLocalizations l10n, int? baseCents, int? costCents) {
    if (baseCents == null || costCents == null || baseCents <= 0) {
      return const Text('—', style: TextStyle(color: BoColors.muted));
    }
    final pct = ((baseCents - costCents) * 100 / baseCents).round();
    final good = pct >= 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: good ? BoColors.successBg : BoColors.dangerBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        l10n.catalogMarginValue('$pct'),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: good ? BoColors.success : BoColors.danger,
        ),
      ),
    );
  }

  Widget _variantRow(
    AppLocalizations l10n,
    _VariantRow r,
    List<Branch> branches,
    int ivaBp,
    int iepsBp,
  ) {
    final cents = parseCents(r.price.text);
    final split = cents == null ? null : splitTax(cents, ivaBp, iepsBp);
    final index = _rows.indexOf(r);
    final open = _open.contains(r);
    Widget field(
      TextEditingController c,
      String key, {
      String? Function(String?)? validator,
      bool money = false,
      String? hint,
      TextStyle? style,
    }) => TextFormField(
      key: Key('$key-$index'),
      controller: c,
      validator: validator,
      style: style,
      keyboardType: money
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      decoration: _dec(hint: hint),
      onChanged: money ? (_) => setState(() {}) : null,
    );

    final main = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _variantPhoto(l10n, r, index),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: field(
              r.name,
              'variant-name',
              hint: optionKindLabel(_optionKind, l10n),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l10n.catalogRequired : null,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: _colPrice,
            child: field(
              r.price,
              'variant-price',
              money: true,
              hint: '0.00',
              validator: (v) => _priceValidator(v, l10n),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: _colPrice,
            child: field(
              r.cost,
              'variant-cost',
              money: true,
              hint: '—',
              validator: (v) => _priceValidator(v, l10n, optional: true),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: _colMargin,
            height: 44,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _marginChip(
                l10n,
                split?.baseCents,
                parseCents(r.cost.text),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: field(
              r.sku,
              'variant-sku',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: _colActions,
            height: 44,
            child: IconButton(
              key: Key('variant-details-$index'),
              tooltip: l10n.catalogVariantDetails,
              icon: Icon(open ? Icons.expand_less : Icons.more_horiz),
              onPressed: () =>
                  setState(() => open ? _open.remove(r) : _open.add(r)),
            ),
          ),
        ],
      ),
    );

    final name = r.name.text.trim();
    final details = Container(
      padding: const EdgeInsets.fromLTRB(68, 14, 12, 16),
      decoration: const BoxDecoration(
        color: Color(0xFFFCFBFA),
        border: Border(top: BorderSide(color: BoColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name.isEmpty
                      ? l10n.catalogVariantDetailsNew
                      : l10n.catalogVariantDetailsOf(name),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: BoColors.muted,
                  ),
                ),
              ),
              TextButton.icon(
                key: Key('variant-remove-$index'),
                style: TextButton.styleFrom(foregroundColor: BoColors.danger),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(l10n.catalogRemoveVariant),
                onPressed: () => setState(() {
                  _rows.remove(r);
                  _open.remove(r);
                  if (r.original != null) _removed.add(r.original!);
                  _dirty = true;
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final (label, w) in [
                (
                  l10n.catalogVariantBarcode,
                  field(r.barcode, 'variant-barcode'),
                ),
                (l10n.catalogVariantTray, field(r.tray, 'variant-tray')),
                for (final b in branches)
                  (
                    l10n.catalogBranchPrice(b.code),
                    field(
                      r.branchPrice(b.id),
                      'variant-branch-${b.code}',
                      money: true,
                      hint: l10n.catalogBranchPriceHint,
                      validator: (v) =>
                          _priceValidator(v, l10n, optional: true),
                    ),
                  ),
              ])
                SizedBox(width: 190, child: _labeled(label, w)),
            ],
          ),
          if (split != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                l10n.catalogTaxSplit(
                  formatCents(split.baseCents),
                  formatCents(split.iepsCents),
                  formatCents(split.ivaCents),
                ),
                key: Key('variant-split-$index'),
                style: const TextStyle(fontSize: 12, color: BoColors.muted),
              ),
            ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: BoColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [main, if (open) details],
      ),
    );
  }

  Widget _pricesCard(
    AppLocalizations l10n,
    List<Branch> branches,
    int ivaBp,
    int iepsBp,
  ) {
    return _card(
      title: l10n.catalogPricesTitle,
      hint: l10n.catalogPricesHint,
      trailing: SizedBox(
        width: 200,
        child: _labeled(
          l10n.catalogOptionKind,
          DropdownButtonFormField<ProductOptionKind?>(
            key: const Key('product-option-kind-field'),
            isExpanded: true,
            initialValue: _optionKind,
            decoration: _dec(),
            items: [
              for (final k in <ProductOptionKind?>[
                null,
                ...ProductOptionKind.values.where(
                  (k) => k != ProductOptionKind.$unknown,
                ),
              ])
                DropdownMenuItem(
                  value: k,
                  child: Text(optionKindLabel(k, l10n)),
                ),
            ],
            onChanged: (v) => setState(() => _optionKind = v),
          ),
        ),
      ),
      children: [
        if (_optionKind == ProductOptionKind.flavor ||
            _optionKind == ProductOptionKind.filling)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.catalogOptionKindHint,
              style: const TextStyle(fontSize: 12.5, color: BoColors.info),
            ),
          ),
        // The table needs room; on a narrow window it scrolls sideways.
        LayoutBuilder(
          builder: (context, c) {
            final table = Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: BoColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _tableHeader(l10n),
                  for (final r in _rows)
                    _variantRow(l10n, r, branches, ivaBp, iepsBp),
                ],
              ),
            );
            const minWidth = 720.0;
            if (c.maxWidth >= minWidth) return table;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: minWidth, child: table),
            );
          },
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('add-variant-button'),
            style: TextButton.styleFrom(foregroundColor: BoColors.accentInk),
            icon: const Icon(Icons.add),
            label: Text(l10n.catalogAddVariant),
            onPressed: () => setState(() {
              final row = _VariantRow();
              _rows.add(row);
              _open.add(row);
              _dirty = true;
            }),
          ),
        ),
      ],
    );
  }

  /// Pan frío bag (30 Dec 2026): the till sells day-old bread only in
  /// these, packed in Producción › Inventario › Armar bolsas.
  Widget _bagCard(AppLocalizations l10n) => _card(
    title: l10n.catalogBag,
    hint: l10n.catalogBagHint,
    children: [
      Row(
        children: [
          Expanded(child: Text(l10n.catalogBagOn)),
          Switch(
            key: const Key('bag-switch'),
            value: _bag,
            onChanged: (v) => setState(() {
              _bag = v;
              _dirty = true;
            }),
          ),
        ],
      ),
      if (_bag)
        Row(
          children: [
            Text(l10n.catalogBagPieces),
            const SizedBox(width: 10),
            SizedBox(
              width: 64,
              child: TextFormField(
                key: const Key('bag-size'),
                controller: _packSize,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _dec(),
                onChanged: (_) => setState(() => _dirty = true),
              ),
            ),
          ],
        ),
    ],
  );

  Widget _dayOldCard(AppLocalizations l10n) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    Widget box(TextEditingController c, String key, {double width = 64}) =>
        SizedBox(
          width: width,
          child: TextFormField(
            key: Key(key),
            controller: c,
            textAlign: TextAlign.center,
            inputFormatters: key == 'dayold-percent' ? null : digits,
            decoration: _dec(
              suffix: key == 'dayold-percent'
                  ? l10n.catalogPercentSuffix
                  : null,
            ),
            onChanged: (_) => setState(() {}),
            validator: (v) =>
                key == 'dayold-percent' &&
                    (v ?? '').trim().isNotEmpty &&
                    (parsePercentBp(v!) ?? 0) < 1
                ? l10n.catalogTaxRateInvalid
                : null,
          ),
        );
    const words = TextStyle(fontSize: 14, color: BoColors.ink);
    final days = _int(_discountDays);
    final bp = _discountPercent.text.trim().isEmpty
        ? null
        : parsePercentBp(_discountPercent.text);
    final waste = _int(_wasteDays);
    final price = _rows.isEmpty ? null : parseCents(_rows.first.price.text);
    final any = [
      _discountDays,
      _discountPercent,
      _wasteDays,
    ].any((c) => c.text.trim().isNotEmpty);

    Widget step(String top, String bottom, Color bg, Color ink) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(top, style: TextStyle(fontSize: 11.5, color: ink)),
            const SizedBox(height: 2),
            Text(
              bottom,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ],
        ),
      ),
    );

    return _card(
      title: l10n.catalogDayOld,
      hint: l10n.catalogDayOldHint,
      trailing: any
          ? TextButton(
              key: const Key('dayold-clear'),
              onPressed: () => setState(() {
                _discountDays.clear();
                _discountPercent.clear();
                _wasteDays.clear();
                _dirty = true;
              }),
              child: Text(l10n.catalogDayOldClear),
            )
          : null,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.catalogDayOldAfter, style: words),
            box(_discountDays, 'dayold-days'),
            Text(l10n.catalogDayOldLower, style: words),
            box(_discountPercent, 'dayold-percent', width: 84),
            Text(l10n.catalogDayOldThen, style: words),
            box(_wasteDays, 'dayold-waste'),
            Text(l10n.catalogDayOldToWaste, style: words),
          ],
        ),
        if (days != null && bp != null && price != null) ...[
          const SizedBox(height: 14),
          Row(
            key: const Key('dayold-preview'),
            children: [
              step(
                l10n.catalogDayOldToday,
                formatCents(price),
                const Color(0xFFF1EFEC),
                BoColors.ink,
              ),
              const SizedBox(width: 8),
              step(
                l10n.catalogDayOldDiscountDay(days, formatBasisPoints(bp)),
                formatCents((price * (10000 - bp) / 10000).round()),
                BoColors.accentSoft,
                BoColors.accentInk,
              ),
              if (waste != null) ...[
                const SizedBox(width: 8),
                step(
                  l10n.catalogDayOldWasteDay(waste),
                  l10n.catalogDayOldWasteLabel,
                  BoColors.neutralBg,
                  BoColors.ink,
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _unitsCard(AppLocalizations l10n) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    void changed() => setState(() => _dirty = true);
    return _card(
      title: l10n.catalogUnits,
      hint: l10n.catalogUnitsHint,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EFEC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.catalogBakeUnitPiece,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: BoColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 150,
              child: Text(
                l10n.catalogUnitAlways,
                style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        for (final (i, u) in _bakeUnits.indexed) ...[
          const SizedBox(height: 10),
          Row(
            key: Key('bake-unit-$i'),
            children: [
              Expanded(
                child: TextFormField(
                  key: Key('bake-unit-name-$i'),
                  controller: u.name,
                  maxLength: 30,
                  decoration: _dec(hint: l10n.catalogUnitNameHint)
                      .copyWith(counterText: ''),
                  onChanged: (_) => changed(),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 110,
                child: TextFormField(
                  key: Key('bake-unit-pieces-$i'),
                  controller: u.pieces,
                  textAlign: TextAlign.center,
                  inputFormatters: digits,
                  decoration: _dec(suffix: l10n.catalogUnitPiecesSuffix),
                  onChanged: (_) => changed(),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                key: Key('bake-unit-default-$i'),
                tooltip: l10n.catalogUnitDefault,
                isSelected: u.isDefault,
                icon: const Icon(Icons.star_border),
                selectedIcon: const Icon(Icons.star, color: BoColors.accentInk),
                onPressed: () => setState(() {
                  for (final x in _bakeUnits) {
                    x.isDefault = x == u;
                  }
                  _dirty = true;
                }),
              ),
              IconButton(
                key: Key('bake-unit-remove-$i'),
                tooltip: l10n.catalogUnitRemove,
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => setState(() {
                  _bakeUnits.remove(u);
                  u.dispose();
                  _dirty = true;
                }),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            OutlinedButton.icon(
              key: const Key('bake-unit-add'),
              onPressed: _bakeUnits.length >= 8
                  ? null
                  : () => setState(() {
                      _bakeUnits.add(
                        _BakeUnitRow(isDefault: _bakeUnits.isEmpty),
                      );
                      _dirty = true;
                    }),
              icon: const Icon(Icons.add, size: 18),
              label: Text(l10n.catalogUnitAdd),
            ),
            const Spacer(),
            if (_categoryId != null)
              Flexible(
                child: InkWell(
                  key: const Key('bake-unit-category'),
                  onTap: () =>
                      setState(() => _unitsToCategory = !_unitsToCategory),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: _unitsToCategory,
                        onChanged: (v) =>
                            setState(() => _unitsToCategory = v ?? false),
                      ),
                      Flexible(child: Text(l10n.catalogUnitsToCategory)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _header(AppLocalizations l10n) {
    final name = _name.text.trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 18, 20, 18),
      decoration: const BoxDecoration(
        color: BoColors.surface,
        border: Border(bottom: BorderSide(color: BoColors.border)),
      ),
      child: Row(
        children: [
          SizedBox(width: 52, height: 52, child: _photoBox(10)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _p == null ? l10n.catalogNewProduct : l10n.catalogEditProduct,
                  style: const TextStyle(fontSize: 12, color: BoColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  name.isEmpty ? l10n.catalogUntitledProduct : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: BoColors.ink,
                  ),
                ),
              ],
            ),
          ),
          if (_p != null) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.only(left: 14, right: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: BoColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.catalogSoldAtTill,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: BoColors.ink,
                    ),
                  ),
                  Switch(
                    key: const Key('product-active-switch'),
                    value: _active,
                    onChanged: (v) => setState(() {
                      _active = v;
                      _dirty = true;
                    }),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(width: 8),
          IconButton(
            key: const Key('product-close-button'),
            tooltip: l10n.commonClose,
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }

  Widget _footer(AppLocalizations l10n, List<Branch> branches) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      decoration: const BoxDecoration(
        color: BoColors.surface,
        border: Border(top: BorderSide(color: BoColors.border)),
      ),
      child: Row(
        children: [
          if (_dirty) ...[
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: BoColors.warningDot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.catalogUnsaved,
              key: const Key('product-unsaved'),
              style: const TextStyle(fontSize: 13, color: BoColors.muted),
            ),
          ],
          const Spacer(),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              foregroundColor: BoColors.ink,
              side: const BorderSide(color: Color(0xFFDDDAD5)),
            ),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            key: const Key('product-save-button'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 22),
            ),
            onPressed: _saving ? null : () => _onSave(branches),
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _p == null
                        ? l10n.catalogCreateProduct
                        : l10n.catalogSaveChanges,
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _onSave(List<Branch> branches) async {
    // IVA is a row of buttons, not a form field, so it is checked here.
    if (_ivaId == null) setState(() => _ivaMissing = true);
    final formOk = _form.currentState!.validate();
    if (_ivaId == null || !formOk) return;
    await _save(branches);
  }

  bool _ivaMissing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lists = [
      ref.watch(taxRatesProvider),
      ref.watch(adminCategoriesProvider),
      ref.watch(branchesServiceProvider),
    ];
    // Selects need their options before they can show a saved value.
    if (lists.any((l) => !l.hasValue)) {
      return AlertDialog(
        content: SizedBox(
          height: 120,
          child: Center(
            child: lists.any((l) => l.hasError)
                ? Text(l10n.catalogErrorLoading)
                : const CircularProgressIndicator(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
        ],
      );
    }
    final rates = ref.watch(taxRatesProvider).value ?? const <TaxRate>[];
    final categories = ref.watch(adminCategoriesProvider).value ?? const [];
    final branches =
        (ref.watch(branchesServiceProvider).value ?? const <Branch>[])
            .where((b) => b.isActive)
            .toList();
    // Inactive choices stay listed only when this product already uses them.
    bool usable(bool active, String id, String? current) =>
        active || id == current;
    final ivas = rates.where(
      (t) => t.kind == TaxKind.iva && usable(t.isActive, t.id, _ivaId),
    );
    final iepss = rates.where(
      (t) => t.kind == TaxKind.ieps && usable(t.isActive, t.id, _iepsId),
    );
    int bpOf(String? id) =>
        rates.where((t) => t.id == id).firstOrNull?.rateBp ?? 0;

    final size = MediaQuery.sizeOf(context);
    final left = [
      _photoCard(l10n),
      const SizedBox(height: 20),
      _taxCard(l10n, ivas, iepss),
      const SizedBox(height: 20),
      _tillPreview(l10n),
    ];
    final right = [
      _generalCard(l10n, categories, usable),
      const SizedBox(height: 20),
      _pricesCard(l10n, branches, bpOf(_ivaId), bpOf(_iepsId)),
      const SizedBox(height: 20),
      _dayOldCard(l10n),
      const SizedBox(height: 20),
      _bagCard(l10n),
      const SizedBox(height: 20),
      _unitsCard(l10n),
    ];

    // On a phone the form takes the whole screen.
    final phone = size.width < 600;
    return Dialog(
      backgroundColor: const Color(0xFFF7F6F4),
      insetPadding: phone ? EdgeInsets.zero : const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(phone ? 0 : 16),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 1200,
          maxHeight: phone ? size.height : size.height - 48,
        ),
        child: Form(
          key: _form,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(l10n),
              Flexible(
                child: SingleChildScrollView(
                  padding: phone
                      ? const EdgeInsets.fromLTRB(12, 12, 12, 24)
                      : const EdgeInsets.fromLTRB(28, 24, 28, 24),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final error = _error == null
                          ? const <Widget>[]
                          : [
                              AdminErrorBanner(message: _error!),
                              const SizedBox(height: 16),
                            ];
                      // Two columns need about 1040 px, so the price table
                      // keeps its 720; narrower windows get one column.
                      if (c.maxWidth < 1040) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ...error,
                            ...right,
                            const SizedBox(height: 20),
                            ...left,
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...error,
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 320,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: left,
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: right,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              _footer(l10n, branches),
            ],
          ),
        ),
      ),
    );
  }
}

/// One button of an IVA or IEPS choice.
class _Segment extends StatelessWidget {
  const _Segment({
    required this.text,
    required this.selected,
    required this.onTap,
    required this.count,
    this.width,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;
  final int count;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        return SizedBox(
          width: width,
          height: 38,
          child: Material(
            color: selected ? BoColors.surface : Colors.transparent,
            elevation: selected ? 1 : 0,
            shadowColor: const Color(0x22000000),
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? BoColors.ink : BoColors.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// What a product's variants are called in the form and at the till.
String optionKindLabel(ProductOptionKind? kind, AppLocalizations l10n) =>
    switch (kind) {
      ProductOptionKind.flavor => l10n.catalogOptionFlavor,
      ProductOptionKind.size => l10n.catalogOptionSize,
      ProductOptionKind.filling => l10n.catalogOptionFilling,
      ProductOptionKind.presentation => l10n.catalogOptionPresentation,
      ProductOptionKind.other => l10n.catalogOptionOther,
      _ => l10n.catalogVariantName,
    };
