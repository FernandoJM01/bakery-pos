import 'package:bakery_pos/features/backoffice/common/date_range_popover.dart';
import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/generated/models/device.dart';
import 'package:bakery_pos/core/api/generated/models/discount_kind.dart';
import 'package:bakery_pos/core/api/generated/models/discount_reason.dart';
import 'package:bakery_pos/core/api/generated/models/refund_kind.dart';
import 'package:bakery_pos/core/api/generated/models/refund_reason.dart';
import 'package:bakery_pos/core/api/generated/models/sale.dart';
import 'package:bakery_pos/core/api/generated/models/sale_status.dart';
import 'package:bakery_pos/core/api/generated/models/payment_method.dart';
import 'package:bakery_pos/core/api/generated/models/sale_counts.dart';
import 'package:bakery_pos/core/api/generated/models/sale_status_group.dart';
import 'package:bakery_pos/core/api/generated/models/sale_summary.dart';
import 'package:bakery_pos/core/api/generated/models/sales_group.dart';
import 'package:bakery_pos/core/api/generated/models/sales_report.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/core/download/save_file.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:bakery_pos/core/api/generated/models/staff.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/features/staff/data/staff_admin_service.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Devices for naming the till of a sale. Managers without
/// `devices.manage` get an error here, and the screen shows a dash instead.
final salesDevicesProvider = FutureProvider.autoDispose<List<Device>>(
  (ref) => ref.read(restClientProvider).devices.listDevices(),
);

String saleStatusLabel(SaleStatus status, AppLocalizations l10n) =>
    switch (status) {
      SaleStatus.completed => l10n.salesStatusCompleted,
      SaleStatus.partiallyRefunded => l10n.salesStatusPartiallyRefunded,
      SaleStatus.refunded => l10n.salesStatusRefunded,
      SaleStatus.voided => l10n.salesStatusVoided,
      _ => status.json ?? '—',
    };

String _discountReasonLabel(DiscountReason r, AppLocalizations l10n) =>
    switch (r) {
      DiscountReason.frequentCustomer => l10n.saleReasonFrequent,
      DiscountReason.damaged => l10n.saleReasonDamaged,
      DiscountReason.promotion => l10n.saleReasonPromotion,
      DiscountReason.other => l10n.saleReasonOther,
      _ => r.json ?? '—',
    };

String _refundReasonLabel(RefundReason r, AppLocalizations l10n) => switch (r) {
  RefundReason.customerReturn => l10n.refundReasonCustomerReturn,
  RefundReason.wrongItem => l10n.refundReasonWrongItem,
  RefundReason.quality => l10n.refundReasonQuality,
  RefundReason.cashierError => l10n.refundReasonCashierError,
  RefundReason.other => l10n.refundReasonOther,
  _ => r.json ?? '—',
};

String _day(DateTime d) => formatAdminDateTime(d).split(' ').first;

/// Back office Ventas, design option A (chosen by Fernando on 11 Dec 2026):
/// four figures for the period against the one before, quick filters,
/// a table that shows what was sold, and the ticket in a side panel.
/// The owner sees every branch; a manager with `reports.branch` only their
/// own, which the server enforces.
class SalesAdminScreen extends ConsumerStatefulWidget {
  const SalesAdminScreen({super.key, this.today});

  /// For tests; defaults to now. The screen opens on the last 7 days.
  final DateTime? today;

  @override
  ConsumerState<SalesAdminScreen> createState() => _SalesAdminScreenState();
}

/// The figures for one period and the one just before it.
class _Kpis {
  const _Kpis(this.now, this.before);
  final SalesReport now;
  final SalesReport before;
}

