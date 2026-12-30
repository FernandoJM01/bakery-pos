import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/catalog_writes.dart';
import 'package:bakery_pos/core/api/generated/models/day_old_rule.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/reports/presentation/pulse_tab.dart';
import 'package:bakery_pos/features/reports/presentation/report_tabs.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dayOldRulesProvider = FutureProvider.autoDispose<List<DayOldRule>>((
  ref,
) async {
  final res = await ref.read(restClientProvider).catalog.listDayOldRules();
  return res.items;
});

/// What the rules are doing today (M29): prices, pieces discounted now and
/// turning to waste tomorrow, and 30 days of day-old sales.
class DayOldOverview {
  DayOldOverview(Map<String, dynamic> j)
    : prices = {
        for (final p in (j['prices'] as List).cast<Map>())
          p['productId'] as String: p['priceCents'] as int,
      },
      branches = [
        for (final b in (j['branches'] as List).cast<Map>())
          (
            name: b['branchName'] as String,
            discounted: b['discountedUnits'] as int,
            wasteTomorrow: b['wasteTomorrowUnits'] as int,
            wasteCost: b['wasteTomorrowCostCents'] as int,
          ),
      ],
      recoveredCents = j['recoveredCents'] as int,
      recoveredUnits = j['recoveredUnits'] as int;

  final Map<String, int> prices;
  final List<({String name, int discounted, int wasteTomorrow, int wasteCost})>
  branches;
  final int recoveredCents;
  final int recoveredUnits;
}

final dayOldOverviewProvider = FutureProvider.autoDispose<DayOldOverview>((
  ref,
) async {
  final res = await ref
      .read(dioProvider)
      .get<Map<String, dynamic>>('/v1/day-old-rules/overview');
  return DayOldOverview(res.data!);
});

/// One line for a rule, as the list and the editor preview show it.
String dayOldRuleLabel(AppLocalizations l10n, int? after, int? bp, int? waste) {
  if (after != null && bp != null) {
    final percent = formatPercentBp(bp);
    return waste == null
        ? l10n.dayOldRuleText(percent, after)
        : l10n.dayOldRuleWithWaste(percent, after, waste);
  }
  return waste == null ? l10n.dayOldNoRule : l10n.dayOldWasteOnly(waste);
}

/// The price on each day from baking (day 0) on; null once it is waste.
List<int?> dayOldPrices(int price, int? after, int? bp, int? waste, int days) {
  return [
    for (var d = 0; d < days; d++)
      if (waste != null && d >= waste)
        null
      else if (after != null && bp != null && d >= after)
        price - (price * bp / 10000).round()
      else
        price,
  ];
}

enum _Filter { all, withRule, withoutRule }

bool _hasRule(DayOldRule r) =>
    r.dayOldDiscountAfterDays != null || r.dayOldWasteAfterDays != null;

/// Back office Pan del día anterior (M29): what the rules do today, every
/// product with its days drawn out, and an editor beside the list.
class DayOldRulesScreen extends ConsumerStatefulWidget {
  const DayOldRulesScreen({super.key});

  @override
  ConsumerState<DayOldRulesScreen> createState() => _DayOldRulesScreenState();
}

class _DayOldRulesScreenState extends ConsumerState<DayOldRulesScreen> {
  final _selected = <String>{};
  _Filter _filter = _Filter.all;
  String? _categoryId;
  String _search = '';

