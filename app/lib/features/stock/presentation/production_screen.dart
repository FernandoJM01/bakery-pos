import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../orders/data/orders_repository.dart';
import '../../sale/domain/ticket.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../data/stock_repository.dart';
import '../domain/stock_math.dart';
import 'inventory_panel.dart';

/// Pieces at or under this count as "por agotarse".
const lowStockAt = 3;

const _ink = Color(0xFF1D1B19);
const _soft = Color(0xFF6B655E);
const _line = Color(0xFFE6E2DC);
const _bg = Color(0xFFF7F6F4);
const _red = Color(0xFFA1281A);
const _redBg = Color(0xFFFDE7E4);
const _green = Color(0xFF2F5A22);
const _greenBg = Color(0xFFEEF3EA);
const _blue = Color(0xFF274B9B);
const _blueBg = Color(0xFFE8EEFB);

/// One day's log; whoever records or undoes invalidates it.
final productionLogProvider = FutureProvider.family<BakeLog, String>(
  (ref, day) => ref
      .watch(stockRepositoryProvider)
      .productionLog(day, ref.read(saleClockProvider)()),
);

/// "2", "½", "2½".
String formatUnitQty(double q) {
  final whole = q.floor();
  final half = q - whole >= 0.5;
  if (!half) return whole.toString();
  return whole == 0 ? '½' : '$whole½';
}

/// "charola" → "charolas", "media charola" → "medias charolas", "bolsa de
/// 10" → "bolsas de 10"; one stays as it is, in lower case.
String unitLabel(String name, double qty) {
  final lower = name.toLowerCase();
  if (qty <= 1) return lower;
  const keep = {'de', 'del', 'con', 'y', 'a'};
  return lower
      .split(' ')
      .map((w) {
        if (w.isEmpty || keep.contains(w) || RegExp(r'\d').hasMatch(w)) {
          return w;
        }
        return RegExp(r'[aeiouáéíóú]$').hasMatch(w) ? '${w}s' : '${w}es';
      })
      .join(' ');
}

/// The units a product offers in Registrar: its own, or the old pieces per
/// tray as "Charola" until the catalog is pulled again.
List<BakeUnit> unitsOf(GridProduct p, GridVariant v) {
  if (p.productionUnits.isNotEmpty) return p.productionUnits;
  final tray = v.unitsPerTray;
  return tray == null || tray < 2
      ? const []
      : [BakeUnit(name: 'Charola', pieces: tray, isDefault: true)];
}