String _localDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class _SalesAdminScreenState extends ConsumerState<SalesAdminScreen> {
  static const _pageSize = 50;

  late final DateTime _today = DateUtils.dateOnly(
    widget.today ?? DateTime.now(),
  );
  String? _branchId;
  late DateTimeRange? _range = DateTimeRange(
    start: _today.subtract(const Duration(days: 6)),
    end: _today,
  );
  SaleStatusGroup? _status;
  String? _query;
  final _search = TextEditingController();

  final List<SaleSummary> _items = [];
  SaleCounts? _counts;
  String? _nextCursor;
  bool _loading = true;
  String? _error;
  _Kpis? _kpis;
  SaleSummary? _open;
  bool _exporting = false;

  /// A response for an older request (a filter changed meanwhile) is
  /// dropped instead of mixing rows from two filters.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    _load(reset: true);
    _loadKpis();
  }

  Future<void> _load({required bool reset}) async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref
          .read(restClientProvider)
          .sales
          .listSales(
            limit: _pageSize,
            branchId: _branchId,
            q: _query,
            statusGroup: _status,
            from: _range?.start.toUtc(),
            // Through the end of the last chosen day.
            to: _range?.end.add(const Duration(days: 1)).toUtc(),
            cursor: reset ? null : _nextCursor,
          );
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) {
          _items.clear();
          _counts = page.counts;
        }
        _items.addAll(page.items);
        _nextCursor = page.nextCursor;
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        final l10n = AppLocalizations.of(context)!;
        setState(() {
          if (reset) {
            _items.clear();
            _counts = null;
          }
          _nextCursor = null;
          _error = apiErrorCode(e) == 'PERMISSION_DENIED'
              ? l10n.salesForbidden
              : commonAdminError(l10n, e);
        });
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  /// The figures follow the dates and the branch, not the status chips or
  /// the search, and compare with the same number of days just before.
  Future<void> _loadKpis() async {
    final range = _range;
    if (range == null) return setState(() => _kpis = null);
    final days = range.end.difference(range.start).inDays + 1;
    final beforeEnd = range.start.subtract(const Duration(days: 1));
    final beforeStart = beforeEnd.subtract(Duration(days: days - 1));
    final api = ref.read(restClientProvider).reports;
    try {
      final results = await Future.wait([
        api.getSalesReport(
          from: _localDate(range.start),
          to: _localDate(range.end),
          groupBy: SalesGroup.day,
          branchId: _branchId,
        ),
        api.getSalesReport(
          from: _localDate(beforeStart),
          to: _localDate(beforeEnd),
          groupBy: SalesGroup.day,
          branchId: _branchId,
        ),
      ]);
      if (!mounted || range != _range) return;
      setState(() => _kpis = _Kpis(results[0], results[1]));
    } catch (_) {
      // Managers asking for another branch get the error in the list.
      if (mounted) setState(() => _kpis = null);
    }
  }

  /// The rows the filters match as a spreadsheet (option A's
  /// "Exportar Excel"); the server caps it at 20,000 sales.
  Future<void> _export() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    try {
      final range = _range;
      final res = await ref
          .read(dioProvider)
          .get<List<int>>(
            '/v1/sales/export',
            queryParameters: {
              'format': 'xlsx',
              'branchId': ?_branchId,
              'q': ?_query,
              'statusGroup': ?_status?.json,
              if (range != null) ...{
                'from': range.start.toUtc().toIso8601String(),
                'to': range.end
                    .add(const Duration(days: 1))
                    .toUtc()
                    .toIso8601String(),
              },
            },
            options: Options(responseType: ResponseType.bytes),
          );
      final bytes = Uint8List.fromList(res.data!);
      // An Excel file is a zip, which starts with "PK".
      final excel = bytes.length > 1 && bytes[0] == 0x50 && bytes[1] == 0x4B;
      final name =
          RegExp(r'filename="([^"]+)"')
              .firstMatch(res.headers.value('content-disposition') ?? '')
              ?.group(1) ??
          (excel ? 'ventas.xlsx' : 'ventas.csv');
      await saveFile(
        name,
        bytes,
        excel
            ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
            : 'text/csv',
      );
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.reportsExported(name))),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _setFilter(VoidCallback change, {bool kpis = false}) {
    setState(() {
      change();
      _open = null;
    });
    _load(reset: true);
    if (kpis) _loadKpis();
  }

  void _runSearch() {
    final text = _search.text.trim();
    // The server needs two letters; one would match nearly everything.
    _setFilter(() => _query = text.length < 2 ? null : text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final branchNames = {for (final b in branches) b.id: b.name};
    final branchCodes = {for (final b in branches) b.id: b.code};

    final phone = isAdminPhone(context);
    final page = ListView(
      key: const Key('sales-list'),
      padding: phone
          ? const EdgeInsets.fromLTRB(16, 12, 16, 24)
          : const EdgeInsets.fromLTRB(28, 22, 28, 28),
      children: [
        AdminPageHeader(
          title: l10n.salesTitle,
          actions: [
            IconButton(
              key: const Key('refresh-sales-button'),
              icon: const Icon(Icons.refresh),
              tooltip: l10n.commonRefresh,
              onPressed: _loading ? null : _reload,
            ),
            OutlinedButton.icon(
              key: const Key('sales-export'),
              onPressed: _exporting || _items.isEmpty ? null : _export,
              icon: _exporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download, size: 18),
              label: Text(l10n.salesExportExcel),
            ),
          ],
        ),
        if (!phone) const SizedBox(height: 16),
        _KpiRow(kpis: _kpis, range: _range),
        const SizedBox(height: 16),
        _filters(l10n, branches, phone),
        const SizedBox(height: 16),
        if (_error != null) ...[
          AdminErrorBanner(message: _error!),
          const SizedBox(height: 12),
        ],
        _SalesTable(
          items: _items,
          loading: _loading,
          selectedId: _open?.id,
          branchNames: branchNames,
          branchCodes: branchCodes,
          firstBranchId: branches.isEmpty ? null : branches.first.id,
          onTap: (s) => setState(() => _open = _open?.id == s.id ? null : s),
          footer: _items.isEmpty
              ? null
              : Row(
                  children: [
                    Text(
                      l10n.salesShowing(
                        _items.length,
                        _counts == null
                            ? _items.length
                            : switch (_status) {
                                SaleStatusGroup.completed => _counts!.completed,
                                SaleStatusGroup.refunded => _counts!.refunded,
                                SaleStatusGroup.voided => _counts!.voided,
                                _ => _counts!.all,
                              },
                      ),
                      key: const Key('sales-summary'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: BoColors.muted,
                      ),
                    ),
                    const Spacer(),
                    if (_nextCursor != null)
                      OutlinedButton(
                        key: const Key('sales-load-more'),
                        onPressed: _loading ? null : () => _load(reset: false),
                        child: Text(l10n.salesLoadMore),
                      ),
                  ],
                ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: BoColors.page,
      body: LayoutBuilder(
        builder: (context, c) {
          final panelWidth = c.maxWidth < 520 ? c.maxWidth : 400.0;
          return Stack(
            children: [
              Positioned.fill(child: page),
              if (_open != null)
                Positioned(
                  top: 0,
                  right: 0,
                  bottom: 0,
                  width: panelWidth,
                  child: _SalePanel(
                    key: ValueKey('panel-${_open!.id}'),
                    saleId: _open!.id,
                    onClose: () => setState(() => _open = null),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  bool get _defaultRange =>
      _range != null &&
      _range!.start == _today.subtract(const Duration(days: 6)) &&
      _range!.end == _today;

  Widget _filters(AppLocalizations l10n, List<dynamic> branches, bool phone) {
    if (!phone) return _filterControls(l10n, branches, false);
    return AdminFilterBar(
      key: const Key('sales-filter-bar'),
      activeCount:
          (_defaultRange ? 0 : 1) +
          (_branchId == null ? 0 : 1) +
          (_status == null ? 0 : 1),
      leading: _searchField(l10n),
      onClear: () => _setFilter(() {
        _range = DateTimeRange(
          start: _today.subtract(const Duration(days: 6)),
          end: _today,
        );
        _branchId = null;
        _status = null;
      }, kpis: true),
      builder: (_) => _filterControls(l10n, branches, true),
    );
  }

  Widget _searchField(AppLocalizations l10n) => SizedBox(
    height: 44,
    child: TextField(
      key: const Key('sales-folio-filter'),
      controller: _search,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _runSearch(),
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: l10n.salesSearchHint,
        isDense: true,
        filled: true,
        fillColor: BoColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        prefixIcon: const Icon(Icons.search, size: 18),
        suffixIcon: IconButton(
          key: const Key('sales-folio-search'),
          tooltip: l10n.salesSearchHint,
          icon: const Icon(Icons.arrow_forward, size: 18),
          onPressed: _runSearch,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: const BorderSide(color: BoColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: const BorderSide(color: BoColors.border),
        ),
      ),
    ),
  );

  Widget _filterControls(
    AppLocalizations l10n,
    List<dynamic> branches,
    bool phone,
  ) {
    final counts = _counts;
    final children = <Widget>[
      BoDateRangeButton(
        key: const Key('sales-date-filter'),
        label: _range == null
            ? l10n.auditAnyDate
            : _range!.start == _today.subtract(const Duration(days: 6)) &&
                  _range!.end == _today
            ? l10n.salesLast7Days
            : l10n.salesDateRange(_day(_range!.start), _day(_range!.end)),
        range: _range,
        today: _today,
        firstDate: DateTime(_today.year - 2),
        lastDate: _today,
        onPicked: (r) => _setFilter(() => _range = r, kpis: true),
      ),
      if (_range != null)
        IconButton(
          key: const Key('sales-clear-dates'),
          icon: const Icon(Icons.clear, size: 18),
          tooltip: l10n.auditClearDates,
          onPressed: () => _setFilter(() => _range = null, kpis: true),
        ),
      const SizedBox(width: 4),
      Wrap(
        key: const Key('sales-branch-filter'),
        spacing: 6,
        runSpacing: 6,
        children: [
          _Pill(
            key: const Key('sales-branch-all'),
            label: l10n.salesFilterAll,
            selected: _branchId == null,
            onTap: () => _setFilter(() => _branchId = null, kpis: true),
          ),
          for (final b in branches)
            _Pill(
              key: Key('sales-branch-${b.id}'),
              label: b.name as String,
              selected: _branchId == b.id,
              onTap: () =>
                  _setFilter(() => _branchId = b.id as String, kpis: true),
            ),
        ],
      ),
      const SizedBox(width: 4),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (key, label, group, n) in [
            ('all', l10n.salesFilterAll, null, counts?.all),
            (
              'completed',
              l10n.salesFilterCompleted,
              SaleStatusGroup.completed,
              counts?.completed,
            ),
            (
              'refunded',
              l10n.salesFilterRefunded,
              SaleStatusGroup.refunded,
              counts?.refunded,
            ),
            (
              'voided',
              l10n.salesFilterVoided,
              SaleStatusGroup.voided,
              counts?.voided,
            ),
          ])
            _Pill(
              key: Key('sales-status-$key'),
              label: label,
              count: n,
              selected: _status == group,
              onTap: () => _setFilter(() => _status = group),
            ),
        ],
      ),
      if (!phone) SizedBox(width: 280, child: _searchField(l10n)),
    ];
    if (!phone) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      );
    }
    // In the phone sheet: one group per line, each with its own label.
    Widget group(String label, List<Widget> items) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: BoColors.body,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: items,
          ),
        ],
      ),
    );
    final range = children.take(_range != null ? 2 : 1).toList();
    final rest = children
        .skip(_range != null ? 2 : 1)
        .where((w) => w is! SizedBox)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        group(l10n.salesFilterPeriod, range),
        group(l10n.staffBranch, [rest[0]]),
        group(l10n.salesFilterStatus, [rest[1]]),
      ],
    );
  }
}

