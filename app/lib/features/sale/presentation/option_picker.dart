import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../domain/ticket.dart';

/// What the cashier chose: how many of each option, in the order shown.
typedef OptionPick = List<(SaleItem, int)>;

/// The question the picker asks, by what the product's variants are.
String optionQuestion(String? optionKind, AppLocalizations l10n) =>
    switch (optionKind) {
      'FLAVOR' => l10n.saleOptionQuestionFlavor,
      'SIZE' => l10n.saleOptionQuestionSize,
      'FILLING' => l10n.saleOptionQuestionFilling,
      'PRESENTATION' => l10n.saleOptionQuestionPresentation,
      _ => l10n.saleOptionQuestionOther,
    };

/// Asks which of [options] to add. Flavors and fillings take several at
/// once ("3 de vainilla y 2 de chocolate") with steppers and one Agregar;
/// anything else adds the tapped option straight away. Null when closed.
Future<OptionPick?> showOptionPicker(
  BuildContext context, {
  required GridProduct product,
  required List<SaleItem> options,
  required Map<String, int> dayOldStock,
  Color? color,
}) => showDialog<OptionPick>(
  context: context,
  builder: (_) => OptionPickerDialog(
    product: product,
    options: options,
    dayOldStock: dayOldStock,
    color: color,
  ),
);

class OptionPickerDialog extends StatefulWidget {
  const OptionPickerDialog({
    super.key,
    required this.product,
    required this.options,
    required this.dayOldStock,
    this.color,
  });

  final GridProduct product;
  final List<SaleItem> options;

  /// Day-old units on hand by variant, for the day-old options' labels.
  final Map<String, int> dayOldStock;
  final Color? color;

  @override
  State<OptionPickerDialog> createState() => _OptionPickerDialogState();
}

class _OptionPickerDialogState extends State<OptionPickerDialog> {
  late final _counts = List.filled(widget.options.length, 0);

  bool get _multi => widget.product.picksSeveral;
  int get _units => _counts.fold(0, (a, n) => a + n);
  int get _totalCents => [
    for (final (i, o) in widget.options.indexed) o.unitPriceCents * _counts[i],
  ].fold(0, (a, c) => a + c);

  String _key(SaleItem o) =>
      o.dayOld ? 'dayold-${o.variantId}' : 'variant-${o.variantId}';

  String? _photoOf(SaleItem o) =>
      widget.product.variants
          .where((v) => v.id == o.variantId)
          .firstOrNull
          ?.photoId ??
      widget.product.photoId;

  void _tap(int i) {
    if (!_multi) {
      Navigator.of(context).pop([(widget.options[i], 1)]);
      return;
    }
    setState(() => _counts[i]++);
  }

  void _add() => Navigator.of(context).pop([
    for (final (i, o) in widget.options.indexed)
      if (_counts[i] > 0) (o, _counts[i]),
  ]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final placeholder = widget.color ?? scheme.surfaceContainerHighest;
    final p = widget.product;
    return Dialog(
      key: const Key('option-picker'),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: TillPhotoSlot(
                        photoId: p.photoId,
                        name: p.name,
                        color: placeholder,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          _multi
                              ? l10n.saleOptionQuestionSeveral(
                                  optionQuestion(p.optionKind, l10n),
                                )
                              : optionQuestion(p.optionKind, l10n),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('option-picker-close'),
                    tooltip: l10n.commonCancel,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: GridView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 180,
                  mainAxisExtent: _multi ? 232 : 186,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: widget.options.length,
                itemBuilder: (context, i) {
                  final o = widget.options[i];
                  return _OptionTile(
                    key: Key(_key(o)),
                    item: o,
                    label: o.dayOld
                        ? l10n.saleDayOldOption(
                            o.variantName,
                            widget.dayOldStock[o.variantId] ?? 0,
                          )
                        : o.variantName,
                    photoId: _photoOf(o),
                    placeholder: placeholder,
                    count: _multi ? _counts[i] : null,
                    onTap: () => _tap(i),
                    onMinus: () => setState(() {
                      if (_counts[i] > 0) _counts[i]--;
                    }),
                    keyBase: _key(o),
                  );
                },
              ),
            ),
            if (_multi) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _units == 0
                            ? l10n.saleOptionNoneYet
                            : l10n.saleOptionSummary(
                                _units,
                                formatCents(_totalCents),
                              ),
                        key: const Key('option-picker-summary'),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.commonCancel),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      key: const Key('option-picker-add'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(
                          180,
                          AppDimensions.preferredTouchTarget,
                        ),
                      ),
                      icon: const Icon(Icons.add_shopping_cart),
                      label: Text(l10n.saleOptionAdd(_units)),
                      onPressed: _units == 0 ? null : _add,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    super.key,
    required this.item,
    required this.label,
    required this.photoId,
    required this.placeholder,
    required this.count,
    required this.onTap,
    required this.onMinus,
    required this.keyBase,
  });

  final SaleItem item;
  final String label;
  final String? photoId;
  final Color placeholder;

  /// Null when the picker adds one option per tap (no stepper).
  final int? count;
  final VoidCallback onTap;
  final VoidCallback onMinus;
  final String keyBase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = count ?? 0;
    final chosen = n > 0;
    return Material(
      color: chosen ? scheme.primaryContainer : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: chosen ? scheme.primary : scheme.outlineVariant,
          width: chosen ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TillPhotoSlot(
                    photoId: photoId,
                    name: label,
                    color: placeholder,
                  ),
                  if (item.dayOld)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Icon(
                        Icons.history_toggle_off,
                        color: scheme.onPrimary,
                        shadows: const [Shadow(blurRadius: 6)],
                      ),
                    ),
                  if (chosen)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: scheme.primary,
                        child: Text(
                          n.toString(),
                          key: Key('option-count-$keyBase'),
                          style: TextStyle(
                            color: scheme.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(
                formatCents(item.unitPriceCents),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (count != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton.outlined(
                      key: Key('option-minus-$keyBase'),
                      icon: const Icon(Icons.remove),
                      onPressed: chosen ? onMinus : null,
                    ),
                    Text(
                      n.toString(),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton.filled(
                      key: Key('option-plus-$keyBase'),
                      icon: const Icon(Icons.add),
                      onPressed: onTap,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