/// Producción (M20 design): Producir, Historial and, for managers,
/// Inventario.
class ProductionScreen extends ConsumerWidget {
  const ProductionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(tillSessionProvider);
    final inventory =
        session?.hasPermission('stock.waste') == true ||
        session?.hasPermission('stock.count_adjust') == true;
    return DefaultTabController(
      length: inventory ? 3 : 2,
      child: ColoredBox(
        color: _bg,
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                tabs: [
                  Tab(key: const Key('tab-production'), text: l10n.prodTabMake),
                  Tab(key: const Key('tab-history'), text: l10n.prodTabHistory),
                  if (inventory)
                    Tab(
                      key: const Key('tab-inventory'),
                      text: l10n.stockInventory,
                    ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  const ProductionGrid(),
                  const ProductionHistory(),
                  if (inventory) const InventoryPanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A variant as a card on Producir.
class _Item {
  _Item(this.product, this.variant);
  final GridProduct product;
  final GridVariant variant;

  String get name => product.variants.length == 1
      ? product.name
      : '${product.name} · ${variant.name}';
}

class ProductionGrid extends ConsumerStatefulWidget {
  const ProductionGrid({super.key});

  @override
  ConsumerState<ProductionGrid> createState() => _ProductionGridState();
}

class _ProductionGridState extends ConsumerState<ProductionGrid> {
  String _query = '';
  String? _categoryId;
  bool _onlyLow = false;

  Future<void> _enter(_Item item) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final stock = ref.read(stockViewProvider).value ?? const {};
    final day = localDayOf(ref.read(saleClockProvider)());
    final log = ref.read(productionLogProvider(day)).value;
    final today = log?.totals
        .where((t) => t.variantId == item.variant.id)
        .fold(0, (a, t) => a + t.produced);
    final pick = await showDialog<_Registration>(
      context: context,
      builder: (_) => RegisterProductionDialog(
        name: item.name,
        product: item.product,
        units: unitsOf(item.product, item.variant),
        onHand: stock[item.variant.id]?.onHand ?? 0,
        bakedToday: today ?? 0,
      ),
    );
    final staff = ref.read(tillSessionProvider)?.staff;
    if (pick == null || staff == null) return;
    await ref
        .read(stockRepositoryProvider)
        .produce(
          variantId: item.variant.id,
          quantity: pick.pieces,
          staffId: staff.id,
          now: ref.read(saleClockProvider)(),
          unitName: pick.unit?.name,
          unitPieces: pick.unit?.pieces,
          unitQty: pick.unit == null ? null : pick.qty,
          note: pick.note,
        );
    ref
      ..invalidate(stockViewProvider)
      ..invalidate(productionLogProvider(day));
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.stockProduced(item.name, pick.pieces))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final catalog = ref.watch(tillCatalogProvider);
    final stock = ref.watch(stockViewProvider).value ?? const {};
    final orders = ref.watch(orderTotalsProvider).value ?? const {};
    final day = localDayOf(ref.watch(saleClockProvider)());
    final log = ref.watch(productionLogProvider(day)).value;

    return catalog.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(child: Text(l10n.gridEmpty)),
      data: (c) {
        final colors = {for (final cat in c.categories) cat.id: cat.color};
        final all = [
          for (final p in c.products)
            for (final v in p.variants) _Item(p, v),
        ];
        int onHand(_Item i) => stock[i.variant.id]?.onHand ?? 0;
        final low = all.where((i) => onHand(i) <= lowStockAt).length;
        final q = foldForSearch(_query.trim());
        final shown = [
          for (final i in all)
            if ((_categoryId == null || i.product.categoryId == _categoryId) &&
                (!_onlyLow || onHand(i) <= lowStockAt) &&
                (q.isEmpty || foldForSearch(i.name).contains(q)))
              i,
        ];
        final bakedToday = log?.totals.fold(0, (a, t) => a + t.produced) ?? 0;
        final entriesToday =
            log?.entries.where((e) => e.undoneAt == null).length ?? 0;
        final ordered = orders.values.fold(0, (a, o) => a + o.quantity);
        BakeEntry? lastOf(String variantId) => log?.entries
            .where((e) => e.variantId == variantId && e.undoneAt == null)
            .firstOrNull;

        // A phone (M31): figures and filters scroll sideways in one row.
        final compact = MediaQuery.sizeOf(context).width < 600;
        final stats = [
          _Stat(
            key: const Key('prod-stat-baked'),
            title: l10n.prodBakedToday,
            value: bakedToday.toString(),
            sub: l10n.prodBakedTodaySub(entriesToday),
          ),
          _Stat(
            key: const Key('prod-stat-low'),
            title: l10n.prodLow,
            value: low.toString(),
            sub: l10n.prodLowSub(lowStockAt),
            color: _red,
            background: const Color(0xFFFDF1EF),
          ),
          _Stat(
            key: const Key('prod-stat-orders'),
            title: l10n.prodOrders,
            value: ordered.toString(),
            sub: l10n.prodOrdersSub(orders.length),
            color: _blue,
            background: const Color(0xFFEEF2FC),
          ),
        ];
        final search = TextField(
          key: const Key('prod-search'),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: l10n.prodSearch,
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (v) => setState(() => _query = v),
        );
        final pills = [
          for (final cat in [null, ...c.categories])
            _Pill(
              key: Key('prod-cat-${cat?.id ?? 'all'}'),
              label: cat?.name ?? l10n.gridAll,
              selected: _categoryId == cat?.id,
              onTap: () => setState(() => _categoryId = cat?.id),
            ),
          _Pill(
            key: const Key('prod-only-low'),
            label: l10n.prodOnlyLow,
            selected: _onlyLow,
            color: _red,
            onTap: () => setState(() => _onlyLow = !_onlyLow),
          ),
        ];

        return ListView(
          padding: compact
              ? const EdgeInsets.fromLTRB(12, 12, 12, 24)
              : const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            if (compact) ...[
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: stats.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => SizedBox(width: 160, child: stats[i]),
                ),
              ),
              const SizedBox(height: 12),
              search,
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  key: const Key('prod-pills-row'),
                  scrollDirection: Axis.horizontal,
                  itemCount: pills.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => Center(child: pills[i]),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  for (final (i, st) in stats.indexed) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(child: st),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(width: 280, child: search),
                  ...pills,
                ],
              ),
            ],
            const SizedBox(height: 14),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(child: Text(l10n.gridNoMatches)),
              )
            else
              GridView.builder(
                key: const Key('production-grid'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 230,
                  mainAxisSpacing: compact ? 10 : 12,
                  crossAxisSpacing: compact ? 10 : 12,
                  mainAxisExtent: 228,
                ),
                itemCount: shown.length,
                itemBuilder: (context, i) {
                  final item = shown[i];
                  final last = lastOf(item.variant.id);
                  return _ProduceCard(
                    key: Key('produce-${item.variant.id}'),
                    item: item,
                    color: tillHexColor(colors[item.product.categoryId]),
                    onHand: onHand(item),
                    ordered: orders[item.variant.id]?.quantity ?? 0,
                    bakedToday:
                        log?.totals
                            .where((t) => t.variantId == item.variant.id)
                            .fold<int>(0, (a, t) => a + t.produced) ??
                        0,
                    last: last == null ? null : entryAmount(l10n, last),
                    onTap: () => _enter(item),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

/// "2 charolas", "½ charola", "14 piezas".
String entryAmount(AppLocalizations l10n, BakeEntry e) =>
    e.unitName == null || e.unitQty == null
    ? l10n.prodPieces(e.pieces)
    : l10n.prodQtyUnit(
        formatUnitQty(e.unitQty!),
        unitLabel(e.unitName!, e.unitQty!),
      );

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.title,
    required this.value,
    required this.sub,
    this.color = _ink,
    this.background = Colors.white,
  });

  final String title;
  final String value;
  final String sub;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color == _ink ? _line : color.withAlpha(60)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color == _ink ? const Color(0xFF4A4540) : color,
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                sub,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  color: color == _ink ? _soft : color,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = _ink,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? color : Colors.white,
    shape: StadiumBorder(side: BorderSide(color: selected ? color : _line)),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : (color == _ink ? _ink : color),
          ),
        ),
      ),
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {required this.color, required this.background});

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  );
}

