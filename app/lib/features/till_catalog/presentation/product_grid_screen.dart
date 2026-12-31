import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../stock/domain/stock_math.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/onboarding/tour.dart';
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
  // The screen may have gone while the sync ran.
  if (ref.context.mounted) ref.invalidate(tillCatalogProvider);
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
    this.onProductLongPress,
    this.onTicket = const {},
    this.onTicketDayOld = const {},
    this.dayOldStock = const {},
    this.bagStock = const {},
  });

  /// A tap: [dayOld] is true on the "Día anterior" tab.
  final void Function(GridProduct product, {required bool dayOld})?
  onProductTap;

  /// A long press, to type how many (design option A).
  final void Function(GridProduct product, {required bool dayOld})?
  onProductLongPress;

  /// Fresh pieces already on the ticket by variant id, for the card count.
  final Map<String, int> onTicket;

  /// Day-old pieces on the ticket by variant id.
  final Map<String, int> onTicketDayOld;

  /// Day-old pieces on hand by variant id; the tab shows when any remain.
  final Map<String, int> dayOldStock;

  /// Pan frío bags on hand by variant id. When the catalog has a bag
  /// product, day-old bread is sold only in bags: the second tab becomes
  /// "Pan frío" and lists the bags at their own price.
  final Map<String, int> bagStock;

  @override
  ConsumerState<ProductGridScreen> createState() => _ProductGridScreenState();
}

class _ProductGridScreenState extends ConsumerState<ProductGridScreen> {
  String? _categoryId;
  String _query = '';
  bool _dayOld = false;

  /// Day-old pieces on hand of [p], when it has a day-old discount.
  int _dayOldOf(GridProduct p) => p.dayOldBp == null
      ? 0
      : p.variants.fold(0, (a, v) => a + (widget.dayOldStock[v.id] ?? 0));

