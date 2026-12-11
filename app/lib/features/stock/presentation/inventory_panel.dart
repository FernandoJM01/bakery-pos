import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../sale/domain/ticket.dart';
import '../../till_catalog/data/till_catalog_repository.dart';
import '../../till_catalog/presentation/product_grid_screen.dart';
import '../data/stock_repository.dart';

final wasteListProvider = FutureProvider<List<WasteDue>>(
  (ref) => ref.watch(stockRepositoryProvider).wasteList(DateTime.now()),
);

const wasteReasons = ['BURNT', 'DAMAGED', 'EXPIRED', 'UNSOLD'];

/// More than this many pieces in one waste needs a manager (M21).
const bigWaste = 20;

/// Pieces at or under this count as "por agotarse".
const _lowAt = 3;

const _ink = Color(0xFF1D1B19);
const _soft = Color(0xFF6B655E);
const _line = Color(0xFFE6E2DC);
const _bg = Color(0xFFF7F6F4);
const _red = Color(0xFFA1281A);
const _redBg = Color(0xFFFDE7E4);
const _green = Color(0xFF2F5A22);
const _greenBg = Color(0xFFEEF3EA);
const _fresh = Color(0xFF5B8C3E);
const _old = Color(0xFFD9A441);
const _blue = Color(0xFF274B9B);

String wasteReasonLabel(AppLocalizations l10n, String reason) =>
    switch (reason) {
      'BURNT' => l10n.wasteReasonBurnt,
      'EXPIRED' => l10n.wasteReasonExpired,
      'DAMAGED' => l10n.wasteReasonDamaged,
      _ => l10n.wasteReasonUnsold,
    };

String _reasonHint(AppLocalizations l10n, String reason) => switch (reason) {
  'BURNT' => l10n.invReasonBurntHint,
  'EXPIRED' => l10n.invReasonExpiredHint,
  'DAMAGED' => l10n.invReasonDamagedHint,
  _ => l10n.invReasonUnsoldHint,
};

IconData _reasonIcon(String reason) => switch (reason) {
  'BURNT' => Icons.local_fire_department_outlined,
  'EXPIRED' => Icons.event_busy_outlined,
  'DAMAGED' => Icons.broken_image_outlined,
  _ => Icons.shopping_basket_outlined,
};

/// A variant on the till with its product, for cards and pickers.
class _Item {
  _Item(this.product, this.variant);
  final GridProduct product;
  final GridVariant variant;

  String get name => product.variants.length == 1
      ? product.name
      : '${product.name} · ${variant.name}';
}

List<_Item> _items(TillCatalog? c) => [
  for (final p in c?.products ?? const <GridProduct>[])
    for (final v in p.variants) _Item(p, v),
];

/// What is due for waste, one group per variant.
class _DueGroup {
  _DueGroup(this.variantId, this.name);
  final String variantId;
  final String name;
  final lots = <WasteDue>[];
  int get pieces => lots.fold(0, (a, w) => a + w.lot.left);
}

List<_DueGroup> _group(List<WasteDue> due) {
  final out = <String, _DueGroup>{};
  for (final w in due) {
    final name = w.variantName.isEmpty || w.variantName == 'Pieza'
        ? w.productName
        : '${w.productName} · ${w.variantName}';
    out
        .putIfAbsent(w.lot.variantId, () => _DueGroup(w.lot.variantId, name))
        .lots
        .add(w);
  }
  return out.values.toList();
}

/// "3 dic", "3 y 4 dic".
String _days(List<WasteDue> lots) {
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
  final days = {for (final w in lots) w.lot.producedOn}.toList()..sort();
  String one(String d) {
    final t = DateTime.parse(d);
    return '${t.day} ${months[t.month - 1]}';
  }

  if (days.length == 1) return one(days.first);
  final parts = days.map((d) => DateTime.parse(d).day.toString()).toList();
  final last = DateTime.parse(days.last);
  return '${parts.sublist(0, parts.length - 1).join(', ')} y '
      '${parts.last} ${months[last.month - 1]}';
}

/// Inventario on the till (M21 design): summary, waste due by product,
/// waste and counts, and every product's stock as cards. Transfers stay in
/// the back office: they need the server.
class InventoryPanel extends ConsumerStatefulWidget {
  const InventoryPanel({super.key});