  void _toggle(DayOldRule r, List<DayOldRule> all) => setState(() {
    if (!_selected.remove(r.productId)) _selected.add(r.productId);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rules = ref.watch(dayOldRulesProvider);
    final overview = ref.watch(dayOldOverviewProvider).value;
    return Scaffold(
      backgroundColor: BoColors.page,
      appBar: adminSectionBar(context, title: Text(l10n.dayOldTitle)),
      body: rules.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: AdminErrorBanner(message: commonAdminError(l10n, e)),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return Center(
              child: Text(l10n.dayOldEmpty, key: const Key('dayold-empty')),
            );
          }
          final withRule = rows.where(_hasRule).length;
          final categories = <String, String>{
            for (final r in rows) r.categoryId: r.categoryName,
          };
          final q = _search.toLowerCase();
          final shown = [
            for (final r in rows)
              if ((_filter == _Filter.all ||
                      (_filter == _Filter.withRule) == _hasRule(r)) &&
                  (_categoryId == null || r.categoryId == _categoryId) &&
                  (q.isEmpty || r.productName.toLowerCase().contains(q)))
                r,
          ];
          final byCategory = <String, List<DayOldRule>>{};
          for (final r in shown) {
            (byCategory[r.categoryName] ??= []).add(r);
          }
          final prices = overview?.prices ?? const <String, int>{};
          final selected = [
            for (final r in rows)
              if (_selected.contains(r.productId)) r,
          ];

          final discounted =
              overview?.branches.fold(0, (a, b) => a + b.discounted) ?? 0;
          final wasteTomorrow =
              overview?.branches.fold(0, (a, b) => a + b.wasteTomorrow) ?? 0;
          final wasteCost =
              overview?.branches.fold(0, (a, b) => a + b.wasteCost) ?? 0;
          String perBranch(int Function(dynamic b) of) => [
            for (final b in overview?.branches ?? const [])
              if (of(b) > 0) l10n.auPair(b.name as String, of(b).toString()),
          ].join(' · ');

          final tiles = tileGrid([
            Tile(
              label: l10n.doWithRule,
              value: l10n.auPair(withRule.toString(), l10n.doOf(rows.length)),
              valueKey: const Key('dayold-kpi-rules'),
              chip: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: withRule / rows.length,
                  minHeight: 6,
                  color: BoColors.accent,
                  backgroundColor: BoColors.divider,
                ),
              ),
            ),
            Tile(
              label: l10n.doDiscountedToday,
              value: l10n.invPieces(discounted),
              valueKey: const Key('dayold-kpi-discounted'),
              note: perBranch((b) => b.discounted as int),
            ),
            Tile(
              label: l10n.doWasteTomorrow,
              value: l10n.invPieces(wasteTomorrow),
              valueKey: const Key('dayold-kpi-waste'),
              alert: wasteTomorrow > 0,
              note: l10n.doWasteCost(formatCents(wasteCost)),
            ),
            Tile(
              label: l10n.doRecovered,
              value: formatCents(overview?.recoveredCents ?? 0),
              valueKey: const Key('dayold-kpi-recovered'),
              note: l10n.doRecoveredSub(overview?.recoveredUnits ?? 0),
            ),
          ]);

          Widget chip(_Filter f, String text) => ChoiceChip(
            key: Key('dayold-filter-${f.name}'),
            label: Text(text),
            selected: _filter == f,
            onSelected: (_) => setState(() => _filter = f),
          );

          final table = Card2(
            padding: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: isAdminPhone(context) ? double.infinity : 240,
                        child: TextField(
                          key: const Key('dayold-search'),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search),
                            hintText: l10n.doSearch,
                            isDense: true,
                          ),
                          onChanged: (v) => setState(() => _search = v.trim()),
                        ),
                      ),
                      chip(_Filter.all, l10n.doFilterAll(rows.length)),
                      chip(_Filter.withRule, l10n.doFilterWith(withRule)),
                      chip(
                        _Filter.withoutRule,
                        l10n.doFilterWithout(rows.length - withRule),
                      ),
                      DropdownButton<String?>(
                        key: const Key('dayold-category-filter'),
                        value: _categoryId,
                        underline: const SizedBox.shrink(),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text(l10n.doAllCategories),
                          ),
                          for (final MapEntry(:key, :value)
                              in categories.entries)
                            DropdownMenuItem(value: key, child: Text(value)),
                        ],
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                    ],
                  ),
                ),
                if (!isAdminPhone(context))
                  Container(
                    color: BoColors.hover,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: BoColors.muted,
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 40),
                          Expanded(flex: 4, child: Text(l10n.doProduct)),
                          SizedBox(
                            width: 80,
                            child: Text(
                              l10n.doPrice,
                              textAlign: TextAlign.right,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(flex: 5, child: Text(l10n.doTimeline)),
                          SizedBox(
                            width: 90,
                            child: Text(
                              l10n.doReduced,
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final MapEntry(key: category, value: items)
                    in byCategory.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.auPair(
                              category.toUpperCase(),
                              items.length.toString(),
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: BoColors.accent,
                            ),
                          ),
                        ),
                        TextButton(
                          key: Key('dayold-category-$category'),
                          onPressed: () => setState(() {
                            final ids = items.map((r) => r.productId);
                            if (ids.every(_selected.contains)) {
                              _selected.removeAll(ids);
                            } else {
                              _selected.addAll(ids);
                            }
                          }),
                          child: Text(l10n.dayOldSelectCategory),
                        ),
                      ],
                    ),
                  ),
                  for (final r in items)
                    _RuleRow(
                      key: Key('dayold-row-${r.productId}'),
                      rule: r,
                      price: prices[r.productId],
                      selected: _selected.contains(r.productId),
                      onTap: () => _toggle(r, rows),
                    ),
                ],
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.auditEmpty,
                      style: const TextStyle(color: BoColors.muted),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          );

          final editor = _RuleEditor(
            key: ValueKey(_selected.isEmpty),
            selected: selected,
            prices: prices,
            onClear: () => setState(_selected.clear),
            onSaved: () {
              setState(_selected.clear);
              ref.invalidate(dayOldRulesProvider);
              ref.invalidate(dayOldOverviewProvider);
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(l10n.dayOldSaved)));
            },
          );

          return ListView(
            key: const Key('dayold-list'),
            padding: isAdminPhone(context)
                ? const EdgeInsets.fromLTRB(16, 12, 16, 24)
                : const EdgeInsets.all(20),
            children: [
              Text(
                l10n.dayOldIntro,
                style: const TextStyle(color: BoColors.muted),
              ),
              const SizedBox(height: 16),
              tiles,
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, c) => c.maxWidth >= 1000
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: table),
                          const SizedBox(width: 20),
                          SizedBox(width: 360, child: editor),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [editor, const SizedBox(height: 16), table],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Day cells: green at full price, orange discounted, red waste.