class _ProduceCard extends StatelessWidget {
  const _ProduceCard({
    super.key,
    required this.item,
    required this.color,
    required this.onHand,
    required this.ordered,
    required this.bakedToday,
    required this.last,
    required this.onTap,
  });

  final _Item item;
  final Color? color;
  final int onHand;
  final int ordered;
  final int bakedToday;
  final String? last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final low = onHand <= lowStockAt;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: low ? const Color(0xFFE3A49A) : _line,
          width: low ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: TillPhotoSlot(
                    photoId: item.variant.photoId ?? item.product.photoId,
                    name: item.product.name,
                    color: color ?? const Color(0xFFF3E1C7),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (onHand <= 0)
                    _Tag(l10n.prodSoldOut, color: _red, background: _redBg)
                  else if (low)
                    _Tag(l10n.prodLeft(onHand), color: _red, background: _redBg)
                  else
                    _Tag(
                      l10n.prodInCase(onHand),
                      color: _green,
                      background: _greenBg,
                    ),
                  if (ordered > 0)
                    _Tag(
                      l10n.prodOrderBadge(ordered),
                      color: _blue,
                      background: _blueBg,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    l10n.prodTodayPlus(bakedToday),
                    style: const TextStyle(fontSize: 12.5, color: _soft),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      last == null ? l10n.prodLastNone : l10n.prodLast(last!),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: _soft),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Registration {
  const _Registration({
    required this.pieces,
    required this.unit,
    required this.qty,
    required this.note,
  });

  final int pieces;
  final BakeUnit? unit;
  final double qty;
  final String note;
}

/// Registrar producción (M20 design): pick the unit the baker counted in,
/// set how many with − / +, quick amounts or the keypad, and see the
/// pieces before saving.
class RegisterProductionDialog extends StatefulWidget {
  const RegisterProductionDialog({
    super.key,
    required this.name,
    required this.product,
    required this.units,
    required this.onHand,
    required this.bakedToday,
  });

  final String name;
  final GridProduct product;
  final List<BakeUnit> units;
  final int onHand;
  final int bakedToday;

  @override
  State<RegisterProductionDialog> createState() =>
      _RegisterProductionDialogState();
}

class _RegisterProductionDialogState extends State<RegisterProductionDialog> {
  /// Null is Pieza.
  late BakeUnit? _unit =
      widget.units.where((u) => u.isDefault).firstOrNull ??
      widget.units.firstOrNull;
  double _qty = 0;

  /// The keypad's digits; typing replaces the amount.
  String _typed = '';
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  int get _pieces => (_qty * (_unit?.pieces ?? 1)).round();

  List<double> get _quick =>
      _unit == null ? const [6, 12, 24, 36, 48] : const [0.5, 1, 2, 3, 4, 6];

  void _set(double q) => setState(() {
    _qty = q < 0 ? 0 : q;
    _typed = '';
  });

  void _key(String k) => setState(() {
    if (k == 'back') {
      _typed = _typed.isEmpty ? '' : _typed.substring(0, _typed.length - 1);
    } else if (k == 'half') {
      if (_unit == null || _typed.contains('.')) return;
      _typed = '${_typed.isEmpty ? '0' : _typed}.5';
    } else {
      if (_typed.contains('.') || _typed.length >= 4) return;
      _typed = _typed == '0' ? k : _typed + k;
    }
    _qty = double.tryParse(_typed) ?? 0;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final pieces = _pieces;
    final qtyText = formatUnitQty(_qty);
    final amount = _unit == null
        ? l10n.prodPieces(pieces)
        : l10n.prodQtyUnit(qtyText, unitLabel(_unit!.name, _qty));
    const label = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Color(0xFF4A4540),
    );

    Widget unitButton(BakeUnit? u) {
      final on = _unit == u;
      return SizedBox(
        height: 64,
        child: OutlinedButton(
          key: Key('unit-${u?.name ?? 'pieza'}'),
          onPressed: () => setState(() {
            _unit = u;
            _qty = u == null ? _qty.roundToDouble() : _qty;
            _typed = '';
          }),
          style: OutlinedButton.styleFrom(
            backgroundColor: on ? scheme.primaryContainer : Colors.white,
            side: BorderSide(
              color: on ? scheme.primary : _line,
              width: on ? 2 : 1,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                u?.name ?? l10n.prodPieceUnit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: on ? scheme.onPrimaryContainer : _ink,
                ),
              ),
              Text(
                l10n.prodPieces(u?.pieces ?? 1),
                style: const TextStyle(fontSize: 12, color: _soft),
              ),
            ],
          ),
        ),
      );
    }

    Widget pad(String k, Widget child) => SizedBox(
      height: 56,
      child: TextButton(
        key: Key('prod-key-$k'),
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFF2F0EC),
          foregroundColor: _ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        onPressed: k == 'half' && _unit == null ? null : () => _key(k),
        child: child,
      ),
    );

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.prodCountIn, style: label),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, c) {
            final all = [null, ...widget.units];
            final perRow = all.length <= 4 ? all.length : 4;
            final w = (c.maxWidth - 8 * (perRow - 1)) / perRow;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final u in all) SizedBox(width: w, child: unitButton(u)),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _line),
          ),
          child: Row(
            children: [
              _RoundButton(
                key: const Key('qty-minus'),
                icon: Icons.remove,
                semanticLabel: l10n.prodLess,
                onTap: _qty <= 0
                    ? null
                    : () => _set(_qty - (_qty > 0 && _qty < 1 ? _qty : 1)),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      qtyText,
                      key: const Key('prod-qty'),
                      style: const TextStyle(
                        fontSize: 56,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _unit == null
                          ? l10n.prodPieceUnit.toLowerCase()
                          : unitLabel(_unit!.name, _qty == 0 ? 2 : _qty),
                      style: const TextStyle(fontSize: 16, color: _soft),
                    ),
                  ],
                ),
              ),
              _RoundButton(
                key: const Key('qty-plus'),
                icon: Icons.add,
                semanticLabel: l10n.prodMore,
                onTap: () => _set(_qty + 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final q in _quick)
              ChoiceChip(
                key: Key('quick-${formatUnitQty(q)}'),
                label: Text(formatUnitQty(q)),
                selected: _qty == q,
                onSelected: (_) => _set(q),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          key: const Key('prod-total'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _greenBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCFE0C6)),
          ),
          child: Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 15, color: _green),
              children: [
                TextSpan(
                  text: l10n.prodEquals(pieces),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: l10n.prodEqualsRest),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(l10n.prodNote, style: label),
        const SizedBox(height: 6),
        TextField(
          key: const Key('prod-note'),
          controller: _note,
          maxLength: 200,
          decoration: InputDecoration(
            hintText: l10n.prodNoteHint,
            counterText: '',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.prodTypeNumber, style: label),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.6,
          children: [
            for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
              pad(d, Text(d)),
            pad('half', Text(formatUnitQty(0.5))),
            pad('0', Text(formatUnitQty(0))),
            pad(
              'back',
              Icon(Icons.backspace_outlined, semanticLabel: l10n.prodErase),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _line),
          ),
          child: Text(
            l10n.prodTip,
            style: const TextStyle(fontSize: 13, color: Color(0xFF4A4540)),
          ),
        ),
      ],
    );

    return Dialog(
      key: const Key('prod-register'),
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: _bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 820),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 16, 12, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.prodInCaseLine(widget.onHand, widget.bakedToday),
                          style: const TextStyle(fontSize: 13, color: _soft),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonCancel,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: LayoutBuilder(
                  builder: (context, c) => c.maxWidth < 720
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [left, const SizedBox(height: 16), right],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: left),
                            const SizedBox(width: 24),
                            SizedBox(width: 300, child: right),
                          ],
                        ),
                ),
              ),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.prodUndoHint,
                      style: const TextStyle(fontSize: 13, color: _soft),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.commonCancel),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 56,
                    child: FilledButton(
                      key: const Key('prod-save'),
                      onPressed: pieces < 1 || pieces > 9999
                          ? null
                          : () => Navigator.of(context).pop(
                              _Registration(
                                pieces: pieces,
                                unit: _unit,
                                qty: _qty,
                                note: _note.text,
                              ),
                            ),
                      child: Text(
                        _unit == null
                            ? l10n.prodRegisterPieces(pieces)
                            : l10n.prodRegister(amount, pieces),
                      ),
                    ),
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

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 72,
    height: 72,
    child: IconButton.filledTonal(
      onPressed: onTap,
      iconSize: 30,
      icon: Icon(icon, semanticLabel: semanticLabel),
    ),
  );
}