  @override
  ConsumerState<InventoryPanel> createState() => _InventoryPanelState();
}

class _InventoryPanelState extends ConsumerState<InventoryPanel> {
  String _query = '';
  String? _categoryId;
  bool _onlyLow = false;

  void _refresh() {
    ref
      ..invalidate(stockViewProvider)
      ..invalidate(wasteListProvider);
  }

  Future<void> _confirm(List<WasteDue> lots) async {
    final staff = ref.read(tillSessionProvider)?.staff;
    if (staff == null) return;
    final repo = ref.read(stockRepositoryProvider);
    final now = ref.read(saleClockProvider)();
    for (final w in lots) {
      await repo.waste(
        variantId: w.lot.variantId,
        quantity: w.lot.left,
        reason: 'EXPIRED',
        lotId: w.lot.id,
        staffId: staff.id,
        now: now,
      );
    }
    _refresh();
  }

  Future<void> _openGroup(_DueGroup g) async {
    final picked = await showDialog<List<WasteDue>>(
      context: context,
      builder: (_) => _DueLotsDialog(group: g),
    );
    if (picked != null && picked.isNotEmpty) await _confirm(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(tillSessionProvider);
    final stock = ref.watch(stockViewProvider).value ?? const {};
    final due = ref.watch(wasteListProvider).value ?? const <WasteDue>[];
    final catalog = ref.watch(tillCatalogProvider).value;
    final mayWaste = session?.hasPermission('stock.waste') == true;
    final mayCount = session?.hasPermission('stock.count_adjust') == true;

    final items = _items(catalog);
    int onHand(_Item i) => stock[i.variant.id]?.onHand ?? 0;
    final fresh = stock.values.fold(0, (a, s) => a + s.fresh);
    final dayOld = stock.values.fold(0, (a, s) => a + s.dayOld);
    final groups = _group(due);
    final duePieces = groups.fold(0, (a, g) => a + g.pieces);
    final low = items.where((i) => onHand(i) <= _lowAt).length;
    final colors = {
      for (final c in catalog?.categories ?? const <GridCategory>[])
        c.id: c.color,
    };
    final q = foldForSearch(_query.trim());
    final shown = [
      for (final i in items)
        if ((_categoryId == null || i.product.categoryId == _categoryId) &&
            (!_onlyLow || onHand(i) <= _lowAt) &&
            (q.isEmpty || foldForSearch(i.name).contains(q)))
          i,
    ];

    Widget action(
      String key,
      IconData icon,
      Color tint,
      String title,
      String sub,
      Widget dialog,
    ) => Expanded(
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: _line),
        ),
        child: InkWell(
          key: Key(key),
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            await showDialog<void>(context: context, builder: (_) => dialog);
            _refresh();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: _ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        sub,
                        style: const TextStyle(fontSize: 12, color: _soft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final dueBox = Container(
      key: const Key('due-list'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.stockWasteList,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l10n.invDueHint,
                        style: const TextStyle(fontSize: 12.5, color: _soft),
                      ),
                    ],
                  ),
                ),
                if (groups.length > 1)
                  FilledButton(
                    key: const Key('due-confirm-all'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _confirm(due),
                    child: Text(l10n.invConfirmAll(duePieces)),
                  ),
              ],
            ),
          ),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                l10n.invNothingDue,
                key: const Key('due-none'),
                style: const TextStyle(color: _green),
              ),
            ),
          for (final g in groups)
            InkWell(
              key: Key('due-${g.variantId}'),
              onTap: () => _openGroup(g),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFF0EDE8))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            l10n.invDueLine(g.pieces, _days(g.lots)),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: _soft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      key: Key('due-confirm-${g.variantId}'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _red,
                        side: const BorderSide(color: Color(0xFFE3A49A)),
                      ),
                      onPressed: () => _confirm(g.lots),
                      child: Text(l10n.invConfirmN(g.pieces)),
                    ),
                  ],
                ),
              ),
            ),
          if (groups.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFF0EDE8))),
              ),
              child: Text(
                l10n.invDueTapHint,
                style: const TextStyle(fontSize: 12.5, color: _soft),
              ),
            ),
        ],
      ),
    );

    final grid = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 220,
              child: TextField(
                key: const Key('inv-search'),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.prodSearch,
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            for (final c in [null, ...?catalog?.categories])
              _Pill(
                key: Key('inv-cat-${c?.id ?? 'all'}'),
                label: c?.name ?? l10n.gridAll,
                selected: _categoryId == c?.id,
                onTap: () => setState(() => _categoryId = c?.id),
              ),
            _Pill(
              key: const Key('inv-only-low'),
              label: l10n.prodLow,
              selected: _onlyLow,
              color: _red,
              onTap: () => setState(() => _onlyLow = !_onlyLow),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const _Dot(_fresh),
            const SizedBox(width: 4),
            Text(
              l10n.stockFresh,
              style: const TextStyle(fontSize: 12, color: _soft),
            ),
            const SizedBox(width: 14),
            const _Dot(_old),
            const SizedBox(width: 4),
            Text(
              l10n.stockDayOld,
              style: const TextStyle(fontSize: 12, color: _soft),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(child: Text(l10n.gridNoMatches)),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 210,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 196,
            ),
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final it = shown[i];
              return _StockCard(
                key: Key('stock-${it.variant.id}'),
                item: it,
                color: tillHexColor(colors[it.product.categoryId]),
                stock: stock[it.variant.id],
              );
            },
          ),
      ],
    );

    return ColoredBox(
      color: _bg,
      child: ListView(
        key: const Key('inventory-panel'),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: _Stat(
                  key: const Key('inv-stat-case'),
                  title: l10n.invInCase,
                  value: (fresh + dayOld).toString(),
                  sub: l10n.invInCaseSub(fresh, dayOld),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(
                  key: const Key('inv-stat-due'),
                  title: l10n.stockWasteList,
                  value: duePieces.toString(),
                  sub: l10n.invDueSub(groups.length),
                  color: duePieces > 0 ? _red : _ink,
                  background: duePieces > 0
                      ? const Color(0xFFFDF1EF)
                      : Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(
                  key: const Key('inv-stat-dayold'),
                  title: l10n.stockDayOld,
                  value: dayOld.toString(),
                  sub: l10n.invDayOldSub,
                  color: const Color(0xFF8A5A0B),
                  background: const Color(0xFFFFF8E8),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(
                  key: const Key('inv-stat-low'),
                  title: l10n.prodLow,
                  value: low.toString(),
                  sub: l10n.prodLowSub(_lowAt),
                ),
              ),
            ],
          ),
          if (mayWaste || mayCount) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (mayWaste)
                  action(
                    'waste-open',
                    Icons.delete_outline,
                    _redBg,
                    l10n.stockRecordWaste,
                    l10n.invWasteSub,
                    const WasteDialog(),
                  ),
                if (mayWaste && mayCount) const SizedBox(width: 12),
                if (mayCount)
                  action(
                    'count-open',
                    Icons.fact_check_outlined,
                    const Color(0xFFE8EEFB),
                    l10n.stockCount,
                    l10n.invCountSub,
                    const StockCountDialog(),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              if (!mayWaste) return grid;
              if (c.maxWidth < 980) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [dueBox, const SizedBox(height: 16), grid],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 440, child: dueBox),
                  const SizedBox(width: 16),
                  Expanded(child: grid),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}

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
        Text(
          value,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: color == _ink ? _soft : color),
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
            color: selected ? Colors.white : color,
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

class _StockCard extends StatelessWidget {
  const _StockCard({
    super.key,
    required this.item,
    required this.color,
    required this.stock,
  });

  final _Item item;
  final Color? color;
  final VariantStock? stock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final s = stock;
    final fresh = s?.fresh ?? 0;
    final dayOld = s?.dayOld ?? 0;
    final onHand = s?.onHand ?? 0;
    final total = fresh + dayOld;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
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
          const SizedBox(height: 6),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              if (onHand <= 0)
                _Tag(l10n.prodSoldOut, color: _red, background: _redBg)
              else if (onHand <= _lowAt)
                _Tag(l10n.prodLeft(onHand), color: _red, background: _redBg)
              else
                _Tag(
                  l10n.prodInCase(onHand),
                  color: _green,
                  background: _greenBg,
                ),
              if ((s?.wasteDue ?? 0) > 0)
                _Tag(
                  l10n.invDueTag(s!.wasteDue),
                  color: const Color(0xFF4A4540),
                  background: const Color(0xFFF1EFEC),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 8,
              child: total == 0
                  ? const ColoredBox(color: Color(0xFFF0EDE8))
                  : Row(
                      children: [
                        if (fresh > 0)
                          Expanded(
                            flex: fresh,
                            child: const ColoredBox(color: _fresh),
                          ),
                        if (dayOld > 0)
                          Expanded(
                            flex: dayOld,
                            child: const ColoredBox(color: _old),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.stockAges(fresh, dayOld),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: _soft),
          ),
        ],
      ),
    );
  }
}