/// A rounded filter button; dark when chosen, as in the mockup.
class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? BoColors.ink : BoColors.surface,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? BoColors.ink : BoColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: selected ? Colors.white : BoColors.body,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0x33FFFFFF)
                          : const Color(0xFFF0EEEA),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      count.toString(),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : BoColors.muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.kpis, required this.range});

  final _Kpis? kpis;
  final DateTimeRange? range;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = range;
    if (r == null) {
      return Text(
        l10n.salesKpiPickDates,
        key: const Key('sales-kpis-none'),
        style: const TextStyle(color: BoColors.muted),
      );
    }
    final k = kpis;
    // One value per day of the period, zero where nothing was sold.
    List<double> daily(int Function(dynamic row) pick) {
      final byDay = {for (final row in k?.now.items ?? const []) row.key: row};
      return [
        for (
          var d = r.start;
          !d.isAfter(r.end);
          d = DateTime(d.year, d.month, d.day + 1)
        )
          byDay[_localDate(d)] == null
              ? 0
              : pick(byDay[_localDate(d)]).toDouble(),
      ];
    }

    int net(dynamic t) => (t.netCents as int) - (t.refundCents as int);
    int avg(dynamic t) =>
        t.saleCount == 0 ? 0 : (t.netCents as int) ~/ (t.saleCount as int);

    final cards = [
      (
        'net',
        l10n.salesKpiNet,
        k == null ? null : formatCents(net(k.now.totals)),
        k == null ? null : (net(k.now.totals), net(k.before.totals)),
        daily(net),
        false,
      ),
      (
        'tickets',
        l10n.salesKpiTickets,
        k == null ? null : '${k.now.totals.saleCount}',
        k == null ? null : (k.now.totals.saleCount, k.before.totals.saleCount),
        daily((t) => t.saleCount as int),
        false,
      ),
      (
        'average',
        l10n.salesKpiAverage,
        k == null ? null : formatCents(avg(k.now.totals)),
        k == null ? null : (avg(k.now.totals), avg(k.before.totals)),
        daily(avg),
        false,
      ),
      (
        'refunds',
        l10n.salesKpiRefunds,
        k == null ? null : formatCents(k.now.totals.refundCents),
        k == null
            ? null
            : (k.now.totals.refundCents, k.before.totals.refundCents),
        daily((t) => t.refundCents as int),
        true,
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final perRow = c.maxWidth >= 900 ? 4 : 2;
        final w = (c.maxWidth - 12 * (perRow - 1)) / perRow;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (key, label, value, pair, series, lowerIsBetter)
                in cards)
              SizedBox(
                width: w,
                child: _KpiCard(
                  key: Key('sales-kpi-$key'),
                  label: label,
                  value: value,
                  change: pair,
                  series: series,
                  lowerIsBetter: lowerIsBetter,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.change,
    required this.series,
    required this.lowerIsBetter,
  });

  final String label;
  final String? value;
  final (int, int)? change;
  final List<double> series;

  /// Refunds going up is bad news, so it shows in red.
  final bool lowerIsBetter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = change;
    String? note;
    Color tone = BoColors.muted;
    if (c != null) {
      final (now, before) = c;
      if (before == 0) {
        note = now == 0 ? l10n.salesKpiSame : l10n.salesKpiNoPrevious;
      } else {
        final pct = (now - before) * 100 / before;
        final text = pct.abs().toStringAsFixed(1);
        if (pct.abs() < 0.05) {
          note = l10n.salesKpiSame;
        } else {
          note = pct > 0 ? l10n.salesKpiUp(text) : l10n.salesKpiDown(text);
          final good = (pct > 0) != lowerIsBetter;
          tone = good ? BoColors.success : BoColors.danger;
        }
      }
    }
    final spark = lowerIsBetter ? BoColors.danger : BoColors.accent;
    return Container(
      padding: isAdminPhone(context)
          ? const EdgeInsets.fromLTRB(12, 10, 12, 10)
          : const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: BoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BoColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value ?? '—',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.4,
                      color: BoColors.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  note ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tone,
                  ),
                ),
              ],
            ),
          ),
          // No room for the line beside the figure on a phone.
          if (!isAdminPhone(context)) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 84,
              height: 34,
              child: CustomPaint(painter: _Sparkline(series, spark)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Sparkline extends CustomPainter {
  _Sparkline(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final hi = values.reduce((a, b) => a > b ? a : b);
    final lo = values.reduce((a, b) => a < b ? a : b);
    final span = hi - lo == 0 ? 1 : hi - lo;
    final path = Path();
    for (final (i, v) in values.indexed) {
      final x = size.width * i / (values.length - 1);
      final y = size.height - 2 - (size.height - 4) * (v - lo) / span;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Sparkline old) =>
      old.color != color || old.values.join() != values.join();
}

// Warm tones only: the Claro palette has no blue.
const _avatarColors = [
  Color(0xFFC2410C),
  Color(0xFF9A3412),
  Color(0xFFB45309),
  Color(0xFFBE185D),
  Color(0xFF15803D),
  Color(0xFF57534E),
];

String _initials(String name) {
  final parts = name
      .replaceAll(RegExp(r'\([^)]*\)'), '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

(Color, Color) _statusColors(SaleStatus s) => switch (s) {
  SaleStatus.completed => (BoColors.success, BoColors.successBg),
  SaleStatus.voided => (BoColors.danger, BoColors.dangerBg),
  _ => (BoColors.warning, BoColors.warningBg),
};

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final SaleStatus status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _statusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              saleStatusLabel(status, AppLocalizations.of(context)!),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _payLabel(List<PaymentMethod> methods, AppLocalizations l10n) => [
  for (final m in methods)
    m == PaymentMethod.prepaid ? l10n.salesPayPrepaid : l10n.salesPayCash,
].join(' + ');

class _SalesTable extends StatelessWidget {
  const _SalesTable({
    required this.items,
    required this.loading,
    required this.selectedId,
    required this.branchNames,
    required this.branchCodes,
    required this.firstBranchId,
    required this.onTap,
    required this.footer,
  });

  final List<SaleSummary> items;
  final bool loading;
  final String? selectedId;
  final Map<String, String> branchNames;
  final Map<String, String> branchCodes;
  final String? firstBranchId;
  final ValueChanged<SaleSummary> onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const head = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: BoColors.muted,
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: BoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BoColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < adminPhoneBreakpoint) return _phone(l10n);
          final wide = c.maxWidth >= 1000;
          Widget row(List<(int?, double?, Widget)> cells, {Color? color}) =>
              Container(
                color: color,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    for (final (i, (flex, width, child)) in cells.indexed) ...[
                      if (i > 0) const SizedBox(width: 12),
                      if (width != null)
                        SizedBox(width: width, child: child)
                      else
                        Expanded(flex: flex ?? 1, child: child),
                    ],
                  ],
                ),
              );
          final header = row([
            (3, null, Text(l10n.salesColFolio, style: head)),
            (null, 120, Text(l10n.salesColBranch, style: head)),
            (2, null, Text(l10n.salesColCashier, style: head)),
            if (wide) (4, null, Text(l10n.salesColProducts, style: head)),
            if (wide) (null, 110, Text(l10n.salesColPayment, style: head)),
            (null, 150, Text(l10n.salesColStatus, style: head)),
            (
              null,
              100,
              Text(l10n.salesColTotal, style: head, textAlign: TextAlign.end),
            ),
            (null, 20, const SizedBox()),
          ], color: BoColors.header);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const Divider(height: 1, color: BoColors.border),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: loading
                        ? const CircularProgressIndicator()
                        : Text(
                            l10n.salesEmpty,
                            key: const Key('sales-empty'),
                            style: const TextStyle(color: BoColors.muted),
                          ),
                  ),
                ),
              for (final s in items)
                InkWell(
                  onTap: () => onTap(s),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: BoColors.divider),
                      ),
                    ),
                    child: row(
                      [
                        (
                          3,
                          null,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.folio,
                                key: Key('sale-${s.id}'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: BoColors.ink,
                                ),
                              ),
                              Text(
                                formatAdminDateTime(s.occurredAt),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: BoColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        (
                          null,
                          120,
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _BranchBadge(
                              name: branchNames[s.branchId] ?? '—',
                              first: s.branchId == firstBranchId,
                            ),
                          ),
                        ),
                        (
                          2,
                          null,
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundColor:
                                    _avatarColors[s.cashierStaffId.hashCode %
                                        _avatarColors.length],
                                child: Text(
                                  _initials(s.cashierName),
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  s.cashierName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (wide)
                          (
                            4,
                            null,
                            Text(
                              [
                                for (final i in s.itemsPreview)
                                  l10n.salesItemPreview(
                                    i.quantity,
                                    i.productName,
                                  ),
                                if (s.lineCount > s.itemsPreview.length)
                                  l10n.salesItemsMore(
                                    s.lineCount - s.itemsPreview.length,
                                  ),
                              ].join(' · '),
                              key: Key('sale-items-${s.id}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: BoColors.body),
                            ),
                          ),
                        if (wide)
                          (
                            null,
                            110,
                            Text(
                              _payLabel(s.paymentMethods, l10n),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: BoColors.body,
                              ),
                            ),
                          ),
                        (
                          null,
                          150,
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _StatusChip(s.status),
                          ),
                        ),
                        (
                          null,
                          100,
                          Text(
                            formatCents(s.totalCents),
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        (
                          null,
                          20,
                          Icon(
                            s.id == selectedId
                                ? Icons.chevron_left
                                : Icons.chevron_right,
                            size: 18,
                            color: BoColors.disabled,
                          ),
                        ),
                      ],
                      color: s.id == selectedId
                          ? const Color(0xFFFDF5F1)
                          : null,
                    ),
                  ),
                ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: footer,
                ),
            ],
          );
        },
      ),
    );
  }
}

