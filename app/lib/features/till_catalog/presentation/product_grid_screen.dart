import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/appearance_settings.dart';
import '../../../l10n/app_localizations.dart';
import '../data/photo_cache.dart';
import '../../sync/data/sync_worker.dart';
import '../data/till_catalog_repository.dart';

/// Pushes the outbox and pulls the catalog now, then reloads the grid.
/// Offline is normal: the till keeps showing what it already has.
Future<bool> refreshTillCatalog(WidgetRef ref) async {
  final ok = await ref.read(syncWorkerProvider).syncNow();
  ref.invalidate(tillCatalogProvider);
  return ok;
}

/// The product grid from the approved wireframe; the sale screen puts it
/// beside the ticket and passes [onProductTap]. It shows the local copy;
/// pulls happen from the top bar's sync button and the sync worker, so the
/// grid works the same online and offline.
class ProductGridScreen extends ConsumerStatefulWidget {
  const ProductGridScreen({
    super.key,
    this.onProductTap,
    this.onTicket = const {},
  });

  final void Function(GridProduct product)? onProductTap;

  /// Pieces already on the ticket by variant id, for the count on each card.
  final Map<String, int> onTicket;

  @override
  ConsumerState<ProductGridScreen> createState() => _ProductGridScreenState();
}

class _ProductGridScreenState extends ConsumerState<ProductGridScreen> {
  String? _categoryId;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final catalog = ref.watch(tillCatalogProvider);
    final style = ref.watch(appearanceSettingsProvider).buttonStyle;

    return catalog.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(child: Text(l10n.gridEmpty)),
      data: (c) {
        if (c.products.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.gridEmpty, key: const Key('grid-empty')),
                const SizedBox(height: AppDimensions.paddingMedium),
                OutlinedButton.icon(
                  icon: const Icon(Icons.sync),
                  label: Text(l10n.gridRefresh),
                  onPressed: () => refreshTillCatalog(ref),
                ),
              ],
            ),
          );
        }
        final colors = {for (final cat in c.categories) cat.id: cat.color};
        final inCategory = _categoryId == null
            ? c.products
            : c.products.where((p) => p.categoryId == _categoryId).toList();
        final shown = searchProducts(inCategory, _query);

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('grid-search'),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.gridSearchHint,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final cat in [null, ...c.categories])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _CategoryPill(
                          key: Key('grid-tab-${cat?.id ?? 'all'}'),
                          label: cat?.name ?? l10n.gridAll,
                          selected: _categoryId == cat?.id,
                          onTap: () => setState(() => _categoryId = cat?.id),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: shown.isEmpty
                    ? Center(child: Text(l10n.gridNoMatches))
                    : GridView.builder(
                        key: const Key('product-grid'),
                        padding: const EdgeInsets.only(bottom: 20),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 200,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.92,
                            ),
                        itemCount: shown.length,
                        itemBuilder: (context, i) => ProductTile(
                          product: shown[i],
                          color: colors[shown[i].categoryId],
                          showPhoto: style == ProductButtonStyle.photoAndName,
                          onTicket: [
                            for (final v in shown[i].variants)
                              widget.onTicket[v.id] ?? 0,
                          ].fold(0, (a, b) => a + b),
                          onTap: widget.onProductTap == null
                              ? null
                              : () => widget.onProductTap!(shown[i]),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Color? tillHexColor(String? hex) {
  final v = hex == null || hex.length != 7
      ? null
      : int.tryParse(hex.substring(1), radix: 16);
  return v == null ? null : Color(0xFF000000 | v);
}

/// Two letters for the placeholder: "Concha de vainilla" → "CV" (short
/// words like "de" are skipped), "Bolillo" → "BO".
String productInitials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.length > 2)
      .toList();
  if (words.length >= 2) return (words[0][0] + words[1][0]).toUpperCase();
  final word = words.isEmpty ? name.trim() : words.first;
  return word.substring(0, word.length < 2 ? word.length : 2).toUpperCase();
}

/// A product card from design A: the photo on a soft tint, the name, the
/// price, and a count of how many are already on the ticket.
class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.product,
    required this.color,
    required this.showPhoto,
    this.onTicket = 0,
    this.onTap,
  });

  final GridProduct product;
  final String? color;
  final bool showPhoto;
  final int onTicket;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final price = formatCents(product.lowestPriceCents);
    final radius = BorderRadius.circular(16);
    return Material(
      key: Key('grid-tile-${product.id}'),
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: onTicket > 0 ? scheme.primary : scheme.outlineVariant,
          width: onTicket > 0 ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () {},
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showPhoto)
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: TillPhotoSlot(
                          photoId: product.photoId,
                          name: product.name,
                          color: tillHexColor(color) ?? scheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.hasPriceRange ? l10n.gridPriceFrom(price) : price,
                    style: TextStyle(
                      color: Color.lerp(scheme.primary, Colors.black, 0.2),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (onTicket > 0)
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  key: Key('grid-count-${product.id}'),
                  constraints: const BoxConstraints(minWidth: 28),
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(color: Color(0x33000000), blurRadius: 6),
                    ],
                  ),
                  child: Text(
                    onTicket.toString(),
                    style: TextStyle(
                      color: scheme.onPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A category filter: dark when chosen, white with a border otherwise.
class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(22);
    return Material(
      color: selected ? scheme.onSurface : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? scheme.onSurface : scheme.outlineVariant,
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? scheme.surface : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The product photo, or the category color with initials while it loads or
/// when there is none. Never a broken image.
class TillPhotoSlot extends ConsumerWidget {
  const TillPhotoSlot({
    super.key,
    required this.photoId,
    required this.name,
    required this.color,
  });

  final String? photoId;
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = ColoredBox(
      color: color,
      child: Center(
        child: Text(
          productInitials(name),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: color.computeLuminance() > 0.5
                ? Colors.black87
                : Colors.white,
          ),
        ),
      ),
    );
    final id = photoId;
    if (id == null) return placeholder;
    return FutureBuilder<Uint8List?>(
      future: ref.read(photoCacheProvider).get(id),
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes == null) return placeholder;
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => placeholder,
        );
      },
    );
  }
}
