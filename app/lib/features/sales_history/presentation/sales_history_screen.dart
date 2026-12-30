import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/models/branch.dart';
import '../../../core/money/money.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../cash/data/shift_repository.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/business_info.dart';
import '../../printing/domain/escpos.dart';
import '../../printing/domain/z_document.dart';
import '../../sale/domain/ticket.dart';
import '../../sale/data/refund_repository.dart';
import '../../sale/presentation/refund_dialog.dart';
import '../data/sales_history_repository.dart';
import 'date_range_dialog.dart';

enum _Range { today, yesterday, week, date }

enum _Filter { refunded, voided, prepaid }

String _rangeLabel(BuildContext context, DateTimeRange r) {
  final m = MaterialLocalizations.of(context);
  if (dayOf(r.start) == dayOf(r.end)) return m.formatShortMonthDay(r.start);
  return '${m.formatShortMonthDay(r.start)} – ${m.formatShortMonthDay(r.end)}';
}

String _two(int n) => n.toString().padLeft(2, '0');
String _hm(DateTime t) {
  final l = t.toLocal();
  return '${_two(l.hour)}:${_two(l.minute)}';
}

/// The reprinted ticket: the sale as it was, marked as a copy.
List<PrintLine> reprintDocument(
  AppLocalizations l10n,
  HistorySale s,
  HistoryDetail d, {
  String? branch,
  BusinessInfo business = BusinessInfo.demo,
  required DateTime now,
}) => [
  PrintLine(business.tradeName, bold: true, center: true, large: true),
  if (branch != null) PrintLine(branch, bold: true, center: true),
  PrintLine(business.branchAddress, center: true),
  const PrintLine.rule(),
  PrintLine(l10n.hiCopy, bold: true, center: true),
  PrintLine(l10n.receiptFolio(s.folio), bold: true, center: true),
  PrintLine(formatPrintDate(s.occurredAt), center: true),
  PrintLine(l10n.receiptCashier(s.cashierName), center: true),
  const PrintLine.rule(),
  for (final l in d.lines)
    PrintLine(
      l10n.receiptLineQty(l.quantity, l.name),
      right: formatCents(l.netCents),
    ),
  const PrintLine.rule(),
  PrintLine(
    l10n.saleTotal,
    right: formatCents(d.totalCents),
    bold: true,
    large: true,
  ),
  PrintLine(l10n.receiptTaxIncluded),
  if (d.prepaid)
    PrintLine(l10n.receiptPaidFromBalance, bold: true)
  else if (d.tenderedCents != null) ...[
    PrintLine(l10n.receiptCash, right: formatCents(d.tenderedCents!)),
    PrintLine(l10n.receiptChange, right: formatCents(d.changeCents ?? 0)),
  ],
  if (d.refundedCents > 0)
    PrintLine(l10n.hiRefunded, right: '-${formatCents(d.refundedCents)}'),
  const PrintLine.rule(),
  PrintLine.barcode(s.folio),
  PrintLine(l10n.hiReprintedAt(formatPrintDate(now)), center: true),
];

/// **Historial de ventas** on the till (M26). A cashier sees the sales of
/// their open shift on this till, read from the till itself so it works
/// offline; a manager sees the whole branch by day; the owner also picks
/// the branch. Each ticket can be reprinted or returned.
class SalesHistoryScreen extends ConsumerStatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  ConsumerState<SalesHistoryScreen> createState() => _SalesHistoryState();
}

class _SalesHistoryState extends ConsumerState<SalesHistoryScreen> {
  _Range _range = _Range.today;
  DateTimeRange? _custom;
  String _query = '';
  final Set<_Filter> _filters = {};
  String? _cashier;
  String? _branchId;
  List<Branch> _branches = const [];
  List<HistorySale>? _sales;
  bool _offline = false;
  bool _noShift = false;
  String? _selectedId;
  int _load = 0;