extension on _SalesTable {
  /// On a phone: one two-line row per sale, under a line for each day.
  Widget _phone(AppLocalizations l10n) {
    final children = <Widget>[];
    String? day;
    for (final s in items) {
      final at = s.occurredAt.toLocal();
      final d = formatAdminDateTime(at).split(' ').first;
      if (d != day) {
        day = d;
        children.add(
          Container(
            color: BoColors.header,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Text(
              d,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: BoColors.muted,
                letterSpacing: .3,
              ),
            ),
          ),
        );
      }
      children.add(
        AdminListRow(
          key: Key('sale-${s.id}'),
          title: s.folio,
          subtitle: [
            formatAdminTime(at),
            branchNames[s.branchId] ?? '—',
            s.cashierName,
          ].join(' · '),
          trailing: formatCents(s.totalCents),
          trailingBelow: _StatusChip(s.status),
          selected: s.id == selectedId,
          onTap: () => onTap(s),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: loading
                  ? const CircularProgressIndicator()
                  : Text(
                      l10n.salesEmpty,
                      key: const Key('sales-empty'),
                      style: const TextStyle(color: BoColors.muted),
                    ),
            ),
          ),
        ...children,
        if (footer != null)
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: BoColors.divider)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: footer,
          ),
      ],
    );
  }
}