/// One product's lots past their last day: confirm all or only some
/// (some may already be sold).
class _DueLotsDialog extends StatefulWidget {
  const _DueLotsDialog({required this.group});

  final _DueGroup group;

  @override
  State<_DueLotsDialog> createState() => _DueLotsDialogState();
}

class _DueLotsDialogState extends State<_DueLotsDialog> {
  late final _picked = {for (final w in widget.group.lots) w.lot.id};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final chosen = [
      for (final w in widget.group.lots)
        if (_picked.contains(w.lot.id)) w,
    ];
    final pieces = chosen.fold(0, (a, w) => a + w.lot.left);
    return AlertDialog(
      key: const Key('due-lots'),
      title: Text(widget.group.name),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final w in widget.group.lots)
              CheckboxListTile(
                key: Key('due-lot-${w.lot.id}'),
                value: _picked.contains(w.lot.id),
                title: Text(l10n.stockLotLine(w.lot.producedOn, w.lot.left)),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _picked.add(w.lot.id);
                  } else {
                    _picked.remove(w.lot.id);
                  }
                }),
              ),
            const SizedBox(height: 8),
            Text(
              l10n.invDueLotsHint,
              style: const TextStyle(fontSize: 12.5, color: _soft),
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
          key: const Key('due-lots-confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: _red,
            foregroundColor: Colors.white,
          ),
          onPressed: chosen.isEmpty
              ? null
              : () => Navigator.of(context).pop(chosen),
          child: Text(l10n.invConfirmN(pieces)),
        ),
      ],
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.prefix, required this.onKey, this.extra});

  final String prefix;
  final ValueChanged<String> onKey;

  /// The bottom-left key: its label, or none.
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    Widget key(String k, Widget child) => TextButton(
      key: Key('$prefix-key-$k'),
      style: TextButton.styleFrom(
        backgroundColor: const Color(0xFFF2F0EC),
        foregroundColor: _ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
      onPressed: k == 'extra' && extra == null ? null : () => onKey(k),
      child: child,
    );
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.7,
      children: [
        for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
          key(d, Text(d)),
        key('extra', FittedBox(child: Text(extra ?? ''))),
        key('0', Text(formatCount(0))),
        key(
          'back',
          Icon(Icons.backspace_outlined, semanticLabel: l10n.prodErase),
        ),
      ],
    );
  }
}