  /// Bags on hand of a bag product.
  int _bagsOf(GridProduct p) =>
      p.variants.fold(0, (a, v) => a + (widget.bagStock[v.id] ?? 0));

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
        // Pan frío in bags: no single day-old pieces, the tab lists the
        // bags and stays while the catalog has one.
        final bags = c.products.any((p) => p.isBag);
        final dayOldTotal = bags
            ? c.products.where((p) => p.isBag).fold(0, (a, p) => a + _bagsOf(p))
            : c.products.fold(0, (a, p) => a + _dayOldOf(p));
        // The tab leaves when the last day-old piece is sold.
        final dayOld = _dayOld && (bags || dayOldTotal > 0);
        final inCategory = [
          for (final p in c.products)
            if ((_categoryId == null || p.categoryId == _categoryId) &&
                (bags ? p.isBag == dayOld : !dayOld || _dayOldOf(p) > 0))
              p,
        ];
        final shown = searchProducts(inCategory, _query);
        int countOf(GridProduct p, Map<String, int> m) =>
            p.variants.fold(0, (a, v) => a + (m[v.id] ?? 0));

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (bags || dayOldTotal > 0) ...[
                _FreshDayOldSwitch(
                  dayOld: dayOld,
                  dayOldCount: dayOldTotal,
                  bags: bags,
                  onChanged: (v) => setState(() => _dayOld = v),
                ),
                const SizedBox(height: 12),
              ],
              if (dayOld) ...[
                Container(
                  key: const Key('grid-dayold-banner'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _DayOld.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _DayOld.border),
                  ),
                  child: Text(
                    bags ? l10n.gridBagsBanner : l10n.gridDayOldBanner,
                    style: const TextStyle(color: _DayOld.ink, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 12),
              ],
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
                          onTicket: countOf(
                            shown[i],
                            dayOld && !bags
                                ? widget.onTicketDayOld
                                : widget.onTicket,
                          ),
                          dayOldLeft: dayOld && !bags
                              ? _dayOldOf(shown[i])
                              : null,
                          bagsLeft: shown[i].isBag ? _bagsOf(shown[i]) : null,
                          // A bag is a normal sale at its own price.
                          onTap: widget.onProductTap == null
                              ? null
                              : () => widget.onProductTap!(
                                  shown[i],
                                  dayOld: dayOld && !bags,
                                ),
                          onLongPress: widget.onProductLongPress == null
                              ? null
                              : () => widget.onProductLongPress!(
                                  shown[i],
                                  dayOld: dayOld && !bags,
                                ),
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
    this.dayOldLeft,
    this.bagsLeft,
    this.onTap,
    this.onLongPress,
  });

  final GridProduct product;
  final String? color;
  final bool showPhoto;
  final int onTicket;

  /// Set on the "Día anterior" tab: pieces left, and the card shows the
  /// discounted price next to the full one.
  final int? dayOldLeft;

  /// Set on a pan frío bag: bags left.
  final int? bagsLeft;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final dayOld = dayOldLeft != null && product.dayOldBp != null;
    final price = formatCents(
      dayOld
          ? dayOldPrice(product.lowestPriceCents, product.dayOldBp!)
          : product.lowestPriceCents,
    );
    final countColor = dayOld ? _DayOld.accent : scheme.primary;
    final radius = BorderRadius.circular(16);
    return Material(
      key: Key('grid-tile-${product.id}'),
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: onTicket > 0
              ? countColor
              : dayOld
              ? _DayOld.border
              : scheme.outlineVariant,
          width: onTicket > 0 || dayOld ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () {},
        onLongPress: onLongPress,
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
                          color:
                              tillHexColor(color) ??
                              scheme.surfaceContainerHighest,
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          product.hasPriceRange
                              ? l10n.gridPriceFrom(price)
                              : price,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: dayOld
                                ? _DayOld.ink
                                : Color.lerp(scheme.primary, Colors.black, 0.2),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (dayOld) ...[
                        const SizedBox(width: 6),
                        Text(
                          formatCents(product.lowestPriceCents),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF8A847C),
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (bagsLeft != null)
                    Text(
                      l10n.gridBagsLeft(bagsLeft!),
                      key: Key('grid-bags-left-${product.id}'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: _DayOld.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (dayOld)
                    Text(
                      l10n.gridDayOldLeft(dayOldLeft!),
                      key: Key('grid-dayold-left-${product.id}'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: _DayOld.ink,
                        fontWeight: FontWeight.w600,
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
                    color: countColor,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(color: Color(0x33000000), blurRadius: 6),
                    ],
                  ),
                  child: Text(
                    onTicket.toString(),
                    style: const TextStyle(
                      color: Colors.white,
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

/// The amber of everything day-old on the till.
abstract final class _DayOld {
  static const accent = Color(0xFFC98A12);
  static const bg = Color(0xFFFDF3DC);
  static const border = Color(0xFFE9C46A);
  static const ink = Color(0xFF7A5208);
}

/// "Frescos | Día anterior (14)": the till sells fresh by default; the
/// second tab lists only what has day-old pieces, already discounted.
class _FreshDayOldSwitch extends StatelessWidget {
  const _FreshDayOldSwitch({
    required this.dayOld,
    required this.dayOldCount,
    required this.onChanged,
    this.bags = false,
  });

  final bool dayOld;
  final int dayOldCount;

  /// "Pan frío" with bags in place of "Día anterior" with pieces.
  final bool bags;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    Widget tab(bool value, Widget child, Key key) => Expanded(
      child: Material(
        color: dayOld == value ? Colors.white : Colors.transparent,
        elevation: dayOld == value ? 1 : 0,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(10),
          onTap: () => onChanged(value),
          child: SizedBox(height: 44, child: Center(child: child)),
        ),
      ),
    );
    final label = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: dayOld ? const Color(0xFF6B655E) : const Color(0xFF1D1B19),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        // «Novedades» rings the Pan frío tab here.
        key: TourTargets.of('till.bags'),
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFECE9E4),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            tab(
              false,
              Text(l10n.gridFresh, style: label),
              const Key('grid-mode-fresh'),
            ),
            const SizedBox(width: 4),
            tab(
              true,
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      bags ? l10n.gridBags : l10n.gridDayOld,
                      overflow: TextOverflow.ellipsis,
                      style: label.copyWith(
                        color: dayOld ? _DayOld.ink : const Color(0xFF6B655E),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: _DayOld.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      dayOldCount.toString(),
                      key: const Key('grid-dayold-count'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const Key('grid-mode-dayold'),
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