class _BranchBadge extends StatelessWidget {
  const _BranchBadge({required this.name, required this.first});
  final String name;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: first ? const Color(0xFFFBEEE7) : BoColors.neutralBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        name,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: first ? const Color(0xFF9A3D17) : BoColors.neutral,
        ),
      ),
    );
  }
}

/// The ticket of one sale beside the list, with its lines, discounts,
/// taxes, payment and refunds.
class _SalePanel extends ConsumerWidget {
  const _SalePanel({super.key, required this.saleId, required this.onClose});

  final String saleId;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: BoColors.surface,
      elevation: 12,
      shadowColor: const Color(0x33000000),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: BoColors.border)),
        ),
        child: FutureBuilder<Sale>(
          future: ref.read(restClientProvider).sales.getSale(saleId: saleId),
          builder: (context, snap) {
            final close = IconButton(
              key: const Key('sale-detail-close'),
              tooltip: l10n.commonClose,
              icon: const Icon(Icons.close),
              onPressed: onClose,
            );
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    close,
                    AdminErrorBanner(
                      message: commonAdminError(l10n, snap.error!),
                    ),
                  ],
                ),
              );
            }
            if (!snap.hasData) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(padding: const EdgeInsets.all(12), child: close),
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              );
            }
            return _SaleDetail(sale: snap.data!, close: close);
          },
        ),
      ),
    );
  }
}

