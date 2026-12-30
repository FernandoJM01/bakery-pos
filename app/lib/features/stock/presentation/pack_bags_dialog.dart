import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../sale/domain/ticket.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../data/stock_repository.dart';
import '../domain/stock_math.dart';
import 'inventory_panel.dart' show bigWaste;

const _ink = Color(0xFF1D1B19);
const _soft = Color(0xFF6B655E);
const _line = Color(0xFFE6E2DC);
const _accent = Color(0xFFC2410C);
const _accentInk = Color(0xFF9A3412);
const _accentBg = Color(0xFFFFF7ED);
const _accentLine = Color(0xFFFED7AA);
const _warnBg = Color(0xFFFEF3C7);

/// The bag products in the catalog, first one first.
List<GridProduct> bagProducts(TillCatalog? c) => [
  for (final p in c?.products ?? const <GridProduct>[])
    if (p.isBag) p,
];

/// One variant with pieces from before today, for the packing list.
class PackRow {
  PackRow({required this.variantId, required this.name, required this.left})
    : qty = left;

  final String variantId;
  final String name;

  /// Pieces from before today on hand.
  final int left;

  /// Pieces going into bags.
  int qty;
}

/// Pieces baked before [today] by variant, bags left out: what can become
/// pan frío. A shortage (pieces sold with no lot) comes off them first.
List<PackRow> packRows(
  TillCatalog? catalog,
  Map<String, VariantStock> stock,
  String today,
) {
  final out = <PackRow>[];
  for (final p in catalog?.products ?? const <GridProduct>[]) {
    if (p.isBag) continue;
    for (final v in p.variants) {
      final s = stock[v.id];
      if (s == null) continue;
      final old = s.lots
          .where((l) => l.producedOn.compareTo(today) < 0)
          .fold(0, (a, l) => a + l.left);
      final left = old - s.short;
      if (left <= 0) continue;
      final name = p.variants.length == 1 || v.name.isEmpty || v.name == 'Pieza'
          ? p.name
          : '${p.name} · ${v.name}';
      out.add(PackRow(variantId: v.id, name: name, left: left));
    }
  }
  out.sort((a, b) => a.name.compareTo(b.name));
  return out;
}

/// Leaves out the last pieces so what is chosen fills whole bags.
void fillWholeBags(List<PackRow> rows, int size) {
  for (final r in rows) {
    r.qty = r.left;
  }
  var extra = rows.fold(0, (a, r) => a + r.qty) % size;
  for (final r in rows.reversed) {
    if (extra == 0) break;
    final off = r.qty < extra ? r.qty : extra;
    r.qty -= off;
    extra -= off;
  }
}

/// Armar bolsas de pan frío (approved 30 Dec 2026): yesterday's pieces of
/// any bread go into bags of [GridProduct.packSize]; what does not fill a
/// bag goes to merma as Sin vender. Works offline like the rest of stock.
class PackBagsDialog extends ConsumerStatefulWidget {
  const PackBagsDialog({super.key});

  @override
  ConsumerState<PackBagsDialog> createState() => _PackBagsDialogState();
}

class _PackBagsDialogState extends ConsumerState<PackBagsDialog> {
  List<PackRow>? _rows;
  String? _bagId;
  bool _saving = false;

  GridProduct? _bag(List<GridProduct> bags) =>
      bags.where((b) => b.id == _bagId).firstOrNull ?? bags.firstOrNull;

