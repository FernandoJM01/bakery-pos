import 'dart:convert';
import 'dart:typed_data';

import 'package:bakery_pos/core/download/save_file.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/reports/data/insights.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pulse_tab.dart';

const _muted = TextStyle(fontSize: 12.5, color: BoColors.muted);

Widget _stat(
  String key,
  String label,
  String value,
  String note,
  Color color,
) => Expanded(
  child: Card2(
    key: Key(key),
    padding: 14,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: BoColors.muted,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            key: Key('$key-value'),
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ),
        Text(note, maxLines: 2, style: _muted),
      ],
    ),
  ),
);

/// Sold / left / wasted as one bar of what was made.
class _MadeBar extends StatelessWidget {
  const _MadeBar(this.row);

  final ProductionRow row;

  @override
  Widget build(BuildContext context) {
    final total = row.produced == 0 ? row.sold : row.produced;
    final sold = row.sold.clamp(0, total);
    final parts = [
      (sold, BoColors.accent),
      (row.left, BoColors.warningDot),
      (row.wasted, BoColors.dangerDot),
    ];
    final rest = total - parts.fold<int>(0, (a, p) => a + p.$1);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 12,
        width: 120,
        child: total == 0
            ? const ColoredBox(
                color: BoColors.neutralBg,
                child: SizedBox.expand(),
              )
            : Row(
                children: [
                  for (final (n, c) in parts)
                    if (n > 0)
                      Expanded(
                        flex: n,
                        child: ColoredBox(
                          color: c,
                          child: const SizedBox.expand(),
                        ),
                      ),
                  if (rest > 0)
                    Expanded(
                      flex: rest,
                      child: const ColoredBox(
                        color: BoColors.neutralBg,
                        child: SizedBox.expand(),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.bg, this.fg);

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      maxLines: 1,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
    ),
  );
}

/// The CSV the baker gets: what to make tomorrow.
Uint8List bakerList(AppLocalizations l10n, ProductionReport r) {
  String cell(String s) => '"${s.replaceAll('"', '""')}"';
  final rows = [
    [l10n.reportsProduct, l10n.rpCategory, l10n.rpMake, l10n.rpOrdersCol],
    for (final x in r.items)
      if (x.suggested > 0)
        [x.name, x.category, x.suggested.toString(), x.orderPieces.toString()],
  ];
  // A BOM so Excel reads the accents.
  return Uint8List.fromList(
    utf8.encode('﻿${rows.map((r) => r.map(cell).join(',')).join('\r\n')}'),
  );
}

/// Producción vs venta (M28): what was made, sold, left and thrown away,
/// when each product ran out, and how many to make tomorrow.
class ProductionTab extends ConsumerStatefulWidget {
  const ProductionTab({
    super.key,
    this.branchId,
    required this.date,
    this.source,
    this.printList,
  });

  final String? branchId;
  final String date;

  /// Where the numbers come from; the server when null.
  final InsightsSource? source;

  /// On a tablet the baker's list goes to the ticket printer instead of a
  /// file; true when it printed.
  final Future<bool> Function(ProductionReport r)? printList;

  @override
  ConsumerState<ProductionTab> createState() => _ProductionTabState();
}

enum _Filter { all, soldOut, waste }

class _ProductionTabState extends ConsumerState<ProductionTab> {
  late final Future<ProductionReport> _data = fetchProduction(
    widget.source ?? ref.read(insightsSourceProvider),
    date: widget.date,
    branchId: widget.branchId,
  );
  _Filter _filter = _Filter.all;

  bool _highWaste(ProductionRow r) =>
      r.produced > 0 && r.wasted * 10 >= r.produced;

  Future<void> _print(ProductionReport r) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await widget.printList!(r);
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? l10n.rpBakerPrinted : l10n.rpBakerNoPrinter)),
    );
  }

  Future<void> _download(ProductionReport r) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final name = 'lista-panadero-${r.tomorrow}.csv';
    try {
      await saveFile(name, bakerList(l10n, r), 'text/csv');
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.reportsExported(name))),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<ProductionReport>(
      future: _data,
      builder: (context, snap) {
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: AdminErrorBanner(
              message: commonAdminError(l10n, snap.error!),
            ),
          );
        }
        final r = snap.data;
        if (r == null) return const Center(child: CircularProgressIndicator());
        final pct = r.produced == 0 ? 0 : (r.sold * 100 / r.produced).round();
        final wastePct = r.produced == 0
            ? '0'
            : (r.wasted * 100 / r.produced).toStringAsFixed(1);
        final soldOut = r.items.where((x) => x.soldOutAt != null).length;
        final highWaste = r.items.where(_highWaste).length;
        final rows = switch (_filter) {
          _Filter.all => r.items,
          _Filter.soldOut => r.items.where((x) => x.soldOutAt != null).toList(),
          _Filter.waste => r.items.where(_highWaste).toList(),
        };
        final up = [
          for (final x in r.items)
            if (x.suggested > x.produced && x.produced > 0) x.name,
        ];
        final down = [
          for (final x in r.items)
            if (x.suggested < x.produced) x.name,
        ];
        final table = Container(
          key: const Key('production-table'),
          decoration: BoxDecoration(
            color: BoColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: BoColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (label, color) in [
                      (l10n.rpSold, BoColors.accent),
                      (l10n.rpLeft, BoColors.warningDot),
                      (l10n.reportsWaste, BoColors.dangerDot),
                    ])
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(label, style: _muted),
                        ],
                      ),
                    const SizedBox(width: 12),
                    for (final (f, label) in [
                      (_Filter.all, l10n.rpFilterAll),
                      (_Filter.soldOut, l10n.rpFilterSoldOut(soldOut)),
                      (_Filter.waste, l10n.rpFilterWaste(highWaste)),
                    ])
                      ChoiceChip(
                        key: Key('production-filter-${f.name}'),
                        label: Text(label),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                  ],
                ),
              ),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.rpProductionNone, style: _muted),
                )
              else
                LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: box.maxWidth),
                      child: DataTable(
                        headingRowColor: const WidgetStatePropertyAll(
                          BoColors.header,
                        ),
                        headingTextStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: BoColors.muted,
                        ),
                        columnSpacing: 22,
                        dataRowMinHeight: 46,
                        dataRowMaxHeight: 52,
                        showCheckboxColumn: false,
                        columns: [
                          DataColumn(label: Text(l10n.reportsProduct)),
                          DataColumn(
                            label: Text(l10n.reportsProduced),
                            numeric: true,
                          ),
                          DataColumn(
                            label: Text(l10n.reportsSold),
                            numeric: true,
                          ),
                          DataColumn(label: Text(l10n.rpHowItWent)),
                          DataColumn(label: Text(l10n.rpLeft), numeric: true),
                          DataColumn(
                            label: Text(l10n.reportsWaste),
                            numeric: true,
                          ),
                          DataColumn(label: Text(l10n.rpSoldOutCol)),
                          DataColumn(
                            label: Text(l10n.rpTomorrow),
                            numeric: true,
                          ),
                        ],
                        rows: [
                          for (final x in rows)
                            DataRow(
                              key: ValueKey('production-row-${x.variantId}'),
                              onSelectChanged: (_) => showProductionItem(
                                context,
                                ref,
                                x.variantId,
                                date: widget.date,
                                branchId: widget.branchId,
                                source: widget.source,
                              ),
                              cells: [
                                DataCell(
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        x.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (x.category.isNotEmpty)
                                        Text(x.category, style: _muted),
                                    ],
                                  ),
                                ),
                                DataCell(Text(x.produced.toString())),
                                DataCell(Text(x.sold.toString())),
                                DataCell(_MadeBar(x)),
                                DataCell(
                                  Text(x.left == 0 ? '—' : x.left.toString()),
                                ),
                                DataCell(
                                  Text(
                                    x.wasted == 0 ? '—' : x.wasted.toString(),
                                    style: _highWaste(x)
                                        ? const TextStyle(
                                            color: BoColors.danger,
                                            fontWeight: FontWeight.w700,
                                          )
                                        : null,
                                  ),
                                ),
                                DataCell(
                                  x.soldOutAt == null
                                      ? const Text('—')
                                      : _Pill(
                                          l10n.rpSoldOutAt(x.soldOutAt!),
                                          BoColors.dangerBg,
                                          BoColors.danger,
                                        ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        x.suggested.toString(),
                                        key: Key(
                                          'production-next-${x.variantId}',
                                        ),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      if (x.produced > 0) ...[
                                        const SizedBox(width: 6),
                                        _delta(x.suggested - x.produced),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
        final side = Card2(
          key: const Key('production-tomorrow'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n
                    .rpForTomorrow(
                      weekdayName(l10n, r.tomorrow),
                      shortDate(l10n, r.tomorrow),
                    )
                    .toUpperCase(),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: BoColors.muted,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.rpForTomorrowHint(weekdayName(l10n, r.tomorrow)),
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: BoColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.rpTotalSuggested, style: _muted),
                    Text(
                      l10n.rpPieces(r.suggested),
                      key: const Key('production-suggested'),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: BoColors.accentInk,
                      ),
                    ),
                    Text(
                      l10n.rpVsToday(
                        r.suggested - r.produced >= 0
                            ? '+${r.suggested - r.produced}'
                            : (r.suggested - r.produced).toString(),
                        r.orderPieces,
                      ),
                      style: _muted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (up.isNotEmpty)
                _line(l10n.rpRaise, up.take(3).join(', '), BoColors.success),
              if (down.isNotEmpty)
                _line(l10n.rpLower, down.take(3).join(', '), BoColors.danger),
              _line(
                l10n.rpOrdersTomorrow,
                l10n.rpOrdersPieces(r.orderTickets, r.orderPieces),
                BoColors.ink,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: BoColors.neutralBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(l10n.rpSuggestionNote, style: _muted),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('production-download'),
                style: FilledButton.styleFrom(
                  backgroundColor: BoColors.accent,
                  minimumSize: const Size(0, 48),
                ),
                icon: Icon(
                  widget.printList == null ? Icons.download : Icons.print,
                ),
                label: Text(
                  widget.printList == null
                      ? l10n.rpBakerList
                      : l10n.rpBakerPrint,
                ),
                onPressed: r.suggested == 0
                    ? null
                    : () => widget.printList == null ? _download(r) : _print(r),
              ),
            ],
          ),
        );
        return ListView(
          key: const Key('production'),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text(l10n.rpProductionHint, style: _muted.copyWith(fontSize: 13.5)),
            const SizedBox(height: 12),
            Row(
              children: [
                _stat(
                  'production-made',
                  l10n.reportsProduced,
                  l10n.rpPieces(r.produced),
                  l10n.rpMadeNote,
                  BoColors.ink,
                ),
                const SizedBox(width: 12),
                _stat(
                  'production-sold',
                  l10n.reportsSold,
                  l10n.rpPieces(r.sold),
                  l10n.rpSoldNote(pct),
                  BoColors.accentInk,
                ),
                const SizedBox(width: 12),
                _stat(
                  'production-left',
                  l10n.rpLeft,
                  l10n.rpPieces(r.left),
                  l10n.rpLeftNote,
                  BoColors.warning,
                ),
                const SizedBox(width: 12),
                _stat(
                  'production-waste',
                  l10n.reportsWaste,
                  l10n.rpPiecesPct(r.wasted, wastePct),
                  '',
                  BoColors.danger,
                ),
                const SizedBox(width: 12),
                _stat(
                  'production-lost',
                  l10n.rpLost,
                  r.lostCents == 0 ? '—' : '~${formatCents(r.lostCents)}',
                  l10n.rpLostNote(soldOut),
                  BoColors.danger,
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, c) => c.maxWidth < 1000
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [table, const SizedBox(height: 14), side],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: table),
                        const SizedBox(width: 14),
                        SizedBox(width: 290, child: side),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _delta(int d) {
    if (d == 0) return _Pill('=', BoColors.neutralBg, BoColors.neutral);
    return d > 0
        ? _Pill('▲ $d', BoColors.successBg, BoColors.success)
        : _Pill('▼ ${-d}', BoColors.dangerBg, BoColors.danger);
  }

  Widget _line(String label, String value, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13.5)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}

/// One product's day, from the right: how it sold against a normal day,
/// the earlier same weekdays, and how tomorrow's number was worked out.
Future<void> showProductionItem(
  BuildContext context,
  WidgetRef ref,
  String variantId, {
  required String date,
  String? branchId,
  InsightsSource? source,
}) {
  final future = fetchProductionItem(
    source ?? ref.read(insightsSourceProvider),
    variantId,
    date: date,
    branchId: branchId,
  );
  final l10n = AppLocalizations.of(context)!;
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: l10n.rpClose,
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) => Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: BoColors.surface,
        elevation: 12,
        child: SizedBox(
          width: 760,
          height: double.infinity,
          child: ProductionItemPanel(future: future),
        ),
      ),
    ),
    transitionBuilder: (context, a, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

class ProductionItemPanel extends StatelessWidget {
  const ProductionItemPanel({super.key, required this.future});

  final Future<ProductionItem> future;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<ProductionItem>(
      future: future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: AdminErrorBanner(
              message: commonAdminError(l10n, snap.error!),
            ),
          );
        }
        final p = snap.data;
        if (p == null) return const Center(child: CircularProgressIndicator());
        final wd = weekdayName(l10n, p.date);
        double? outHour;
        if (p.soldOutAt != null) {
          final hm = p.soldOutAt!.split(':').map(int.parse).toList();
          outHour = hm[0] + hm[1] / 60;
        }
        return ListView(
          key: const Key('production-item'),
          padding: const EdgeInsets.fromLTRB(26, 22, 26, 22),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.rpItemSub(p.category, wd, shortDate(l10n, p.date)),
                        style: _muted.copyWith(fontSize: 13),
                      ),
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('production-item-close'),
                  tooltip: l10n.rpClose,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _stat(
                  'item-made',
                  l10n.reportsProduced,
                  p.produced.toString(),
                  '',
                  BoColors.ink,
                ),
                const SizedBox(width: 10),
                _stat(
                  'item-sold',
                  l10n.reportsSold,
                  p.sold.toString(),
                  p.produced == 0
                      ? ''
                      : l10n.rpSoldNote((p.sold * 100 / p.produced).round()),
                  BoColors.accentInk,
                ),
                const SizedBox(width: 10),
                _stat(
                  'item-out',
                  l10n.rpSoldOutCol,
                  p.soldOutAt ?? '—',
                  p.lostPieces == 0 ? '' : l10n.rpMissing(p.lostPieces),
                  p.soldOutAt == null ? BoColors.ink : BoColors.danger,
                ),
                const SizedBox(width: 10),
                _stat(
                  'item-lost',
                  l10n.rpLost,
                  p.lostCents == 0 ? '—' : '~${formatCents(p.lostCents)}',
                  '',
                  BoColors.danger,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Card2(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CardTitle(l10n.rpHowItSold),
                  SizedBox(
                    height: 280,
                    child: CustomPaint(
                      key: const Key('production-item-chart'),
                      painter: HourLines(
                        today: [for (final h in p.hours) h],
                        normal: p.normalHours,
                        made: p.produced == 0 ? null : p.produced,
                        soldOutHour: outHour,
                        to: 21,
                      ),
                    ),
                  ),
                  Text(l10n.rpItemChartHint(wd), style: _muted),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Card2(
                    padding: 0,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        horizontalMargin: 12,
                        headingRowHeight: 40,
                        dataRowMinHeight: 36,
                        dataRowMaxHeight: 40,
                        columnSpacing: 10,
                        headingTextStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: BoColors.muted,
                        ),
                        columns: [
                          DataColumn(label: Text(l10n.rpPastDays(wd))),
                          DataColumn(
                            label: Text(l10n.reportsProduced),
                            numeric: true,
                          ),
                          DataColumn(
                            label: Text(l10n.reportsSold),
                            numeric: true,
                          ),
                          DataColumn(label: Text(l10n.rpSoldOutCol)),
                          DataColumn(label: Text(l10n.rpLeft), numeric: true),
                        ],
                        rows: [
                          for (final d in p.past)
                            DataRow(
                              cells: [
                                DataCell(Text(shortDate(l10n, d.date))),
                                DataCell(Text(d.produced.toString())),
                                DataCell(Text(d.sold.toString())),
                                DataCell(
                                  d.soldOutAt == null
                                      ? Text(l10n.rpNo)
                                      : _Pill(
                                          d.soldOutAt!,
                                          BoColors.dangerBg,
                                          BoColors.danger,
                                        ),
                                ),
                                DataCell(
                                  Text(d.left == 0 ? '—' : d.left.toString()),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(width: 240, child: _HowCalculated(item: p)),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _HowCalculated extends StatelessWidget {
  const _HowCalculated({required this.item});

  final ProductionItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final wd = weekdayName(l10n, item.tomorrow);
    Widget line(String label, String value, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5))),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
    return Container(
      key: const Key('production-item-calc'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BoColors.accentSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.rpCalcTitle(wd).toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: BoColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          line(l10n.rpCalcAverage(wd), item.averageSold.toString()),
          if (item.soldOutExtra > 0)
            line(
              l10n.rpCalcSoldOut(item.soldOutDays),
              '+ ${item.soldOutExtra}',
              color: BoColors.success,
            ),
          if (item.orderPieces > 0)
            line(l10n.rpCalcOrders, '+ ${item.orderPieces}'),
          const Divider(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.rpSuggested,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              Text(
                item.suggested.toString(),
                key: const Key('production-item-suggested'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: BoColors.accentInk,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