class _SaleDetail extends ConsumerWidget {
  const _SaleDetail({required this.sale, required this.close});

  final Sale sale;
  final Widget close;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final devices = ref.watch(salesDevicesProvider).value ?? const <Device>[];
    final staff = ref.watch(staffAdminProvider).value ?? const <Staff>[];
    final branchName = {for (final b in branches) b.id: b.name};
    final deviceName = {for (final d in devices) d.id: d.name};
    final staffName = {for (final s in staff) s.id: s.displayName};

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(
        top: AppDimensions.paddingMedium,
        bottom: AppDimensions.paddingSmall / 2,
      ),
      child: Text(text, style: theme.textTheme.titleMedium),
    );
    Widget none() => Text(l10n.salesNone);
    Widget amountRow(String label, int cents, {Key? key, bool bold = false}) {
      final style = bold ? const TextStyle(fontWeight: FontWeight.bold) : null;
      return Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(formatCents(cents), key: key, style: style),
        ],
      );
    }

    return Column(
      key: Key('sale-detail-${sale.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.salesDetailTitle(sale.folio),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: BoColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.salesDetailWhen(
                        formatAdminDateTime(sale.occurredAt),
                        branchName[sale.branchId] ?? '—',
                        deviceName[sale.deviceId] ?? '—',
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: BoColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              close,
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.salesDetailCashier(sale.cashierName),
                  style: const TextStyle(color: BoColors.body),
                ),
              ),
              _StatusChip(sale.status),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                heading(l10n.salesDetailLines),
                for (final line in sale.lines)
                  Padding(
                    key: Key('sale-line-${line.lineNo}'),
                    padding: const EdgeInsets.only(
                      bottom: AppDimensions.paddingSmall / 2,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.salesLineName(
                                  line.productName,
                                  line.variantName,
                                ),
                              ),
                              Text(
                                l10n.salesLineQty(
                                  line.quantity,
                                  formatCents(line.unitPriceCents),
                                ),
                                style: theme.textTheme.bodySmall,
                              ),
                              if (line.lineDiscountCents +
                                      line.orderDiscountCents >
                                  0)
                                Text(
                                  l10n.salesLineDiscount(
                                    formatCents(
                                      line.lineDiscountCents +
                                          line.orderDiscountCents,
                                    ),
                                  ),
                                  style: theme.textTheme.bodySmall,
                                ),
                              if (line.refundedQuantity > 0)
                                Text(
                                  l10n.salesLineRefunded(line.refundedQuantity),
                                  style: theme.textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                        Text(formatCents(line.netCents)),
                      ],
                    ),
                  ),
                const Divider(),
                amountRow(l10n.salesGross, sale.grossCents),
                amountRow(l10n.salesDiscountTotal, -sale.discountCents),
                amountRow(
                  l10n.salesTotal,
                  sale.totalCents,
                  key: const Key('sale-detail-total'),
                  bold: true,
                ),
                if (sale.refundedCents > 0)
                  amountRow(l10n.salesRefundedTotal, -sale.refundedCents),
                // Empty sections are left out, as on a printed ticket.
                if (sale.discounts.isNotEmpty)
                  heading(l10n.salesDetailDiscounts),
                for (final d in sale.discounts)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.salesDiscountRow(
                          d.lineNo == null
                              ? l10n.salesDiscountOrder
                              : l10n.salesDiscountLine(d.lineNo!),
                          d.kind == DiscountKind.percent
                              ? formatPercentBp(d.value)
                              : formatCents(d.value),
                          formatCents(d.cents),
                          d.note?.isNotEmpty == true
                              ? d.note!
                              : _discountReasonLabel(d.reason, l10n),
                        ),
                      ),
                      if (d.approverStaffId != null)
                        Text(
                          l10n.salesDiscountApproved(
                            staffName[d.approverStaffId] ?? '—',
                          ),
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                heading(l10n.salesDetailTaxes),
                if (sale.taxes.isEmpty) none(),
                for (final t in sale.taxes)
                  Text(
                    l10n.receiptTaxLine(
                      t.kind.json ?? '—',
                      formatPercentBp(t.rateBp),
                      formatCents(t.baseCents),
                      formatCents(t.taxCents),
                    ),
                  ),
                heading(l10n.salesDetailPayment),
                for (final p in sale.payments)
                  Text(
                    p.method == PaymentMethod.prepaid
                        ? l10n.salesPaymentPrepaid(formatCents(p.amountCents))
                        : l10n.salesPaymentCash(
                            formatCents(p.amountCents),
                            formatCents(p.tenderedCents),
                            formatCents(p.changeCents),
                          ),
                  ),
                if (sale.voidedLines.isNotEmpty)
                  heading(l10n.salesDetailVoided),
                for (final v in sale.voidedLines)
                  Text(
                    l10n.salesVoidedRow(
                      v.quantity,
                      formatCents(v.unitPriceCents),
                      formatAdminTime(v.voidedAt),
                      staffName[v.staffId] ?? '—',
                    ),
                  ),
                if (sale.refunds.isNotEmpty) heading(l10n.salesDetailRefunds),
                for (final r in sale.refunds)
                  Padding(
                    key: Key('sale-refund-${r.id}'),
                    padding: const EdgeInsets.only(
                      bottom: AppDimensions.paddingSmall / 2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.salesRefundRow(
                            r.kind == RefundKind.valueVoid
                                ? l10n.salesRefundKindVoid
                                : l10n.salesRefundKindRefund,
                            formatAdminDateTime(r.occurredAt),
                            formatCents(r.totalCents),
                            r.note?.isNotEmpty == true
                                ? r.note!
                                : _refundReasonLabel(r.reason, l10n),
                          ),
                        ),
                        for (final l in r.lines)
                          Text(
                            l10n.salesRefundLineRow(
                              l.lineNo,
                              l.quantity,
                              formatCents(l.amountCents),
                            ),
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: BoColors.border),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                key: const Key('sale-copy-folio'),
                icon: const Icon(Icons.copy, size: 16),
                label: Text(l10n.salesCopyFolio),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: sale.folio));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.salesFolioCopied)),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
              Text(
                l10n.salesTillActionsHint,
                style: const TextStyle(fontSize: 12, color: BoColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