  Future<void> _save(GridProduct bag, int bags, List<PackRow> rows) async {
    final staff = ref.read(tillSessionProvider)?.staff;
    if (staff == null || _saving) return;
    setState(() => _saving = true);
    await ref
        .read(stockRepositoryProvider)
        .pack(
          packVariantId: bag.variants.first.id,
          bags: bags,
          lines: {for (final r in rows) r.variantId: r.qty},
          leftovers: {for (final r in rows) r.variantId: r.left - r.qty},
          staffId: staff.id,
          now: ref.read(saleClockProvider)(),
        );
    ref.invalidate(stockViewProvider);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(l10n.packDone(bags))));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final catalog = ref.watch(tillCatalogProvider).value;
    final stockAsync = ref.watch(stockViewProvider);
    final manager =
        ref.watch(tillSessionProvider)?.hasPermission('stock.count_adjust') ==
        true;
    final bags = bagProducts(catalog);
    final bag = _bag(bags);
    final size = bag?.packSize ?? 4;
    final today = localDayOf(ref.read(saleClockProvider)());
    if (_rows == null && stockAsync.hasValue && catalog != null) {
      _rows = packRows(catalog, stockAsync.value!, today);
      fillWholeBags(_rows!, size);
    }
    final rows = _rows ?? const <PackRow>[];
    final chosen = rows.fold(0, (a, r) => a + r.qty);
    final count = chosen ~/ size;
    final rest = chosen % size;
    final wasted = rows.fold(0, (a, r) => a + r.left - r.qty);
    final tooBig = wasted > bigWaste && !manager;
    final ready =
        bag != null && rest == 0 && (count > 0 || wasted > 0) && !tooBig;

    Widget stepper(PackRow r) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          key: Key('pack-dec-${r.variantId}'),
          tooltip: l10n.packLess,
          onPressed: r.qty > 0 ? () => setState(() => r.qty--) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 48,
          child: Text(
            r.qty.toString(),
            key: Key('pack-qty-${r.variantId}'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.outlined(
          key: Key('pack-inc-${r.variantId}'),
          tooltip: l10n.packMore,
          onPressed: r.qty < r.left ? () => setState(() => r.qty++) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );

    final list = rows.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                l10n.packNothing,
                key: const Key('pack-nothing'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: _soft, fontSize: 15),
              ),
            ),
          )
        : ListView.separated(
            key: const Key('pack-list'),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final r = rows[i];
              return Container(
                key: Key('pack-row-${r.variantId}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            l10n.packLeft(r.left),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: _soft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    stepper(r),
                  ],
                ),
              );
            },
          );

    final summary = Container(
      width: 320,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (bags.length > 1) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final b in bags)
                          ChoiceChip(
                            key: Key('pack-bag-${b.id}'),
                            label: Text(b.name),
                            selected: b.id == bag?.id,
                            onSelected: (_) => setState(() {
                              _bagId = b.id;
                              fillWholeBags(rows, b.packSize ?? 4);
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(l10n.packChosen, style: const TextStyle(color: _soft)),
                  Text(
                    chosen.toString(),
                    key: const Key('pack-chosen'),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _accentBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _accentLine),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.shopping_bag_outlined,
                          color: _accent,
                          size: 36,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.packBags(count),
                                key: const Key('pack-bags'),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: _accentInk,
                                ),
                              ),
                              if (bag != null)
                                Text(
                                  l10n.packBagOf(
                                    size,
                                    formatCents(bag.lowestPriceCents),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: _soft,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (rest > 0) ...[
                    const SizedBox(height: 12),
                    _Note(
                      key: const Key('pack-rest'),
                      text: l10n.packRest(rest, size - rest),
                      background: _warnBg,
                    ),
                  ],
                  if (wasted > 0) ...[
                    const SizedBox(height: 12),
                    _Note(
                      key: const Key('pack-waste'),
                      text: tooBig
                          ? l10n.packWasteManager(wasted, bigWaste)
                          : l10n.packWaste(wasted),
                      background: tooBig ? const Color(0xFFFDE7E4) : _warnBg,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    l10n.packNote,
                    style: const TextStyle(
                      fontSize: 13,
                      color: _soft,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: FilledButton(
              key: const Key('pack-save'),
              style: FilledButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              onPressed: ready && !_saving
                  ? () => _save(bag, count, rows)
                  : null,
              child: Text(
                count > 0
                    ? l10n.packConfirm(count)
                    : l10n.packOnlyWaste(wasted),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: const Color(0xFFF7F6F4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 700),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.packTitle,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        Text(
                          l10n.packSubtitle,
                          style: const TextStyle(fontSize: 13, color: _soft),
                        ),
                      ],
                    ),
                  ),
                  if (rows.isNotEmpty)
                    OutlinedButton(
                      key: const Key('pack-all'),
                      onPressed: () =>
                          setState(() => fillWholeBags(rows, size)),
                      child: Text(l10n.packAll),
                    ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: stockAsync.isLoading && _rows == null
                    ? const Center(child: CircularProgressIndicator())
                    : LayoutBuilder(
                        builder: (context, c) => c.maxWidth < 700
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: list),
                                  const SizedBox(height: 12),
                                  SizedBox(height: 300, child: summary),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: list),
                                  const SizedBox(width: 16),
                                  summary,
                                ],
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.text, required this.background});

  final String text;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13.5, color: _accentInk, height: 1.35),
    ),
  );
}