class DayStrip extends StatelessWidget {
  const DayStrip({
    super.key,
    required this.prices,
    this.showPrice = false,
    this.height = 26,
  });

  final List<int?> prices;
  final bool showPrice;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final full = prices.first;
    return Row(
      children: [
        for (var i = 0; i < prices.length; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Container(
              height: height,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: prices[i] == null
                    ? BoColors.dangerBg
                    : prices[i] == full
                    ? BoColors.successBg
                    : BoColors.accentSoft,
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(i == 0 ? 6 : 0),
                  right: Radius.circular(i == prices.length - 1 ? 6 : 0),
                ),
              ),
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    prices[i] == null
                        ? l10n.doWaste
                        : showPrice
                        ? formatCents(prices[i]!)
                        : prices[i] == full
                        ? l10n.doNormal
                        : l10n.doDiscountShort(
                            (100 - prices[i]! * 100 / full!).round().toString(),
                          ),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: prices[i] == null
                          ? BoColors.danger
                          : prices[i] == full
                          ? BoColors.success
                          : BoColors.accentInk,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    super.key,
    required this.rule,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final DayOldRule rule;
  final int? price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = rule;
    final has = _hasRule(r);
    final days = [
      4,
      (r.dayOldWasteAfterDays ?? 0) + 1,
      (r.dayOldDiscountAfterDays ?? 0) + 2,
    ].reduce((a, b) => a > b ? a : b).clamp(4, 7);
    // Without a price yet, a stand-in of 100 still draws the days.
    final strip = dayOldPrices(
      price ?? 10000,
      r.dayOldDiscountAfterDays,
      r.dayOldDiscountBp,
      r.dayOldWasteAfterDays,
      days,
    );
    final reduced = r.dayOldDiscountBp == null || price == null
        ? null
        : price! - (price! * r.dayOldDiscountBp! / 10000).round();
    final check = SizedBox(
      width: 40,
      child: Checkbox(
        key: Key('dayold-${r.productId}'),
        value: selected,
        onChanged: (_) => onTap(),
      ),
    );
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          r.productName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        Text(
          dayOldRuleLabel(
            l10n,
            r.dayOldDiscountAfterDays,
            r.dayOldDiscountBp,
            r.dayOldWasteAfterDays,
          ),
          key: Key('dayold-rule-${r.productId}'),
          style: TextStyle(
            fontSize: 12,
            color: has ? BoColors.muted : BoColors.warning,
            fontWeight: has ? FontWeight.w400 : FontWeight.w600,
          ),
        ),
      ],
    );
    final timeline = has
        ? DayStrip(prices: strip)
        : Container(
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: BoColors.border),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              l10n.doAlwaysNormal,
              style: const TextStyle(fontSize: 12, color: BoColors.muted),
            ),
          );
    final reducedText = Text(
      reduced == null ? '—' : formatCents(reduced),
      textAlign: TextAlign.right,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: reduced == null ? BoColors.muted : BoColors.accentInk,
      ),
    );
    if (isAdminPhone(context)) {
      // On a phone: name and prices on one line, the days under them.
      return Material(
        color: selected ? BoColors.accentSoft : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: BoColors.divider)),
            ),
            padding: const EdgeInsets.fromLTRB(8, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    check,
                    Expanded(child: name),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(price == null ? '—' : formatCents(price!)),
                        reducedText,
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 40),
                  child: timeline,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Material(
      color: selected ? BoColors.accentSoft : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: BoColors.divider)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: Checkbox(
                  key: Key('dayold-${r.productId}'),
                  value: selected,
                  onChanged: (_) => onTap(),
                ),
              ),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.productName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      dayOldRuleLabel(
                        l10n,
                        r.dayOldDiscountAfterDays,
                        r.dayOldDiscountBp,
                        r.dayOldWasteAfterDays,
                      ),
                      key: Key('dayold-rule-${r.productId}'),
                      style: TextStyle(
                        fontSize: 12,
                        color: has ? BoColors.muted : BoColors.warning,
                        fontWeight: has ? FontWeight.w400 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 80,
                child: Text(
                  price == null ? '—' : formatCents(price!),
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 5,
                child: has
                    ? DayStrip(prices: strip)
                    : Container(
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(color: BoColors.border),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          l10n.doAlwaysNormal,
                          style: const TextStyle(
                            fontSize: 12,
                            color: BoColors.muted,
                          ),
                        ),
                      ),
              ),
              SizedBox(
                width: 90,
                child: Text(
                  reduced == null ? '—' : formatCents(reduced),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: reduced == null
                        ? BoColors.muted
                        : BoColors.accentInk,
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

/// The editor beside the list: templates, the three numbers, and the
/// prices the till will charge day by day.
class _RuleEditor extends ConsumerStatefulWidget {
  const _RuleEditor({
    super.key,
    required this.selected,
    required this.prices,
    required this.onClear,
    required this.onSaved,
  });

  final List<DayOldRule> selected;
  final Map<String, int> prices;
  final VoidCallback onClear;
  final VoidCallback onSaved;

  @override
  ConsumerState<_RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends ConsumerState<_RuleEditor> {
  late final DayOldRule? _first = widget.selected.firstOrNull;
  late final _after = TextEditingController(
    text: _first == null
        ? '1'
        : _first.dayOldDiscountAfterDays?.toString() ??
              (_first.dayOldWasteAfterDays == null ? '1' : ''),
  );
  late final _percent = TextEditingController(
    text: _first?.dayOldDiscountBp == null
        ? (_first?.dayOldWasteAfterDays == null ? '30' : '')
        : (_first!.dayOldDiscountBp! / 100).toStringAsFixed(0),
  );
  late final _waste = TextEditingController(
    text: _first?.dayOldWasteAfterDays?.toString() ?? '',
  );
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _after.dispose();
    _percent.dispose();
    _waste.dispose();
    super.dispose();
  }

  int? get _afterDays => int.tryParse(_after.text);
  int? get _bp {
    final p = int.tryParse(_percent.text);
    return p == null ? null : p * 100;
  }

  int? get _wasteDays => int.tryParse(_waste.text);

  bool get _valid {
    final after = _afterDays;
    final bp = _bp;
    final waste = _wasteDays;
    final discount =
        _after.text.trim().isNotEmpty || _percent.text.trim().isNotEmpty;
    if (discount) {
      if (after == null || after < 1 || after > 60) return false;
      if (bp == null || bp < 100 || bp > 10000) return false;
    }
    if (_waste.text.trim().isNotEmpty) {
      if (waste == null || waste < 1 || waste > 60) return false;
      if (after != null && waste <= after) return false;
    }
    return discount || waste != null;
  }

  void _template(String? after, String? percent, String? waste) => setState(() {
    _after.text = after ?? '';
    _percent.text = percent ?? '';
    _waste.text = waste ?? '';
    _error = null;
  });

  Future<void> _save({required bool remove}) async {
    final l10n = AppLocalizations.of(context)!;
    if (!remove && !_valid) {
      setState(() => _error = l10n.dayOldInvalid);
      return;
    }
    setState(() => _busy = true);
    final discount = _after.text.trim().isNotEmpty;
    try {
      await ref
          .read(catalogWritesProvider)
          .setDayOldRules(
            productIds: [for (final r in widget.selected) r.productId],
            afterDays: remove || !discount ? null : _afterDays,
            discountBp: remove || !discount ? null : _bp,
            wasteAfterDays: remove ? null : _wasteDays,
          );
      if (mounted) widget.onSaved();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = commonAdminError(l10n, e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sel = widget.selected;
    if (sel.isEmpty) {
      return Card2(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CardTitle(l10n.doEditor(0)),
            Text(
              l10n.doEditorHint,
              key: const Key('dayold-editor-hint'),
              style: const TextStyle(color: BoColors.muted),
            ),
          ],
        ),
      );
    }
    final digits = [FilteringTextInputFormatter.digitsOnly];
    final first = sel.first;
    final price = widget.prices[first.productId];
    final discount = _after.text.trim().isNotEmpty;
    final days = ((_wasteDays ?? (_afterDays ?? 0) + 1) + 1).clamp(4, 7);
    Widget template(Key key, String label, String? a, String? p, String? w) {
      final on =
          _after.text == (a ?? '') &&
          _percent.text == (p ?? '') &&
          _waste.text == (w ?? '');
      return OutlinedButton(
        key: key,
        style: OutlinedButton.styleFrom(
          backgroundColor: on ? BoColors.accentSoft : null,
          foregroundColor: on ? BoColors.accentInk : BoColors.ink,
          side: BorderSide(
            color: on ? BoColors.accent : BoColors.border,
            width: on ? 2 : 1,
          ),
        ),
        onPressed: () => _template(a, p, w),
        child: Text(label, style: const TextStyle(fontSize: 12.5)),
      );
    }

    return Card2(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle(l10n.doEditor(sel.length)),
          Text(
            sel.map((r) => r.productName).take(6).join(', '),
            style: const TextStyle(fontSize: 13, color: BoColors.muted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 14),
          Text(
            l10n.doTemplates,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: BoColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              template(
                const Key('dayold-template-sweet'),
                l10n.doTemplateSweet,
                '1',
                '30',
                '3',
              ),
              template(
                const Key('dayold-template-bolillo'),
                l10n.doTemplateBolillo,
                '1',
                '50',
                '2',
              ),
              template(
                const Key('dayold-template-waste'),
                l10n.doTemplateWasteOnly,
                null,
                null,
                '2',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (key, ctrl, label) in [
                (const Key('dayold-after'), _after, l10n.doFrom),
                (const Key('dayold-percent'), _percent, l10n.doDiscount),
                (const Key('dayold-waste'), _waste, l10n.doWasteOn),
              ]) ...[
                if (key != const Key('dayold-after')) const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: key,
                    controller: ctrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    decoration: InputDecoration(
                      labelText: label,
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (_valid)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BoColors.header,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.doPreview,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: BoColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dayOldRuleLabel(
                      l10n,
                      discount ? _afterDays : null,
                      discount ? _bp : null,
                      _wasteDays,
                    ),
                    key: const Key('dayold-preview'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (price != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var d = 0; d < days; d++)
                          Expanded(
                            child: Text(
                              d == 0 ? l10n.doTodayCol : l10n.doDayN(d),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: BoColors.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    DayStrip(
                      key: const Key('dayold-preview-prices'),
                      showPrice: true,
                      height: 32,
                      prices: dayOldPrices(
                        price,
                        discount ? _afterDays : null,
                        discount ? _bp : null,
                        _wasteDays,
                        days,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.doPreviewOf(first.productName),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: BoColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                key: const Key('dayold-error'),
                style: const TextStyle(color: BoColors.danger),
              ),
            ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                key: const Key('dayold-clear-selection'),
                onPressed: _busy ? null : widget.onClear,
                child: Text(l10n.doClearSelection),
              ),
              OutlinedButton(
                key: const Key('dayold-remove'),
                onPressed: _busy ? null : () => _save(remove: true),
                child: Text(l10n.doClear),
              ),
              FilledButton(
                key: const Key('dayold-save'),
                onPressed: _busy ? null : () => _save(remove: false),
                child: Text(l10n.doApplyTo(sel.length)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