/// "0" without a literal in Text().
String formatCount(int n) => n.toString();

/// Registrar merma (M21 design): product, reason, how many, in one screen.
/// It takes the oldest pieces first; over [bigWaste] needs a manager.
class WasteDialog extends ConsumerStatefulWidget {
  const WasteDialog({super.key});

  @override
  ConsumerState<WasteDialog> createState() => _WasteDialogState();
}

class _WasteDialogState extends ConsumerState<WasteDialog> {
  String? _variantId;
  String? _reason;
  int _qty = 0;
  String _query = '';
  bool _typing = false;

  void _key(String k, int onHand) => setState(() {
    if (k == 'back') {
      final s = _qty.toString();
      _qty = s.length <= 1 ? 0 : int.parse(s.substring(0, s.length - 1));
    } else if (k == 'extra') {
      _qty = onHand < 0 ? 0 : onHand;
    } else {
      final s = _typing ? '$_qty$k' : k;
      _qty = int.parse(s).clamp(0, 9999);
    }
    _typing = k != 'extra';
  });

  Future<void> _save() async {
    final staff = ref.read(tillSessionProvider)?.staff;
    if (_variantId == null || _qty < 1 || _reason == null || staff == null) {
      return;
    }
    await ref
        .read(stockRepositoryProvider)
        .waste(
          variantId: _variantId!,
          quantity: _qty,
          reason: _reason!,
          staffId: staff.id,
          now: ref.read(saleClockProvider)(),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final catalog = ref.watch(tillCatalogProvider).value;
    final stock = ref.watch(stockViewProvider).value ?? const {};
    final manager =
        ref.watch(tillSessionProvider)?.hasPermission('stock.count_adjust') ==
        true;
    final colors = {
      for (final c in catalog?.categories ?? const <GridCategory>[])
        c.id: c.color,
    };
    final items = _items(catalog);
    final q = foldForSearch(_query.trim());
    final shown = [
      for (final i in items)
        if (q.isEmpty || foldForSearch(i.name).contains(q)) i,
    ];
    final chosen = items.where((i) => i.variant.id == _variantId).firstOrNull;
    final onHand = chosen == null ? 0 : stock[chosen.variant.id]?.onHand ?? 0;
    final tooBig = _qty > bigWaste && !manager;
    final ready = chosen != null && _reason != null && _qty > 0 && !tooBig;
    const label = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Color(0xFF4A4540),
    );

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.invStepProduct, style: label),
        const SizedBox(height: 8),
        TextField(
          key: const Key('waste-search'),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: l10n.prodSearch,
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 250,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 170,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 116,
            ),
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final it = shown[i];
              final on = it.variant.id == _variantId;
              return Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: on ? _red : _line, width: on ? 2 : 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: Key('waste-variant-${it.variant.id}'),
                  onTap: () => setState(() {
                    _variantId = it.variant.id;
                    _qty = 0;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: TillPhotoSlot(
                              photoId: it.variant.photoId ?? it.product.photoId,
                              name: it.product.name,
                              color:
                                  tillHexColor(colors[it.product.categoryId]) ??
                                  const Color(0xFFF3E1C7),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          it.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          l10n.prodInCase(stock[it.variant.id]?.onHand ?? 0),
                          style: const TextStyle(fontSize: 11.5, color: _soft),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Text(l10n.invStepReason, style: label),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final r in wasteReasons) ...[
              Expanded(
                child: Material(
                  color: _reason == r ? const Color(0xFFFDF1EF) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: _reason == r ? _red : _line,
                      width: _reason == r ? 2 : 1,
                    ),
                  ),
                  child: InkWell(
                    key: Key('waste-reason-$r'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _reason = r),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _reasonIcon(r),
                            color: _reason == r ? _red : _ink,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            wasteReasonLabel(l10n, r),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _reason == r ? _red : _ink,
                            ),
                          ),
                          Text(
                            _reasonHint(l10n, r),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: _soft),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (r != wasteReasons.last) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.invStepQty, style: label),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line),
          ),
          child: Row(
            children: [
              IconButton.filledTonal(
                key: const Key('waste-minus'),
                iconSize: 28,
                onPressed: _qty <= 0
                    ? null
                    : () => setState(() {
                        _qty--;
                        _typing = false;
                      }),
                icon: Icon(Icons.remove, semanticLabel: l10n.prodLess),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _qty.toString(),
                      key: const Key('waste-qty'),
                      style: const TextStyle(
                        fontSize: 48,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      chosen == null
                          ? l10n.prodPieceUnit.toLowerCase()
                          : l10n.invOfOnHand(onHand),
                      style: const TextStyle(color: _soft),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                key: const Key('waste-plus'),
                iconSize: 28,
                onPressed: () => setState(() {
                  _qty++;
                  _typing = false;
                }),
                icon: Icon(Icons.add, semanticLabel: l10n.prodMore),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _Keypad(
          prefix: 'waste',
          extra: chosen == null ? null : l10n.invAll,
          onKey: (k) => _key(k, onHand),
        ),
        const SizedBox(height: 8),
        if (ready || tooBig)
          Container(
            key: const Key('waste-summary'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFDF1EF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF0C7BF)),
            ),
            child: Text(
              tooBig
                  ? l10n.invTooBig(bigWaste)
                  : l10n.invWasteSummary(
                      chosen!.name,
                      _qty,
                      wasteReasonLabel(l10n, _reason!).toLowerCase(),
                    ),
              style: const TextStyle(color: _red),
            ),
          ),
      ],
    );

    return Dialog(
      key: const Key('waste-dialog'),
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: _bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100, maxHeight: 820),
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
                          l10n.stockRecordWaste,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.invOldestFirst,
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
                  builder: (context, c) => c.maxWidth < 760
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [left, const SizedBox(height: 16), right],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: left),
                            const SizedBox(width: 24),
                            SizedBox(width: 320, child: right),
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
                      l10n.invBigHint(bigWaste),
                      style: const TextStyle(fontSize: 13, color: _soft),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.commonCancel),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      key: const Key('waste-save'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _red,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: ready ? _save : null,
                      child: Text(l10n.invSaveWaste(_qty)),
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

/// Contar inventario (M21 design): by category, with what is expected, a
/// keypad that can take the expected number in one tap, an optional blind
/// count, and a summary of differences before saving. Blank rows are not
/// counted.
class StockCountDialog extends ConsumerStatefulWidget {
  const StockCountDialog({super.key});

  @override
  ConsumerState<StockCountDialog> createState() => _StockCountDialogState();
}

class _StockCountDialogState extends ConsumerState<StockCountDialog> {
  final _counted = <String, int>{};
  String? _categoryId;
  String? _current;
  bool _blind = false;
  bool _review = false;
  bool _typing = false;

  List<_Item> _visible(List<_Item> all) => [
    for (final i in all)
      if (_categoryId == null || i.product.categoryId == _categoryId) i,
  ];

  void _key(String k, int expected) => setState(() {
    final id = _current;
    if (id == null) return;
    final now = _counted[id];
    if (k == 'back') {
      final s = (now ?? 0).toString();
      if (s.length <= 1) {
        _counted.remove(id);
      } else {
        _counted[id] = int.parse(s.substring(0, s.length - 1));
      }
    } else if (k == 'extra') {
      _counted[id] = expected < 0 ? 0 : expected;
    } else {
      final s = _typing && now != null ? '$now$k' : k;
      _counted[id] = int.parse(s).clamp(0, 99999);
    }
    _typing = k != 'extra';
  });

  void _next(List<_Item> shown) => setState(() {
    _typing = false;
    final at = shown.indexWhere((i) => i.variant.id == _current);
    if (at >= 0 && at + 1 < shown.length) {
      _current = shown[at + 1].variant.id;
    }
  });

  Future<void> _save() async {
    final staff = ref.read(tillSessionProvider)?.staff;
    if (staff == null || _counted.isEmpty) return;
    await ref
        .read(stockRepositoryProvider)
        .count(
          counted: Map.of(_counted),
          staffId: staff.id,
          now: ref.read(saleClockProvider)(),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final catalog = ref.watch(tillCatalogProvider).value;
    final stock = ref.watch(stockViewProvider).value ?? const {};
    final all = _items(catalog);
    final shown = _visible(all);
    _current ??= shown.firstOrNull?.variant.id;
    int expected(String id) => stock[id]?.onHand ?? 0;
    final current = all.where((i) => i.variant.id == _current).firstOrNull;
    final diffs = [
      for (final i in all)
        if (_counted[i.variant.id] != null &&
            _counted[i.variant.id] != expected(i.variant.id))
          i,
    ];

    Widget pill(String? id, String name) {
      final inCat = [
        for (final i in all)
          if (id == null || i.product.categoryId == id) i,
      ];
      final done = inCat.where((i) => _counted.containsKey(i.variant.id));
      return _Pill(
        key: Key('count-cat-${id ?? 'all'}'),
        label: l10n.invCatProgress(name, done.length, inCat.length),
        selected: _categoryId == id,
        onTap: () => setState(() {
          _categoryId = id;
          _current = _visible(all).firstOrNull?.variant.id;
        }),
      );
    }

    Widget row(_Item i) {
      final id = i.variant.id;
      final got = _counted[id];
      final exp = expected(id);
      final on = id == _current;
      final status = got == null
          ? Text(l10n.invNotCounted, style: const TextStyle(color: _soft))
          : got == exp
          ? _Tag(l10n.invMatches, color: _green, background: _greenBg)
          : got < exp
          ? _Tag(l10n.invMissing(exp - got), color: _red, background: _redBg)
          : _Tag(
              l10n.invExtra(got - exp),
              color: _blue,
              background: const Color(0xFFE8EEFB),
            );
      return InkWell(
        key: Key('count-row-$id'),
        onTap: () => setState(() {
          _current = id;
          _typing = false;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: on ? const Color(0xFFF4F7FE) : null,
            border: const Border(top: BorderSide(color: Color(0xFFF0EDE8))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  i.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (!_blind)
                SizedBox(
                  width: 120,
                  child: Text(
                    l10n.invExpected(exp),
                    style: const TextStyle(color: _soft),
                  ),
                ),
              Container(
                width: 90,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: on ? _blue : _line,
                    width: on ? 2 : 1,
                  ),
                ),
                child: Text(
                  got?.toString() ?? '',
                  key: Key('count-value-$id'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(
                width: 120,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _blind && got != null
                      ? _Tag(
                          l10n.invCounted,
                          color: _ink,
                          background: const Color(0xFFF1EFEC),
                        )
                      : status,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final body = _review
        ? Column(
            key: const Key('count-summary'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.invReviewTitle(_counted.length, diffs.length),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (diffs.isEmpty)
                Text(l10n.invAllMatch, style: const TextStyle(color: _green)),
              for (final i in diffs)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(i.name)),
                      Text(
                        l10n.invDiffLine(
                          expected(i.variant.id),
                          _counted[i.variant.id]!,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 60,
                        child: Text(
                          (_counted[i.variant.id]! - expected(i.variant.id))
                              .toString(),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color:
                                _counted[i.variant.id]! < expected(i.variant.id)
                                ? _red
                                : _blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                l10n.invReviewHint,
                style: const TextStyle(fontSize: 13, color: _soft),
              ),
            ],
          )
        : LayoutBuilder(
            builder: (context, c) {
              final list = Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(children: [for (final i in shown) row(i)]),
              );
              final pad = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _line),
                    ),
                    child: Column(
                      children: [
                        Text(
                          current == null
                              ? ''
                              : _blind
                              ? current.name
                              : l10n.invCurrent(
                                  current.name,
                                  expected(current.variant.id),
                                ),
                          style: const TextStyle(fontSize: 13, color: _soft),
                        ),
                        Text(
                          current == null
                              ? ''
                              : _counted[current.variant.id]?.toString() ?? '',
                          style: const TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _Keypad(
                    prefix: 'count',
                    extra: _blind || current == null
                        ? null
                        : l10n.invTakeExpected(expected(current.variant.id)),
                    onKey: (k) => _key(
                      k,
                      current == null ? 0 : expected(current.variant.id),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      key: const Key('count-next'),
                      style: FilledButton.styleFrom(backgroundColor: _ink),
                      onPressed: () => _next(shown),
                      child: Text(l10n.invNext),
                    ),
                  ),
                ],
              );
              if (c.maxWidth < 760) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [pad, const SizedBox(height: 16), list],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: list),
                  const SizedBox(width: 16),
                  SizedBox(width: 320, child: pad),
                ],
              );
            },
          );

    return Dialog(
      key: const Key('count-dialog'),
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: _bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200, maxHeight: 860),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 16, 12, 12),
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
                              l10n.stockCount,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              l10n.stockCountHint,
                              style: const TextStyle(
                                fontSize: 13,
                                color: _soft,
                              ),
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
                  if (!_review) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        pill(null, l10n.invAllCats),
                        for (final c
                            in catalog?.categories ?? const <GridCategory>[])
                          pill(c.id, c.name),
                        _Pill(
                          key: const Key('count-blind'),
                          label: l10n.invBlind,
                          selected: _blind,
                          onTap: () => setState(() => _blind = !_blind),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: body,
              ),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.invCountedOf(_counted.length, all.length),
                      key: const Key('count-progress'),
                      style: const TextStyle(color: _soft),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _review
                        ? setState(() => _review = false)
                        : Navigator.of(context).pop(),
                    child: Text(_review ? l10n.invBack : l10n.commonCancel),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 52,
                    child: _review
                        ? FilledButton(
                            key: const Key('count-save'),
                            onPressed: _save,
                            child: Text(l10n.invConfirmCount),
                          )
                        : FilledButton(
                            key: const Key('count-review'),
                            onPressed: _counted.isEmpty
                                ? null
                                : () => setState(() => _review = true),
                            child: Text(l10n.invReview),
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