  bool get _branchWide =>
      ref.read(tillSessionProvider)?.hasPermission('reports.branch') == true;
  bool get _allBranches =>
      ref.read(tillSessionProvider)?.hasPermission('reports.all') == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reload();
      if (_allBranches) _loadBranches();
    });
  }

  Future<void> _loadBranches() async {
    try {
      final list = await ref.read(restClientProvider).branches.listBranches();
      if (mounted) {
        setState(
          () => _branches = [
            for (final b in list)
              if (b.isActive) b,
          ],
        );
      }
    } catch (_) {}
  }

  bool get _multiDay {
    final (from, to) = _window();
    return to.difference(from) > const Duration(hours: 25);
  }

  (DateTime, DateTime) _window() {
    final now = ref.read(saleClockProvider)().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    return switch (_range) {
      _Range.today => (today, today.add(const Duration(days: 1))),
      _Range.yesterday => (today.subtract(const Duration(days: 1)), today),
      _Range.week => (
        today.subtract(const Duration(days: 6)),
        today.add(const Duration(days: 1)),
      ),
      _Range.date => (
        dayOf(_custom!.start),
        dayOf(_custom!.end).add(const Duration(days: 1)),
      ),
    };
  }

  Future<void> _reload() async {
    final load = ++_load;
    setState(() {
      _sales = null;
      _offline = false;
      _noShift = false;
    });
    final repo = ref.read(salesHistoryRepositoryProvider);
    List<HistorySale> sales;
    var offline = false;
    var noShift = false;
    if (_branchWide) {
      final (from, to) = _window();
      try {
        final branch =
            _branchId ?? await ref.read(enrolledBranchIdProvider.future);
        sales = await repo.server(from: from, to: to, branchId: branch);
      } catch (_) {
        offline = true;
        sales = await repo.local(from: from, to: to);
      }
    } else {
      final shift = await ref.read(shiftRepositoryProvider).current();
      if (shift == null) {
        noShift = true;
        sales = const [];
      } else {
        sales = await repo.local(shiftId: shift.id);
      }
    }
    if (!mounted || load != _load) return;
    setState(() {
      _sales = sales;
      _offline = offline;
      _noShift = noShift;
      if (!sales.any((s) => s.id == _selectedId)) {
        _selectedId = sales.isEmpty ? null : sales.first.id;
      }
    });
  }

  bool _matches(HistorySale s) {
    if (_cashier != null && s.cashierName != _cashier) return false;
    if (_filters.contains(_Filter.refunded) && !s.refunded) return false;
    if (_filters.contains(_Filter.voided) && !s.voided) return false;
    if (_filters.contains(_Filter.prepaid) && !s.prepaid) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final total = formatCents(s.totalCents).replaceAll(',', '');
    return s.folio.toLowerCase().contains(q) ||
        (s.summary ?? '').toLowerCase().contains(q) ||
        s.cashierName.toLowerCase().contains(q) ||
        total.contains(q.replaceAll(',', ''));
  }

  Widget _kpi(String label, String value, {Color? color, Key? key}) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceHighlight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          Text(
            value,
            key: key,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _chip(String label, bool on, VoidCallback tap, {Key? key}) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: FilterChip(
      key: key,
      label: Text(label),
      selected: on,
      showCheckmark: false,
      onSelected: (_) => tap(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(tillSessionProvider);
    final branchWide = session?.hasPermission('reports.branch') == true;
    final all = _sales;
    final shown = all == null ? const <HistorySale>[] : all.where(_matches);
    final list = shown.toList();
    final counted = [
      for (final s in list)
        if (!s.voided) s,
    ];
    final sold = counted.fold(0, (a, s) => a + s.totalCents - s.refundedCents);
    final returned = list.fold(0, (a, s) => a + s.refundedCents);
    final cashiers = {
      for (final s in all ?? const <HistorySale>[]) s.cashierName,
    }.toList()..sort();
    final selected =
        list.where((s) => s.id == _selectedId).firstOrNull ?? list.firstOrNull;

    return Row(
      key: const Key('sales-history'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.hiTitle,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amberGlow,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          branchWide ? l10n.hiScopeBranch : l10n.hiScopeShift,
                          key: const Key('history-scope'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryAmberHover,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (_branches.length > 1)
                      DropdownButton<String?>(
                        key: const Key('history-branch'),
                        value: _branchId,
                        hint: Text(l10n.hiThisBranch),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text(l10n.hiThisBranch),
                          ),
                          for (final b in _branches)
                            DropdownMenuItem(value: b.id, child: Text(b.name)),
                        ],
                        onChanged: (v) {
                          setState(() => _branchId = v);
                          _reload();
                        },
                      ),
                    IconButton(
                      key: const Key('history-refresh'),
                      tooltip: l10n.hiRefresh,
                      icon: const Icon(Icons.refresh),
                      onPressed: _reload,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (branchWide) ...[
                      SegmentedButton<_Range>(
                        key: const Key('history-range'),
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: _Range.today,
                            label: Text(l10n.hiToday),
                          ),
                          ButtonSegment(
                            value: _Range.yesterday,
                            label: Text(l10n.hiYesterday),
                          ),
                          ButtonSegment(
                            value: _Range.week,
                            label: Text(l10n.hiWeek),
                          ),
                          ButtonSegment(
                            value: _Range.date,
                            icon: const Icon(Icons.date_range, size: 18),
                            label: Text(
                              _custom == null
                                  ? l10n.drPick
                                  : _rangeLabel(context, _custom!),
                            ),
                          ),
                        ],
                        selected: {_range},
                        // Tapping the dates segment again opens the picker
                        // again, so a chosen range can be changed.
                        emptySelectionAllowed: true,
                        onSelectionChanged: (s) async {
                          final r = s.isEmpty ? _range : s.first;
                          if (r == _Range.date) {
                            final now = ref.read(saleClockProvider)().toLocal();
                            final picked = await showSalesRangeDialog(
                              context,
                              today: now,
                              first: DateTime(now.year - 2, now.month),
                              initial: _custom,
                            );
                            if (picked == null) return;
                            _custom = picked;
                          } else if (s.isEmpty) {
                            return;
                          }
                          setState(() => _range = r);
                          _reload();
                        },
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: TextField(
                        key: const Key('history-search'),
                        decoration: InputDecoration(
                          isDense: true,
                          prefixIcon: const Icon(Icons.search, size: 20),
                          hintText: l10n.hiSearch,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (branchWide && cashiers.length > 1)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: DropdownButton<String?>(
                            key: const Key('history-cashier'),
                            value: _cashier,
                            hint: Text(l10n.hiAllCashiers),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(l10n.hiAllCashiers),
                              ),
                              for (final c in cashiers)
                                DropdownMenuItem(value: c, child: Text(c)),
                            ],
                            onChanged: (v) => setState(() => _cashier = v),
                          ),
                        ),
                      for (final (f, label) in [
                        (_Filter.refunded, l10n.hiWithRefund),
                        (_Filter.voided, l10n.hiVoided),
                        (_Filter.prepaid, l10n.hiPrepaid),
                      ])
                        _chip(
                          label,
                          _filters.contains(f),
                          () => setState(
                            () => _filters.contains(f)
                                ? _filters.remove(f)
                                : _filters.add(f),
                          ),
                          key: Key('history-filter-${f.name}'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_offline)
                  Container(
                    key: const Key('history-offline'),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.amberGlow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      l10n.hiOffline,
                      style: const TextStyle(
                        color: AppColors.primaryAmberHover,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    _kpi(
                      l10n.hiSold,
                      formatCents(sold),
                      key: const Key('history-sold'),
                    ),
                    const SizedBox(width: 10),
                    _kpi(
                      l10n.hiTickets,
                      '${counted.length}',
                      key: const Key('history-count'),
                    ),
                    const SizedBox(width: 10),
                    _kpi(
                      l10n.hiAverage,
                      formatCents(
                        counted.isEmpty ? 0 : (sold / counted.length).round(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _kpi(
                      l10n.hiReturned,
                      returned == 0
                          ? formatCents(0)
                          : '-${formatCents(returned)}',
                      color: returned > 0 ? AppColors.alertRed : null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: all == null
                      ? const Center(child: CircularProgressIndicator())
                      : list.isEmpty
                      ? Center(
                          child: Text(
                            _noShift
                                ? l10n.hiNoShift
                                : all.isEmpty
                                ? l10n.hiEmpty
                                : l10n.pdNoMatch,
                            key: const Key('history-empty'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : _Table(
                          sales: list,
                          selectedId: selected?.id,
                          showCashier: branchWide,
                          withDate: _multiDay,
                          onTap: (s) => setState(() => _selectedId = s.id),
                        ),
                ),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 1, color: AppColors.surfaceHighlight),
        SizedBox(
          width: 400,
          child: selected == null
              ? Center(
                  child: Text(
                    l10n.hiPick,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                )
              : _DetailPanel(
                  key: ValueKey('history-panel-${selected.id}'),
                  sale: selected,
                  onChanged: _reload,
                ),
        ),
      ],
    );
  }
}

Widget statusChip(AppLocalizations l10n, HistorySale s) {
  final (label, fg, bg) = switch (s.status) {
    'VOIDED' => (
      l10n.hiStatusVoided,
      AppColors.warningOrange,
      AppColors.amberGlow,
    ),
    'REFUNDED' => (
      l10n.hiStatusRefunded,
      AppColors.alertRed,
      AppColors.alertRedBg,
    ),
    'PARTIALLY_REFUNDED' => (
      l10n.hiStatusPartial,
      AppColors.alertRed,
      AppColors.alertRedBg,
    ),
    _ => (l10n.hiStatusPaid, AppColors.successGreen, AppColors.successGreenBg),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600),
    ),
  );
}

class _Table extends StatelessWidget {
  const _Table({
    required this.sales,
    required this.selectedId,
    required this.showCashier,
    required this.onTap,
    this.withDate = false,
  });

  /// More than one day is shown, so each row says which day too.
  final bool withDate;
  final List<HistorySale> sales;
  final String? selectedId;
  final bool showCashier;
  final ValueChanged<HistorySale> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const head = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: AppColors.textMuted,
    );
    Widget cell(Widget child, {int flex = 1, bool end = false}) => Expanded(
      flex: flex,
      child: Align(
        alignment: end ? Alignment.centerRight : Alignment.centerLeft,
        child: child,
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceHighlight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: AppColors.backgroundDeep,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                cell(Text(l10n.hiColTime, style: head)),
                cell(Text(l10n.hiColFolio, style: head), flex: 2),
                if (showCashier)
                  cell(Text(l10n.hiColCashier, style: head), flex: 2),
                cell(Text(l10n.hiColProducts, style: head), flex: 3),
                cell(Text(l10n.hiColTotal, style: head), end: true),
                const SizedBox(width: 12),
                SizedBox(width: 120, child: Text(l10n.hiColState, style: head)),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              key: const Key('history-list'),
              itemCount: sales.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.surfaceElevated),
              itemBuilder: (context, i) {
                final s = sales[i];
                final on = s.id == selectedId;
                return Material(
                  key: Key('history-${s.folio}'),
                  color: on ? AppColors.amberGlow : Colors.transparent,
                  child: InkWell(
                    onTap: () => onTap(s),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          cell(
                            Text(
                              withDate
                                  ? '${s.occurredAt.toLocal().day}/${_two(s.occurredAt.toLocal().month)} ${_hm(s.occurredAt)}'
                                  : _hm(s.occurredAt),
                            ),
                          ),
                          cell(
                            Text(
                              s.folio,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: on
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            flex: 2,
                          ),
                          if (showCashier)
                            cell(
                              Text(
                                s.cashierName,
                                overflow: TextOverflow.ellipsis,
                              ),
                              flex: 2,
                            ),
                          cell(
                            Text(
                              s.summary?.isNotEmpty == true
                                  ? s.summary!
                                  : l10n.hiItems(s.lineCount),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                              ),
                            ),
                            flex: 3,
                          ),
                          cell(
                            Text(
                              formatCents(s.totalCents),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            end: true,
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 120,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: statusChip(l10n, s),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailPanel extends ConsumerStatefulWidget {
  const _DetailPanel({super.key, required this.sale, required this.onChanged});

  final HistorySale sale;
  final VoidCallback onChanged;

  @override
  ConsumerState<_DetailPanel> createState() => _DetailPanelState();
}

class _DetailPanelState extends ConsumerState<_DetailPanel> {
  HistoryDetail? _detail;
  bool _failed = false;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    ref
        .read(salesHistoryRepositoryProvider)
        .detail(widget.sale)
        .then((d) {
          if (mounted) setState(() => _detail = d);
        })
        .catchError((_) {
          if (mounted) setState(() => _failed = true);
        });
  }

  Future<void> _reprint() async {
    final l10n = AppLocalizations.of(context)!;
    final d = _detail;
    if (d == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _printing = true);
    final ok = await ref
        .read(printerServiceProvider)
        .print(
          reprintDocument(
            l10n,
            widget.sale,
            d,
            branch: ref.read(enrolledBranchNameProvider).value,
            business: ref.read(businessInfoProvider),
            now: ref.read(saleClockProvider)(),
          ),
        );
    if (!mounted) return;
    setState(() => _printing = false);
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? l10n.hiReprinted : l10n.hiPrintFailed)),
    );
  }

  Future<void> _refund() async {
    final result = await showRefundFlow(
      context,
      RefundKind.refund,
      folio: widget.sale.folio,
    );
    if (result != null && mounted) {
      await showRefundDone(context, RefundKind.refund, result);
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final s = widget.sale;
    final d = _detail;
    Widget row(
      String a,
      String b, {
      bool big = false,
      Color? color,
      Key? key,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              a,
              style: TextStyle(
                fontSize: big ? 19 : 15,
                fontWeight: big ? FontWeight.w700 : FontWeight.w400,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              b,
              key: key,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: big ? 19 : 15,
                fontWeight: big ? FontWeight.w700 : FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
    final local = s.occurredAt.toLocal();
    return Padding(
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
                      l10n.hiWhenWho(
                        '${local.day}/${_two(local.month)} ${_hm(s.occurredAt)}',
                        s.cashierName,
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      s.folio,
                      key: const Key('history-folio'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              statusChip(l10n, s),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: d == null
                ? Center(
                    child: _failed
                        ? Text(
                            l10n.hiDetailFailed,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.textMuted),
                          )
                        : const CircularProgressIndicator(),
                  )
                : Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.surfaceHighlight),
                    ),
                    child: ListView(
                      children: [
                        for (final l in d.lines) ...[
                          row(
                            l10n.ordersLine(l.name, l.quantity),
                            formatCents(l.netCents),
                          ),
                          if (l.refunded > 0)
                            Text(
                              l10n.hiLineReturned(l.refunded),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.alertRed,
                              ),
                            ),
                        ],
                        const Divider(height: 20),
                        if (d.discountCents > 0)
                          row(
                            l10n.hiDiscount,
                            '-${formatCents(d.discountCents)}',
                          ),
                        row(
                          l10n.saleTotal,
                          formatCents(d.totalCents),
                          big: true,
                          key: const Key('history-total'),
                        ),
                        if (d.prepaid)
                          row(l10n.hiPaidWith, l10n.receiptPaidFromBalance)
                        else if (d.tenderedCents != null)
                          row(
                            l10n.hiCashGiven,
                            l10n.hiCashChange(
                              formatCents(d.tenderedCents!),
                              formatCents(d.changeCents ?? 0),
                            ),
                          ),
                        if (d.refundedCents > 0)
                          row(
                            l10n.hiRefunded,
                            '-${formatCents(d.refundedCents)}',
                            color: AppColors.alertRed,
                          ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 56,
            child: FilledButton.icon(
              key: const Key('history-reprint'),
              icon: const Icon(Icons.print_outlined),
              label: Text(l10n.hiReprint, style: const TextStyle(fontSize: 16)),
              onPressed: d == null || _printing ? null : _reprint,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('history-refund'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.undo),
            label: Text(l10n.hiRefund),
            onPressed: s.voided || s.status == 'REFUNDED' ? null : _refund,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.hiRefundHint,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