/// Historial (M20 design): a day's entries, newest first, with undo for
/// the baker's own in 5 minutes and corrections for managers.
class ProductionHistory extends ConsumerStatefulWidget {
  const ProductionHistory({super.key});

  @override
  ConsumerState<ProductionHistory> createState() => _ProductionHistoryState();
}

class _ProductionHistoryState extends ConsumerState<ProductionHistory> {
  String? _day;
  String? _baker;
  String? _variant;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // The undo buttons count down.
    _tick = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _undo(BakeEntry e, {String? reason}) async {
    final staff = ref.read(tillSessionProvider)?.staff;
    if (staff == null) return;
    await ref
        .read(stockRepositoryProvider)
        .undoProduction(
          entry: e,
          staffId: staff.id,
          reason: reason,
          now: ref.read(saleClockProvider)(),
        );
    ref
      ..invalidate(stockViewProvider)
      ..invalidate(productionLogProvider(_day!));
  }

  Future<void> _correct(BakeEntry e) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _CorrectDialog(entry: e),
    );
    if (reason != null) await _undo(e, reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final now = ref.watch(saleClockProvider)();
    final today = localDayOf(now);
    final yesterday = daysBefore(today, 1);
    final day = _day ??= today;
    final session = ref.watch(tillSessionProvider);
    final me = session?.staff.id ?? '';
    final manager = session?.hasPermission('stock.count_adjust') == true;
    final log = ref.watch(productionLogProvider(day));

    return log.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(child: Text(l10n.prodNoEntries)),
      data: (log) {
        final bakers = {for (final e in log.entries) e.staffId: e.staffName};
        final products = {for (final e in log.entries) e.variantId: e.name};
        final shown = [
          for (final e in log.entries)
            if ((_baker == null || e.staffId == _baker) &&
                (_variant == null || e.variantId == _variant))
              e,
        ];
        final pieces = shown
            .where((e) => e.undoneAt == null)
            .fold(0, (a, e) => a + e.pieces);
        return ListView(
          key: const Key('prod-history'),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _Pill(
                  key: const Key('hist-today'),
                  label: l10n.prodToday,
                  selected: day == today,
                  onTap: () => setState(() => _day = today),
                ),
                _Pill(
                  key: const Key('hist-yesterday'),
                  label: l10n.prodYesterday,
                  selected: day == yesterday,
                  onTap: () => setState(() => _day = yesterday),
                ),
                _Pill(
                  key: const Key('hist-date'),
                  label: day == today || day == yesterday
                      ? l10n.prodPickDate
                      : _shortDate(day),
                  selected: day != today && day != yesterday,
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.parse(day),
                      firstDate: DateTime.parse(daysBefore(today, 365)),
                      lastDate: DateTime.parse(today),
                    );
                    if (d != null) setState(() => _day = localDayOf(d));
                  },
                ),
                const SizedBox(width: 16),
                _Filter(
                  key: const Key('hist-baker'),
                  allLabel: l10n.prodAllBakers,
                  value: _baker,
                  options: bakers,
                  onChanged: (v) => setState(() => _baker = v),
                ),
                _Filter(
                  key: const Key('hist-product'),
                  allLabel: l10n.prodAllProducts,
                  value: _variant,
                  options: products,
                  onChanged: (v) => setState(() => _variant = v),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!log.online)
              Container(
                key: const Key('hist-offline'),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF0D9A3)),
                ),
                child: Text(
                  l10n.prodOffline,
                  style: const TextStyle(color: Color(0xFF6B4D0F)),
                ),
              ),
            LayoutBuilder(
              builder: (context, c) {
                final list = Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        color: const Color(0xFFFAF9F7),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Text(
                              l10n.prodLogTitle(_shortDate(day)),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              l10n.prodLogCount(shown.length, pieces),
                              key: const Key('hist-count'),
                              style: const TextStyle(color: _soft),
                            ),
                          ],
                        ),
                      ),
                      if (shown.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(child: Text(l10n.prodNoEntries)),
                        ),
                      for (final e in shown)
                        _EntryRow(
                          entry: e,
                          canUndo: e.undoableBy(me, now),
                          minutesLeft:
                              ((BakeEntry.undoWindow -
                                          now.difference(e.occurredAt))
                                      .inSeconds +
                                  59) ~/
                              60,
                          canCorrect:
                              manager &&
                              e.undoneAt == null &&
                              !e.undoableBy(me, now),
                          onUndo: () => _undo(e),
                          onCorrect: () => _correct(e),
                        ),
                    ],
                  ),
                );
                final side = _Totals(log: log);
                if (c.maxWidth < 900) {
                  return Column(
                    children: [list, const SizedBox(height: 16), side],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: list),
                    const SizedBox(width: 16),
                    SizedBox(width: 340, child: side),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// "11 dic".
String _shortDate(String day) {
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final d = DateTime.parse(day);
  return '${d.day} ${months[d.month - 1]}';
}

String _hm(DateTime d) {
  final t = d.toLocal();
  return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _Filter extends StatelessWidget {
  const _Filter({
    super.key,
    required this.allLabel,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String allLabel;
  final String? value;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: _line),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String?>(
        value: options.containsKey(value) ? value : null,
        items: [
          DropdownMenuItem(value: null, child: Text(allLabel)),
          for (final e in options.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: onChanged,
      ),
    ),
  );
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry,
    required this.canUndo,
    required this.minutesLeft,
    required this.canCorrect,
    required this.onUndo,
    required this.onCorrect,
  });

  final BakeEntry entry;
  final bool canUndo;
  final int minutesLeft;
  final bool canCorrect;
  final VoidCallback onUndo;
  final VoidCallback onCorrect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final e = entry;
    final undone = e.undoneAt != null;
    final strike = undone
        ? const TextStyle(decoration: TextDecoration.lineThrough, color: _soft)
        : const TextStyle();
    return Container(
      key: Key('entry-${e.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0EDE8))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(
              _hm(e.occurredAt),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          CircleAvatar(
            radius: 17,
            backgroundColor: const Color(0xFFF2F0EC),
            child: Text(
              e.staffName.isEmpty ? '·' : e.staffName.substring(0, 1),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    style: strike,
                    children: [
                      TextSpan(
                        text: e.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(
                        text: l10n.prodEntryRest(
                          entryAmount(l10n, e),
                          e.staffName,
                        ),
                      ),
                    ],
                  ),
                ),
                if (e.note != null)
                  Text(
                    l10n.prodNoteLine(e.note!),
                    style: const TextStyle(fontSize: 12.5, color: _soft),
                  ),
                if (undone)
                  Text(
                    e.undoReason == null
                        ? l10n.prodUndoneBy(e.undoneByName ?? '')
                        : l10n.prodCorrectedBy(
                            e.undoneByName ?? '',
                            e.undoReason!,
                          ),
                    key: Key('entry-undone-${e.id}'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF8E3714),
                    ),
                  ),
                if (e.pending)
                  Text(
                    l10n.prodPending,
                    style: const TextStyle(fontSize: 12, color: _soft),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              l10n.prodPiecesPlus(e.pieces),
              textAlign: TextAlign.right,
              style: strike.copyWith(
                fontWeight: FontWeight.w700,
                color: undone ? _soft : _green,
              ),
            ),
          ),
          SizedBox(
            width: 150,
            child: Align(
              alignment: Alignment.centerRight,
              child: canUndo
                  ? OutlinedButton(
                      key: Key('undo-${e.id}'),
                      onPressed: onUndo,
                      child: Text(l10n.prodUndo(minutesLeft)),
                    )
                  : canCorrect
                  ? TextButton(
                      key: Key('correct-${e.id}'),
                      onPressed: onCorrect,
                      child: Text(l10n.prodCorrect),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.log});

  final BakeLog log;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const head = TextStyle(fontSize: 12, color: _soft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('hist-totals'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.prodByProduct,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(),
                  1: IntrinsicColumnWidth(),
                  2: IntrinsicColumnWidth(),
                },
                children: [
                  TableRow(
                    children: [
                      Text(l10n.prodProduct, style: head),
                      Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: Text(l10n.prodBaked, style: head),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: Text(l10n.prodSold, style: head),
                      ),
                    ],
                  ),
                  for (final t in log.totals)
                    TableRow(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(t.name),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 14, top: 6),
                          child: Text(
                            t.produced.toString(),
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 14, top: 6),
                          child: Text(
                            log.online ? t.sold.toString() : '—',
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.prodRules,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.prodRule1,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF4A4540),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.prodRule2,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF4A4540),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CorrectDialog extends StatefulWidget {
  const _CorrectDialog({required this.entry});

  final BakeEntry entry;

  @override
  State<_CorrectDialog> createState() => _CorrectDialogState();
}

class _CorrectDialogState extends State<_CorrectDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      key: const Key('prod-correct'),
      title: Text(l10n.prodCorrectTitle),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.prodCorrectBody(widget.entry.pieces, widget.entry.name)),
            const SizedBox(height: 12),
            TextField(
              key: const Key('prod-correct-reason'),
              controller: _reason,
              autofocus: true,
              maxLength: 200,
              decoration: InputDecoration(labelText: l10n.prodReason),
              onChanged: (_) => setState(() {}),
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
          key: const Key('prod-correct-save'),
          onPressed: _reason.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_reason.text.trim()),
          child: Text(l10n.prodRemove),
        ),
      ],
    );
  }
}
