import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/generated/models/cash_count_row.dart';
import 'package:bakery_pos/core/api/generated/models/shift_detail.dart';
import 'package:bakery_pos/core/api/generated/models/shift_review.dart';
import 'package:bakery_pos/core/api/generated/models/shift_review_reason.dart';
import 'package:bakery_pos/core/api/generated/models/shift_status.dart';
import 'package:bakery_pos/core/api/generated/models/shift_summary.dart';
import 'package:bakery_pos/core/api/generated/models/v1_shifts_shift_id_notes_request_body.dart';
import 'package:bakery_pos/core/api/generated/models/z_report.dart' as api;
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/backoffice/common/date_range_popover.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/features/cash/domain/no_pin_item.dart';
import 'package:bakery_pos/features/cash/domain/z_report.dart';
import 'package:bakery_pos/features/cash/presentation/no_pin_review.dart';
import 'package:bakery_pos/features/shifts_admin/data/no_pin_api.dart';
import 'package:bakery_pos/features/printing/domain/z_document.dart';
import 'package:bakery_pos/features/printing/presentation/document_view.dart';
import 'package:bakery_pos/features/sale/domain/sale_totals.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

ZReport _domainZ(api.ZReport z) => ZReport(
  saleCount: z.saleCount,
  grossCents: z.grossCents,
  discountCents: z.discountCents,
  netCents: z.netCents,
  taxes: [
    for (final t in z.taxes)
      TaxByRate(t.kind.json ?? t.kind.name, t.rateBp)
        ..baseCents = t.baseCents
        ..taxCents = t.taxCents,
  ],
  refundCount: z.refundCount,
  refundCents: z.refundCents,
  voidCount: z.voidCount,
  voidCents: z.voidCents,
  prepaidCollectedCents: z.prepaidCollectedCents,
  cashInCents: z.cashInCents,
  cashOutCents: z.cashOutCents,
  movements: [
    for (final m in z.movements)
      ZMovement(
        kind: m.kind.json ?? m.kind.name,
        reason: m.reason.json ?? m.reason.name,
        amountCents: m.amountCents,
      ),
  ],
);

/// The money with a sign: −$20.00, +$10.00, $0.00.
String _signed(int cents) => cents > 0
    ? '+${formatCents(cents)}'
    : cents < 0
    ? '−${formatCents(-cents)}'
    : formatCents(0);

String _duration(AppLocalizations l10n, DateTime from, DateTime to) {
  final d = to.difference(from);
  final minutes = d.inMinutes < 0 ? 0 : d.inMinutes;
  return l10n.tuDuration('${minutes ~/ 60}', '${minutes % 60}');
}

String _day(DateTime value) {
  final t = value.toLocal();
  return '${t.day.toString().padLeft(2, '0')}/${t.month.toString().padLeft(2, '0')}';
}

/// What a shift is, at a glance.
enum _State { open, closed, review, reviewed }

_State _stateOf(ShiftStatus status, bool needsReview, DateTime? reviewedAt) =>
    status == ShiftStatus.open
    ? _State.open
    : needsReview
    ? _State.review
    : reviewedAt != null
    ? _State.reviewed
    : _State.closed;

Widget _stateChip(AppLocalizations l10n, ShiftSummary s, {Key? key}) =>
    _chipFor(l10n, s.status, s.needsReview, s.reviewedAt, key: key);

Widget _chipFor(
  AppLocalizations l10n,
  ShiftStatus status,
  bool needsReview,
  DateTime? reviewedAt, {
  Key? key,
}) {
  final (label, tone) = switch (_stateOf(status, needsReview, reviewedAt)) {
    _State.open => (l10n.tuStatusOpen, BoTone.info),
    _State.closed => (l10n.tuStatusClosed, BoTone.success),
    _State.review => (l10n.tuStatusReview, BoTone.danger),
    _State.reviewed => (l10n.tuStatusReviewed, BoTone.warning),
  };
  return AdminStatusChip(key: key, label: label, tone: tone);
}

Color _diffColor(ShiftSummary s) {
  final v = s.varianceCents ?? 0;
  if (v == 0) return BoColors.ink;
  if (s.needsReview) return BoColors.danger;
  return v < 0 ? BoColors.warning : BoColors.success;
}

String _reasonLabel(AppLocalizations l10n, ShiftReviewReason? r) => switch (r) {
  ShiftReviewReason.countError => l10n.tuReasonCountError,
  ShiftReviewReason.wrongChange => l10n.tuReasonWrongChange,
  ShiftReviewReason.unrecordedWithdrawal => l10n.tuReasonWithdrawal,
  _ => l10n.tuReasonOther,
};

enum _Period { today, yesterday, week, month, custom }

enum _Filter { all, open, review }

/// Back office Turnos (M4, redesigned in M24 from the approved mockups): the
/// shifts of a period with what is open now, the full corte of each one, and
/// the review of cash differences. The owner sees every branch; a manager
/// only their own, enforced by the server.
class ShiftsAdminScreen extends ConsumerStatefulWidget {
  const ShiftsAdminScreen({super.key, this.today});

  /// For tests: the day the quick periods count from.
  final DateTime? today;

  @override
  ConsumerState<ShiftsAdminScreen> createState() => _ShiftsAdminScreenState();
}

class _ShiftsAdminScreenState extends ConsumerState<ShiftsAdminScreen>
    with SingleTickerProviderStateMixin {
  static const _pageSize = 200;

  late final TabController _tabs = TabController(length: 3, vsync: this);
  String? _branchId;
  _Period _period = _Period.week;
  DateTimeRange? _custom;
  _Filter _filter = _Filter.all;
  String _search = '';

  final List<ShiftSummary> _items = [];
  final Map<String, int> _expectedNow = {};
  String? _nextCursor;
  bool _loading = true;
  String? _error;
  String? _selectedId;

  /// A response for an older filter is dropped, not mixed in.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    // The Movimientos sin PIN chip follows the tab.
    _tabs.addListener(() {
      if (mounted && !_tabs.indexIsChanging) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(reset: true));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  DateTimeRange get _range {
    final now = (widget.today ?? DateTime.now()).toLocal();
    final today = DateTime(now.year, now.month, now.day);
    return switch (_period) {
      _Period.today => DateTimeRange(start: today, end: today),
      _Period.yesterday => DateTimeRange(
        start: today.subtract(const Duration(days: 1)),
        end: today.subtract(const Duration(days: 1)),
      ),
      _Period.week => DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      ),
      _Period.month => DateTimeRange(
        start: DateTime(today.year, today.month),
        end: today,
      ),
      _Period.custom => _custom ?? DateTimeRange(start: today, end: today),
    };
  }

  Future<void> _load({required bool reset}) async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final range = _range;
      final page = await ref
          .read(restClientProvider)
          .shifts
          .listShifts(
            limit: _pageSize,
            branchId: _branchId,
            from: range.start.toUtc(),
            to: range.end.add(const Duration(days: 1)).toUtc(),
            cursor: reset ? null : _nextCursor,
          );
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) {
          _items.clear();
          _expectedNow.clear();
        }
        _items.addAll(page.items);
        _nextCursor = page.nextCursor;
        if (_selectedId != null && !_items.any((s) => s.id == _selectedId)) {
          _selectedId = null;
        }
      });
      // What should be in each open drawer now.
      for (final s in page.items.where((s) => s.status == ShiftStatus.open)) {
        final d = await ref
            .read(restClientProvider)
            .shifts
            .getShift(shiftId: s.id);
        if (!mounted || generation != _generation) return;
        setState(() => _expectedNow[s.id] = d.cash.expectedCents);
      }
    } catch (e) {
      if (mounted && generation == _generation) {
        final l10n = AppLocalizations.of(context)!;
        setState(() {
          if (reset) _items.clear();
          _nextCursor = null;
          _error = apiErrorCode(e) == 'PERMISSION_DENIED'
              ? l10n.shiftsForbidden
              : commonAdminError(l10n, e);
        });
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _reload(VoidCallback change) {
    setState(change);
    _load(reset: true);
  }

  List<ShiftSummary> get _visible {
    final q = _search.trim().toLowerCase();
    return [
      for (final s in _items)
        if ((_filter == _Filter.all ||
                (_filter == _Filter.open && s.status == ShiftStatus.open) ||
                (_filter == _Filter.review && s.needsReview)) &&
            (q.isEmpty ||
                s.openedByName.toLowerCase().contains(q) ||
                (s.closedByName ?? '').toLowerCase().contains(q) ||
                (s.zLabel ?? '').toLowerCase().contains(q)))
          s,
    ];
  }

  Future<void> _openCorte(ShiftSummary s) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => ShiftDetailDialog(shiftId: s.id, branch: s.branchName),
    );
    if (changed == true) _load(reset: true);
  }

  Future<void> _openReview(ShiftSummary s) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => ShiftReviewDialog(shift: s),
    );
    if (done == true) _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final pending = _items.where((s) => s.needsReview).length;
    final open = _items.where((s) => s.status == ShiftStatus.open).length;
    // Caja sin PIN (30 Dec 2026): what cashiers did without a PIN.
    final noPin = ref.watch(noPinPendingCountProvider).value ?? 0;

    Widget pill(String label, bool on, VoidCallback tap, {Key? key}) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        key: key,
        label: Text(label),
        selected: on,
        showCheckmark: false,
        onSelected: (_) => tap(),
      ),
    );

    if (isAdminPhone(context)) {
      return _phone(l10n, branches, pill, open: open, pending: pending);
    }

    return Scaffold(
      backgroundColor: BoColors.page,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tuTitle,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: BoColors.ink,
                        ),
                      ),
                      Text(
                        l10n.tuSubtitle,
                        style: const TextStyle(color: BoColors.muted),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<String?>(
                    key: const Key('shifts-branch-filter'),
                    isExpanded: true,
                    initialValue: _branchId,
                    decoration: InputDecoration(
                      labelText: l10n.staffBranch,
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l10n.allBranches),
                      ),
                      for (final b in branches)
                        DropdownMenuItem(value: b.id, child: Text(b.name)),
                    ],
                    onChanged: (v) => _reload(() => _branchId = v),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  key: const Key('refresh-shifts-button'),
                  icon: const Icon(Icons.refresh),
                  tooltip: l10n.commonRefresh,
                  onPressed: _loading ? null : () => _load(reset: true),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 6,
              children: [
                pill(
                  l10n.tuToday,
                  _period == _Period.today,
                  () => _reload(() => _period = _Period.today),
                  key: const Key('tu-period-today'),
                ),
                pill(
                  l10n.tuYesterday,
                  _period == _Period.yesterday,
                  () => _reload(() => _period = _Period.yesterday),
                  key: const Key('tu-period-yesterday'),
                ),
                pill(
                  l10n.tuWeek,
                  _period == _Period.week,
                  () => _reload(() => _period = _Period.week),
                  key: const Key('tu-period-week'),
                ),
                pill(
                  l10n.tuMonth,
                  _period == _Period.month,
                  () => _reload(() => _period = _Period.month),
                  key: const Key('tu-period-month'),
                ),
                BoDateRangeButton(
                  key: const Key('shifts-date-filter'),
                  label: _period == _Period.custom && _custom != null
                      ? '${_day(_custom!.start)} – ${_day(_custom!.end)}'
                      : l10n.tuRange,
                  range: _period == _Period.custom ? _custom : null,
                  firstDate: DateTime(DateTime.now().year - 2),
                  lastDate: DateTime.now(),
                  onPicked: (r) => _reload(() {
                    _custom = r;
                    _period = _Period.custom;
                  }),
                ),
                const SizedBox(width: 16),
                pill(
                  l10n.tuAll,
                  _filter == _Filter.all,
                  () => setState(() => _filter = _Filter.all),
                  key: const Key('tu-filter-all'),
                ),
                pill(
                  '${l10n.tuOpen} · $open',
                  _filter == _Filter.open,
                  () => setState(() => _filter = _Filter.open),
                  key: const Key('tu-filter-open'),
                ),
                pill(
                  '${l10n.tuToReview} · $pending',
                  _filter == _Filter.review,
                  () => setState(() => _filter = _Filter.review),
                  key: const Key('shifts-flagged-filter'),
                ),
                pill(
                  '${l10n.npTabTitle} · $noPin',
                  _tabs.index == 2,
                  () => setState(() => _tabs.animateTo(2)),
                  key: const Key('tu-filter-no-pin'),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 220,
                  child: TextField(
                    key: const Key('tu-search'),
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      hintText: l10n.tuSearch,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: _Kpis(items: _items, expectedNow: _expectedNow),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: AdminErrorBanner(message: _error!),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 24, 0),
            child: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(key: const Key('tu-tab-shifts'), text: l10n.tuTabShifts),
                Tab(
                  key: const Key('tu-tab-differences'),
                  text: '${l10n.tuTabDifferences} · $pending',
                ),
                Tab(
                  key: const Key('tu-tab-no-pin'),
                  text: '${l10n.npTabTitle} · $noPin',
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _shiftsTab(l10n),
                _differencesTab(l10n),
                _NoPinTab(
                  key: ValueKey('no-pin-${_branchId ?? 'all'}'),
                  branchId: _branchId,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The phone page: one scrolling page with the filters in a sheet, the
  /// figures two by two, and each shift as a two-line row that opens its
  /// summary on the whole screen.
  Widget _phone(
    AppLocalizations l10n,
    List<dynamic> branches,
    Widget Function(String, bool, VoidCallback, {Key? key}) pill, {
    required int open,
    required int pending,
  }) {
    final visible = _visible;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: BoColors.body,
        ),
      ),
    );
    final filters = AdminFilterBar(
      key: const Key('shifts-filter-bar'),
      activeCount:
          (_branchId == null ? 0 : 1) +
          (_period == _Period.week ? 0 : 1) +
          (_filter == _Filter.all ? 0 : 1),
      leading: SizedBox(
        height: 44,
        child: TextField(
          key: const Key('tu-search'),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: BoColors.surface,
            prefixIcon: const Icon(Icons.search, size: 20),
            hintText: l10n.tuSearch,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(22),
              borderSide: const BorderSide(color: BoColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(22),
              borderSide: const BorderSide(color: BoColors.border),
            ),
          ),
          onChanged: (v) => setState(() => _search = v),
        ),
      ),
      onClear: () => _reload(() {
        _branchId = null;
        _period = _Period.week;
        _filter = _Filter.all;
      }),
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String?>(
            key: const Key('shifts-branch-filter'),
            isExpanded: true,
            initialValue: _branchId,
            decoration: InputDecoration(labelText: l10n.staffBranch),
            items: [
              DropdownMenuItem(value: null, child: Text(l10n.allBranches)),
              for (final b in branches)
                DropdownMenuItem(value: b.id, child: Text(b.name)),
            ],
            onChanged: (v) => _reload(() => _branchId = v),
          ),
          const SizedBox(height: 18),
          label(l10n.salesFilterPeriod),
          Wrap(
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              pill(
                l10n.tuToday,
                _period == _Period.today,
                () => _reload(() => _period = _Period.today),
                key: const Key('tu-period-today'),
              ),
              pill(
                l10n.tuYesterday,
                _period == _Period.yesterday,
                () => _reload(() => _period = _Period.yesterday),
                key: const Key('tu-period-yesterday'),
              ),
              pill(
                l10n.tuWeek,
                _period == _Period.week,
                () => _reload(() => _period = _Period.week),
                key: const Key('tu-period-week'),
              ),
              pill(
                l10n.tuMonth,
                _period == _Period.month,
                () => _reload(() => _period = _Period.month),
                key: const Key('tu-period-month'),
              ),
              BoDateRangeButton(
                key: const Key('shifts-date-filter'),
                label: _period == _Period.custom && _custom != null
                    ? '${_day(_custom!.start)} – ${_day(_custom!.end)}'
                    : l10n.tuRange,
                range: _period == _Period.custom ? _custom : null,
                firstDate: DateTime(DateTime.now().year - 2),
                lastDate: DateTime.now(),
                onPicked: (r) => _reload(() {
                  _custom = r;
                  _period = _Period.custom;
                }),
              ),
            ],
          ),
          const SizedBox(height: 18),
          label(l10n.salesFilterStatus),
          Wrap(
            runSpacing: 6,
            children: [
              pill(
                l10n.tuAll,
                _filter == _Filter.all,
                () => setState(() => _filter = _Filter.all),
                key: const Key('tu-filter-all'),
              ),
              pill(
                '${l10n.tuOpen} · $open',
                _filter == _Filter.open,
                () => setState(() => _filter = _Filter.open),
                key: const Key('tu-filter-open'),
              ),
              pill(
                '${l10n.tuToReview} · $pending',
                _filter == _Filter.review,
                () => setState(() => _filter = _Filter.review),
                key: const Key('shifts-flagged-filter'),
              ),
            ],
          ),
        ],
      ),
    );

    Widget shiftRow(ShiftSummary s) => AdminListRow(
      key: ValueKey('shift-${s.id}'),
      title: [
        s.closedByName ?? s.openedByName,
        s.zLabel ??
            l10n.tuTill(
              '${s.tillNumber ?? ''}'.isEmpty
                  ? s.deviceName
                  : '${s.tillNumber}',
            ),
      ].join(' · '),
      subtitle: [
        s.branchName,
        s.closedAt == null
            ? '${formatAdminDateTime(s.openedAt)} · '
                  '${l10n.tuInProgress(_duration(l10n, s.openedAt, DateTime.now()))}'
            : '${_day(s.openedAt)} ${formatAdminTime(s.openedAt)}'
                  '–${formatAdminTime(s.closedAt!)}',
      ].join(' · '),
      trailing: formatCents(s.salesCents),
      trailingBelow: s.varianceCents == null || s.varianceCents == 0
          ? _stateChip(l10n, s, key: Key('shift-state-${s.id}'))
          : Text(
              _signed(s.varianceCents!),
              key: Key('shift-state-${s.id}'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _diffColor(s),
              ),
            ),
      onTap: () => _openPanel(s),
    );

    return Scaffold(
      backgroundColor: BoColors.page,
      body: RefreshIndicator(
        onRefresh: () async => _load(reset: true),
        child: ListView(
          key: const Key('shifts-list'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            filters,
            const SizedBox(height: 12),
            _Kpis(items: _items, expectedNow: _expectedNow),
            if (_error != null) ...[
              const SizedBox(height: 12),
              AdminErrorBanner(message: _error!),
            ],
            const SizedBox(height: 8),
            TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(key: const Key('tu-tab-shifts'), text: l10n.tuTabShifts),
                Tab(
                  key: const Key('tu-tab-differences'),
                  text: '${l10n.tuTabDifferences} · $pending',
                ),
              ],
            ),
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: _tabs,
              builder: (context, _) {
                if (_tabs.index == 1) return _differencesTab(l10n, phone: true);
                if (visible.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: _loading
                          ? const CircularProgressIndicator()
                          : Text(
                              l10n.shiftsEmpty,
                              key: const Key('shifts-empty'),
                            ),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Box(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (i, s) in visible.indexed)
                            _divided(i, shiftRow(s)),
                        ],
                      ),
                    ),
                    if (_nextCursor != null)
                      Center(
                        child: TextButton(
                          key: const Key('shifts-load-more'),
                          onPressed: _loading
                              ? null
                              : () => _load(reset: false),
                          child: Text(l10n.shiftsLoadMore),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// The first row of a box has no line above it.
  Widget _divided(int i, Widget row) => i == 0 && row is AdminListRow
      ? AdminListRow(
          key: row.key,
          title: row.title,
          subtitle: row.subtitle,
          trailing: row.trailing,
          trailingBelow: row.trailingBelow,
          leading: row.leading,
          onTap: row.onTap,
          selected: row.selected,
          showDivider: false,
        )
      : row;

  /// A shift's summary on the whole phone screen, with the same buttons as
  /// the side panel on a computer.
  Future<void> _openPanel(ShiftSummary s) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (dialog) => AdminDialog(
        child: Scaffold(
          backgroundColor: BoColors.surface,
          appBar: AppBar(
            backgroundColor: BoColors.surface,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              key: const Key('tu-panel-close'),
              icon: const Icon(Icons.close),
              tooltip: l10n.commonClose,
              onPressed: () => Navigator.of(dialog).pop(),
            ),
            title: Text(
              s.zLabel ?? l10n.tuStatusOpen,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          body: _SidePanel(
            key: ValueKey('panel-${s.id}'),
            shift: s,
            onOpenCorte: () {
              Navigator.of(dialog).pop();
              _openCorte(s);
            },
            onReview: () {
              Navigator.of(dialog).pop();
              _openReview(s);
            },
          ),
        ),
      ),
    );
  }

  Widget _shiftsTab(AppLocalizations l10n) {
    final visible = _visible;
    final selected = _items.where((s) => s.id == _selectedId).firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Box(
              child: visible.isEmpty
                  ? Center(
                      child: _loading
                          ? const CircularProgressIndicator()
                          : Text(
                              l10n.shiftsEmpty,
                              key: const Key('shifts-empty'),
                            ),
                    )
                  : ListView(
                      key: const Key('shifts-list'),
                      children: [
                        _ShiftTable(
                          items: visible,
                          expectedNow: _expectedNow,
                          selectedId: _selectedId,
                          onTap: (s) => setState(() => _selectedId = s.id),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            l10n.tuHint,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: BoColors.muted,
                            ),
                          ),
                        ),
                        if (_nextCursor != null)
                          Center(
                            child: TextButton(
                              key: const Key('shifts-load-more'),
                              onPressed: _loading
                                  ? null
                                  : () => _load(reset: false),
                              child: Text(l10n.shiftsLoadMore),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 320,
            child: _Box(
              child: selected == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          l10n.tuPanelEmpty,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: BoColors.muted),
                        ),
                      ),
                    )
                  : _SidePanel(
                      key: ValueKey('panel-${selected.id}'),
                      shift: selected,
                      onOpenCorte: () => _openCorte(selected),
                      onReview: () => _openReview(selected),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _differencesTab(AppLocalizations l10n, {bool phone = false}) {
    final closed = _items.where((s) => s.status == ShiftStatus.closed).toList();
    final pending = closed.where((s) => s.needsReview).toList();
    final reviewed = closed.where((s) => s.reviewedAt != null).toList();
    // Net difference per local day, oldest first.
    final byDay = <DateTime, int>{};
    for (final s in closed) {
      final t = s.openedAt.toLocal();
      final day = DateTime(t.year, t.month, t.day);
      byDay[day] = (byDay[day] ?? 0) + (s.varianceCents ?? 0);
    }
    final days = byDay.keys.toList()..sort();
    // Per cashier: shifts, exact share, net.
    final cashiers = <String, (int, int, int)>{};
    for (final s in closed) {
      final name = s.closedByName ?? s.openedByName;
      final (n, exact, net) = cashiers[name] ?? (0, 0, 0);
      final v = s.varianceCents ?? 0;
      cashiers[name] = (n + 1, exact + (v == 0 ? 1 : 0), net + v);
    }
    final peak = byDay.values.fold<int>(1, (a, v) => v.abs() > a ? v.abs() : a);

    Widget row(ShiftSummary s) => phone
        ? AdminListRow(
            key: Key('diff-${s.id}'),
            title: [
              s.zLabel ?? l10n.tuStatusOpen,
              s.closedByName ?? s.openedByName,
            ].join(' · '),
            subtitle: s.needsReview
                ? '${_day(s.openedAt)} · ${s.branchName}'
                : l10n.tuReviewedBy(
                    s.reviewedByName ?? '',
                    _reasonLabel(l10n, s.reviewReason),
                  ),
            trailing: _signed(s.varianceCents ?? 0),
            trailingBelow: s.needsReview ? _stateChip(l10n, s) : null,
            onTap: () => s.needsReview ? _openReview(s) : _openCorte(s),
          )
        : InkWell(
            key: Key('diff-${s.id}'),
            onTap: () => s.needsReview ? _openReview(s) : _openCorte(s),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      s.zLabel ?? l10n.tuStatusOpen,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(flex: 2, child: Text(_day(s.openedAt))),
                  Expanded(
                    flex: 3,
                    child: Text(s.closedByName ?? s.openedByName),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      formatCents(s.expectedCents ?? 0),
                      textAlign: TextAlign.end,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      formatCents(s.countedCents ?? 0),
                      textAlign: TextAlign.end,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _signed(s.varianceCents ?? 0),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _diffColor(s),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 240,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: s.needsReview
                          ? _stateChip(l10n, s)
                          : Text(
                              l10n.tuReviewedBy(
                                s.reviewedByName ?? '',
                                _reasonLabel(l10n, s.reviewReason),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: BoColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );

    final chart = _Box(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _Section(l10n.tuDiffByDay)),
              const Icon(Icons.square, size: 12, color: BoColors.dangerDot),
              const SizedBox(width: 4),
              Text(l10n.tuShortLegend, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 10),
              const Icon(Icons.square, size: 12, color: BoColors.successDot),
              const SizedBox(width: 4),
              Text(l10n.tuOverLegend, style: const TextStyle(fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            key: const Key('tu-chart'),
            height: 160,
            child: days.isEmpty
                ? Center(child: Text(l10n.tuNoDifferences))
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final d in days)
                        Expanded(
                          child: Tooltip(
                            message: l10n.tuDayDiff(
                              _day(d),
                              _signed(byDay[d]!),
                            ),
                            child: _Bar(
                              value: byDay[d]! / peak,
                              label: _day(d),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
    final byCashier = _Box(
      padding: const EdgeInsets.all(14),
      child: Column(
        key: const Key('tu-by-cashier'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Section(l10n.tuByCashier),
          const SizedBox(height: 6),
          _kv(l10n.tuColCashier, [
            l10n.tuShifts,
            l10n.tuExactPct,
            l10n.tuNet,
          ], header: true),
          for (final e in cashiers.entries)
            _kv(e.key, [
              '${e.value.$1}',
              '${(e.value.$2 * 100 / e.value.$1).round()}%',
              _signed(e.value.$3),
            ]),
        ],
      ),
    );
    final children = <Widget>[
      if (phone) ...[
        chart,
        const SizedBox(height: 14),
        byCashier,
      ] else
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: chart),
            const SizedBox(width: 14),
            SizedBox(width: 360, child: byCashier),
          ],
        ),
      const SizedBox(height: 14),
      _Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                l10n.tuQueue('${pending.length}'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            if (pending.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Text(
                  l10n.tuNoPending,
                  key: const Key('tu-no-pending'),
                  style: const TextStyle(color: BoColors.muted),
                ),
              ),
            for (final s in pending) row(s),
            if (reviewed.isNotEmpty) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  l10n.tuReviewedList,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              for (final s in reviewed) row(s),
            ],
          ],
        ),
      ),
    ];
    if (phone) {
      return Column(
        key: const Key('tu-differences'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return ListView(
      key: const Key('tu-differences'),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      children: children,
    );
  }

  Widget _kv(String first, List<String> rest, {bool header = false}) {
    final style = TextStyle(
      fontSize: header ? 12 : 14,
      color: header ? BoColors.muted : BoColors.ink,
      fontWeight: header ? FontWeight.w600 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(first, style: style)),
          for (final r in rest)
            Expanded(
              flex: 2,
              child: Text(r, textAlign: TextAlign.end, style: style),
            ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child, this.padding = EdgeInsets.zero});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: BoColors.surface,
      border: Border.all(color: BoColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class _Section extends StatelessWidget {
  const _Section(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: .5,
      color: BoColors.muted,
    ),
  );
}

/// One day's difference: up for over, down for short.
class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.label});

  final double value;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: Column(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: value > 0 ? value : 0,
              child: Container(
                width: 40,
                decoration: const BoxDecoration(
                  color: BoColors.successDot,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
                ),
              ),
            ),
          ),
        ),
        Container(height: 1, color: BoColors.border),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              heightFactor: value < 0 ? -value : 0,
              child: Container(
                width: 40,
                decoration: const BoxDecoration(
                  color: BoColors.dangerDot,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            label,
            maxLines: 1,
            style: const TextStyle(fontSize: 11, color: BoColors.muted),
          ),
        ),
      ],
    ),
  );
}

class _Kpis extends StatelessWidget {
  const _Kpis({required this.items, required this.expectedNow});

  final List<ShiftSummary> items;
  final Map<String, int> expectedNow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final open = items.where((s) => s.status == ShiftStatus.open).toList();
    final closed = items.where((s) => s.status == ShiftStatus.closed).toList();
    final sold = items.fold<int>(0, (a, s) => a + s.salesCents);
    final sales = items.fold<int>(0, (a, s) => a + s.saleCount);
    final net = closed.fold<int>(0, (a, s) => a + (s.varianceCents ?? 0));
    final short = closed.fold<int>(
      0,
      (a, s) => a + ((s.varianceCents ?? 0) < 0 ? -(s.varianceCents!) : 0),
    );
    final over = closed.fold<int>(
      0,
      (a, s) => a + ((s.varianceCents ?? 0) > 0 ? s.varianceCents! : 0),
    );
    final exact = closed.where((s) => (s.varianceCents ?? 0) == 0).length;
    final pending = closed.where((s) => s.needsReview).length;
    final first = open.isEmpty ? null : open.last;
    final phone = isAdminPhone(context);

    Widget card(
      Key key,
      String title,
      String value,
      String sub, {
      Color color = BoColors.ink,
    }) => _Fill(
      fill: !phone,
      child: Container(
        key: key,
        margin: EdgeInsets.only(right: phone ? 0 : 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: BoColors.surface,
          border: Border.all(color: BoColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: BoColors.body,
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: phone ? 20 : 24,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: BoColors.muted),
            ),
          ],
        ),
      ),
    );

    final cards = [
      card(
        const Key('tu-kpi-open'),
        l10n.tuKpiOpen,
        '${open.length}',
        first == null
            ? l10n.tuKpiOpenNone
            : l10n.tuKpiOpenSub(
                first.branchName,
                formatAdminTime(first.openedAt),
              ),
        color: open.isEmpty ? BoColors.ink : BoColors.accent,
      ),
      card(
        const Key('tu-kpi-sold'),
        l10n.tuKpiSold,
        formatCents(sold),
        l10n.tuKpiSoldSub('${items.length}', '$sales'),
      ),
      card(
        const Key('tu-kpi-net'),
        l10n.tuKpiNet,
        _signed(net),
        l10n.tuKpiNetSub(formatCents(short), formatCents(over)),
        color: net < 0
            ? BoColors.danger
            : net > 0
            ? BoColors.success
            : BoColors.ink,
      ),
      card(
        const Key('tu-kpi-exact'),
        l10n.tuKpiExact,
        l10n.tuKpiExactValue('$exact', '${closed.length}'),
        l10n.tuKpiExactSub('$pending'),
        color: BoColors.success,
      ),
    ];
    if (phone) return AdminTileGrid(spacing: 8, children: cards);
    return Row(children: cards);
  }
}

class _Fill extends StatelessWidget {
  const _Fill({required this.fill, required this.child});

  final bool fill;
  final Widget child;

  @override
  Widget build(BuildContext context) => fill ? Expanded(child: child) : child;
}

class _ShiftTable extends StatelessWidget {
  const _ShiftTable({
    required this.items,
    required this.expectedNow,
    required this.selectedId,
    required this.onTap,
  });

  final List<ShiftSummary> items;
  final Map<String, int> expectedNow;
  final String? selectedId;
  final ValueChanged<ShiftSummary> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const small = TextStyle(fontSize: 12, color: BoColors.muted);
    Widget two(String a, String b, {bool end = false, TextStyle? style}) =>
        Column(
          crossAxisAlignment: end
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(a, style: style),
            Text(b, style: small),
          ],
        );
    final now = DateTime.now();
    return AdminTableScroll(
      child: DataTable(
        showCheckboxColumn: false,
        columnSpacing: 22,
        horizontalMargin: 16,
        headingRowColor: const WidgetStatePropertyAll(BoColors.header),
        dataRowMinHeight: 52,
        dataRowMaxHeight: 60,
        columns: [
          DataColumn(label: Text(l10n.tuColStatus)),
          DataColumn(label: Text(l10n.tuColCorte)),
          DataColumn(label: Text(l10n.tuColOpened)),
          DataColumn(label: Text(l10n.tuColCashier)),
          DataColumn(label: Text(l10n.tuColSold), numeric: true),
          DataColumn(label: Text(l10n.tuColExpected), numeric: true),
          DataColumn(label: Text(l10n.tuColCounted), numeric: true),
          DataColumn(label: Text(l10n.tuColDiff), numeric: true),
        ],
        rows: [
          for (final s in items)
            DataRow(
              key: ValueKey('shift-${s.id}'),
              selected: s.id == selectedId,
              color: s.id == selectedId
                  ? const WidgetStatePropertyAll(BoColors.accentSoft)
                  : null,
              onSelectChanged: (_) => onTap(s),
              cells: [
                DataCell(_stateChip(l10n, s, key: Key('shift-state-${s.id}'))),
                DataCell(
                  two(
                    s.zLabel ??
                        l10n.tuTill(
                          '${s.tillNumber ?? ''}'.isEmpty
                              ? s.deviceName
                              : '${s.tillNumber}',
                        ),
                    s.branchName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(
                  two(
                    formatAdminDateTime(s.openedAt),
                    s.closedAt == null
                        ? l10n.tuInProgress(_duration(l10n, s.openedAt, now))
                        : l10n.tuClosesAt(
                            formatAdminTime(s.closedAt!),
                            _duration(l10n, s.openedAt, s.closedAt!),
                          ),
                  ),
                ),
                DataCell(Text(s.closedByName ?? s.openedByName)),
                DataCell(
                  two(
                    formatCents(s.salesCents),
                    l10n.tuSalesCount('${s.saleCount}'),
                    end: true,
                  ),
                ),
                DataCell(
                  s.status == ShiftStatus.open
                      ? two(
                          expectedNow[s.id] == null
                              ? '—'
                              : formatCents(expectedNow[s.id]!),
                          l10n.tuNow,
                          end: true,
                        )
                      : Text(formatCents(s.expectedCents ?? 0)),
                ),
                DataCell(
                  Text(
                    s.countedCents == null ? '—' : formatCents(s.countedCents!),
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (s.flagged)
                        Icon(
                          Icons.flag,
                          key: Key('shift-flag-${s.id}'),
                          size: 16,
                          color: s.needsReview
                              ? BoColors.danger
                              : BoColors.muted,
                          semanticLabel: l10n.shiftsFlagged,
                        ),
                      Text(
                        s.varianceCents == null
                            ? '—'
                            : _signed(s.varianceCents!),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _diffColor(s),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// The cash breakdown: fondo + sales + prepayments + in − out − refunds.
class _CashLines extends StatelessWidget {
  const _CashLines({required this.shift, this.compact = false});

  final ShiftDetail shift;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = shift.cash;
    Widget line(String label, int cents, {bool bold = false, Key? key}) =>
        Container(
          key: key,
          padding: EdgeInsets.symmetric(vertical: compact ? 5 : 7),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: BoColors.divider)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
              Text(
                cents < 0 ? _signed(cents) : formatCents(cents),
                style: TextStyle(
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line(l10n.tuFloat, c.floatCents),
        line(l10n.tuCashSales('${c.cashSaleCount}'), c.cashSalesCents),
        if (!compact || c.prepaidCents != 0)
          line(l10n.tuPrepaid, c.prepaidCents),
        if (!compact || c.cashInCents != 0) line(l10n.tuCashIn, c.cashInCents),
        if (!compact || c.cashOutCents != 0)
          line(l10n.tuCashOut, -c.cashOutCents),
        if (!compact || c.cashRefundsCents != 0)
          line(l10n.tuCashRefunds, -c.cashRefundsCents),
        line(
          l10n.tuExpectedTotal,
          c.expectedCents,
          bold: true,
          key: const Key('cash-expected'),
        ),
        if (shift.countedCents != null)
          line(l10n.tuCounted, shift.countedCents!, bold: true),
      ],
    );
  }
}

/// The difference, big, with the tolerance.
class _DiffBox extends StatelessWidget {
  const _DiffBox({required this.shift});

  final ShiftDetail shift;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final open = shift.status == ShiftStatus.open;
    final v = shift.varianceCents ?? 0;
    final tone = open
        ? BoTone.info
        : v == 0
        ? BoTone.success
        : shift.flagged
        ? BoTone.danger
        : BoTone.warning;
    final title = open
        ? l10n.tuShouldHave
        : v < 0
        ? l10n.tuShort
        : v > 0
        ? l10n.tuOver
        : l10n.tuExact;
    final amount = open ? formatCents(shift.cash.expectedCents) : _signed(v);
    final sub = open
        ? l10n.tuFloatOf(formatCents(shift.floatCents))
        : v == 0
        ? l10n.tuExpectedCounted(
            formatCents(shift.expectedCents ?? 0),
            formatCents(shift.countedCents ?? 0),
          )
        : shift.flagged
        ? l10n.tuOverTolerance(formatCents(shift.toleranceCents))
        : l10n.tuWithinTolerance(formatCents(shift.toleranceCents));
    return Container(
      key: const Key('tu-diff-box'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 12.5, color: tone.text)),
          Text(
            amount,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: tone.text,
            ),
          ),
          Text(sub, style: TextStyle(fontSize: 12.5, color: tone.text)),
        ],
      ),
    );
  }
}

class _SidePanel extends ConsumerStatefulWidget {
  const _SidePanel({
    super.key,
    required this.shift,
    required this.onOpenCorte,
    required this.onReview,
  });

  final ShiftSummary shift;
  final VoidCallback onOpenCorte;
  final VoidCallback onReview;

  @override
  ConsumerState<_SidePanel> createState() => _SidePanelState();
}

class _SidePanelState extends ConsumerState<_SidePanel> {
  late final Future<ShiftDetail> _detail = ref
      .read(restClientProvider)
      .shifts
      .getShift(shiftId: widget.shift.id);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final s = widget.shift;
    return FutureBuilder<ShiftDetail>(
      future: _detail,
      builder: (context, snap) {
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: AdminErrorBanner(
              message: commonAdminError(l10n, snap.error!),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final d = snap.data!;
        final floatOnly =
            d.countedCents != null &&
            d.countedCents == d.floatCents &&
            (d.varianceCents ?? 0) < 0;
        return ListView(
          key: const Key('tu-panel'),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.zLabel ?? l10n.tuStatusOpen,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _stateChip(l10n, s),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.tuBranchTill(
                s.branchName,
                l10n.tuTill('${s.tillNumber ?? ''}'),
              ),
              style: const TextStyle(color: BoColors.muted, fontSize: 13),
            ),
            Text(
              l10n.tuWhoAt(
                s.closedByName ?? s.openedByName,
                formatAdminDateTime(s.openedAt),
              ),
              style: const TextStyle(color: BoColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            _DiffBox(shift: d),
            const SizedBox(height: 8),
            _CashLines(shift: d, compact: true),
            if (floatOnly) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('tu-hint-float'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: BoColors.warningBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l10n.tuHintFloat,
                  style: const TextStyle(
                    color: BoColors.warning,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
            if (s.reviewedAt != null) ...[
              const SizedBox(height: 8),
              AdminStatusChip(
                label: l10n.tuReviewedBy(
                  s.reviewedByName ?? '',
                  _reasonLabel(l10n, s.reviewReason),
                ),
                tone: BoTone.success,
              ),
            ],
            const SizedBox(height: 14),
            if (s.needsReview)
              FilledButton(
                key: const Key('tu-review'),
                style: FilledButton.styleFrom(
                  backgroundColor: BoColors.danger,
                  minimumSize: const Size.fromHeight(44),
                ),
                onPressed: widget.onReview,
                child: Text(l10n.tuReview),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('tu-open-corte'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(42),
              ),
              onPressed: widget.onOpenCorte,
              child: Text(l10n.tuOpenCorte),
            ),
          ],
        );
      },
    );
  }
}

/// One shift in full: the corte Z with its cash breakdown, sales by payment
/// method, counts, taxes, a timeline and notes. Counts never change here; a
/// correction is a note beside them (M4 brief 2). Pops true when a note was
/// added, so the list refreshes.
class ShiftDetailDialog extends ConsumerStatefulWidget {
  const ShiftDetailDialog({super.key, required this.shiftId, this.branch});

  final String shiftId;
  final String? branch;

  @override
  ConsumerState<ShiftDetailDialog> createState() => _ShiftDetailDialogState();
}

class _ShiftDetailDialogState extends ConsumerState<ShiftDetailDialog> {
  late Future<ShiftDetail> _shift = ref
      .read(restClientProvider)
      .shifts
      .getShift(shiftId: widget.shiftId);
  final _note = TextEditingController();
  bool _changed = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final note = _note.text.trim();
    if (note.isEmpty) return;
    setState(() {
      _changed = true;
      _shift = ref
          .read(restClientProvider)
          .shifts
          .addShiftNote(
            shiftId: widget.shiftId,
            body: V1ShiftsShiftIdNotesRequestBody(note: note),
          );
      _note.clear();
    });
  }

  void _showTicket(ShiftDetail s) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: DocumentView(
            key: const Key('tu-z-ticket'),
            lines: zDocument(
              AppLocalizations.of(context)!,
              ZHeader(
                zLabel: s.zLabel ?? '',
                branch: widget.branch,
                openedAt: s.openedAt,
                openedBy: s.openedByName,
                closedAt: s.closedAt ?? s.openedAt,
                closedBy: s.closedByName ?? '',
                floatCents: s.floatCents,
                expectedCents: s.expectedCents ?? 0,
                countedCents: s.countedCents ?? 0,
                varianceCents: s.varianceCents ?? 0,
              ),
              _domainZ(s.zReport!),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context)!.commonClose),
        ),
      ],
    ),
  );

  Widget _stat(String title, String value, String sub) => Expanded(
    child: _Box(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: BoColors.body,
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
          ),
        ],
      ),
    ),
  );

  Widget _countTable(
    AppLocalizations l10n,
    List<CashCountRow> rows,
    int amountCents,
  ) {
    // No bills listed: the cashier typed the total (M31).
    if (rows.isEmpty) {
      return Padding(
        key: const Key('tu-count-typed'),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(l10n.tuCountTyped)),
            Text(
              formatCents(amountCents),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }
    final total = rows.fold<int>(
      0,
      (a, r) => a + (r.denominationCents.json ?? 0) * r.quantity,
    );
    TextStyle head() => const TextStyle(
      fontSize: 12,
      color: BoColors.muted,
      fontWeight: FontWeight.w600,
    );
    Widget r3(String a, String b, String c, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(a, style: style)),
          Expanded(
            child: Text(b, textAlign: TextAlign.end, style: style),
          ),
          Expanded(
            child: Text(c, textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        r3(l10n.tuDenomination, l10n.tuPieces, l10n.tuAmount, style: head()),
        for (final r in rows)
          r3(
            formatCents(r.denominationCents.json ?? 0),
            '${r.quantity}',
            formatCents((r.denominationCents.json ?? 0) * r.quantity),
          ),
        r3(
          l10n.tuTotal,
          '',
          formatCents(total),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final phone = isAdminPhone(context);
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: phone ? EdgeInsets.zero : const EdgeInsets.all(24),
      backgroundColor: BoColors.page,
      shape: phone ? const RoundedRectangleBorder() : null,
      child: SizedBox(
        width: phone ? screen.width : 1120,
        height: phone ? screen.height : 760,
        child: FutureBuilder<ShiftDetail>(
          future: _shift,
          builder: (context, snap) {
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: AdminErrorBanner(
                  message: commonAdminError(l10n, snap.error!),
                ),
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final s = snap.data!;
            final z = s.zReport;
            final net = z?.netCents ?? s.salesCents;
            final avg = s.saleCount == 0 ? 0 : net ~/ s.saleCount;
            final paid = s.payments.fold<int>(0, (a, p) => a + p.amountCents);
            final events = <(DateTime, String, int?)>[
              (
                s.openedAt,
                l10n.tuEvOpened(s.openedByName, formatCents(s.floatCents)),
                null,
              ),
              for (final m in s.movements)
                (
                  m.occurredAt,
                  cashReasonLabel(l10n, m.reason.json ?? m.reason.name),
                  m.kind.json == 'OUT' ? -m.amountCents : m.amountCents,
                ),
              for (final r in s.refunds)
                (r.occurredAt, l10n.tuEvRefund(r.folio), -r.totalCents),
              for (final p in s.prepayments)
                (p.occurredAt, l10n.tuEvPrepaid(p.customerName), p.amountCents),
              if (s.closedAt != null)
                (
                  s.closedAt!,
                  l10n.tuEvClosed(
                    s.closedByName ?? '',
                    formatCents(s.countedCents ?? 0),
                  ),
                  null,
                ),
            ]..sort((a, b) => a.$1.compareTo(b.$1));

            return Column(
              key: const Key('shift-detail'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                  child: Row(
                    children: [
                      Text(
                        s.zLabel ?? l10n.tuStatusOpen,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      _chipFor(l10n, s.status, s.needsReview, s.reviewedAt),
                      if (s.reviewedAt != null) ...[
                        const SizedBox(width: 6),
                        AdminStatusChip(
                          label: l10n.tuReviewedBy(
                            s.reviewedByName ?? '',
                            _reasonLabel(l10n, s.reviewReason),
                          ),
                          tone: BoTone.warning,
                        ),
                      ],
                      const Spacer(),
                      if (z != null)
                        OutlinedButton.icon(
                          key: const Key('tu-ticket'),
                          icon: const Icon(Icons.receipt_long, size: 18),
                          label: Text(l10n.tuZTicket),
                          onPressed: () => _showTicket(s),
                        ),
                      IconButton(
                        key: const Key('shift-detail-close'),
                        tooltip: l10n.commonClose,
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(_changed),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      _stat(
                        l10n.staffBranch,
                        l10n.tuBranchTill(
                          s.branchName,
                          l10n.tuTill('${s.tillNumber ?? ''}'),
                        ),
                        s.firstFolio == null
                            ? s.deviceName
                            : l10n.tuFolios(s.firstFolio!, s.lastFolio ?? ''),
                      ),
                      const SizedBox(width: 10),
                      _stat(
                        l10n.tuOpenedBy,
                        l10n.tuWhoAt(
                          s.openedByName,
                          formatAdminTime(s.openedAt),
                        ),
                        l10n.tuFloatOf(formatCents(s.floatCents)),
                      ),
                      const SizedBox(width: 10),
                      _stat(
                        l10n.tuClosedBy,
                        s.closedAt == null
                            ? l10n.tuStillOpen
                            : l10n.tuWhoAt(
                                s.closedByName ?? '',
                                formatAdminTime(s.closedAt!),
                              ),
                        l10n.tuSalesCount('${s.saleCount}'),
                      ),
                      const SizedBox(width: 10),
                      _stat(
                        l10n.tuNetSale,
                        formatCents(net),
                        l10n.tuAvgTicket(formatCents(avg)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 11,
                          child: ListView(
                            children: [
                              _Box(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _Section(l10n.tuCashSection),
                                    const SizedBox(height: 4),
                                    _CashLines(shift: s),
                                    const SizedBox(height: 10),
                                    _DiffBox(shift: s),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              _Box(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  key: const Key('tu-payments'),
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _Section(l10n.tuPaymentsSection),
                                    const SizedBox(height: 8),
                                    if (paid > 0)
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: SizedBox(
                                          height: 12,
                                          child: Row(
                                            children: [
                                              for (final (i, p)
                                                  in s.payments.indexed)
                                                Expanded(
                                                  flex: p.amountCents,
                                                  child: ColoredBox(
                                                    color: i == 0
                                                        ? BoColors.successDot
                                                        : BoColors.infoDot,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    for (final p in s.payments)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                l10n.tuPaySales(
                                                  p.method.json == 'CASH'
                                                      ? l10n.tuPayCash
                                                      : l10n.tuPayPrepaid,
                                                  '${p.saleCount}',
                                                ),
                                              ),
                                            ),
                                            Text(formatCents(p.amountCents)),
                                          ],
                                        ),
                                      ),
                                    if (z != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          l10n.tuDiscountsLine(
                                            formatCents(z.discountCents),
                                            '${z.voidCount}',
                                            '${z.refundCount}',
                                          ),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: BoColors.muted,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 8,
                          child: ListView(
                            children: [
                              _Box(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  key: const Key('tu-count'),
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _Section(
                                      s.closeCount == null
                                          ? l10n.tuCountOpen
                                          : l10n.tuCountClose,
                                    ),
                                    const SizedBox(height: 6),
                                    _countTable(
                                      l10n,
                                      s.closeCount ?? s.openCount,
                                      s.closeCount == null
                                          ? s.floatCents
                                          : s.countedCents ?? 0,
                                    ),
                                  ],
                                ),
                              ),
                              if (z != null && z.taxes.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                _Box(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _Section(l10n.tuTaxes),
                                      for (final t in z.taxes)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  l10n.tuTaxLine(
                                                    t.kind.json ?? '',
                                                    '${t.rateBp / 100}'
                                                        .replaceAll('.0', ''),
                                                  ),
                                                ),
                                              ),
                                              Text(formatCents(t.baseCents)),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 9,
                          child: _Box(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _Section(l10n.tuTimeline),
                                const SizedBox(height: 6),
                                Expanded(
                                  child: ListView(
                                    key: const Key('tu-timeline'),
                                    children: [
                                      for (final e in events)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 5,
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              SizedBox(
                                                width: 46,
                                                child: Text(
                                                  formatAdminTime(e.$1),
                                                  style: const TextStyle(
                                                    color: BoColors.muted,
                                                    fontSize: 12.5,
                                                  ),
                                                ),
                                              ),
                                              Expanded(child: Text(e.$2)),
                                              if (e.$3 != null)
                                                Text(_signed(e.$3!)),
                                            ],
                                          ),
                                        ),
                                      const Divider(),
                                      _Section(l10n.shiftsNotes),
                                      for (final n in s.notes)
                                        Container(
                                          margin: const EdgeInsets.only(top: 6),
                                          padding: const EdgeInsets.all(9),
                                          decoration: BoxDecoration(
                                            color: BoColors.page,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(n.note),
                                              Text(
                                                formatAdminDateTime(
                                                  n.createdAt,
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: BoColors.muted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                TextField(
                                  key: const Key('shift-note'),
                                  controller: _note,
                                  maxLength: 500,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    labelText: l10n.shiftsAddNote,
                                    helperText: l10n.shiftsNoteHint,
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    key: const Key('shift-note-save'),
                                    onPressed: _save,
                                    child: Text(l10n.shiftsAddNote),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A manager records what happened with a difference, once. Over the
/// tolerance a note is required. Pops true when it was saved.
class ShiftReviewDialog extends ConsumerStatefulWidget {
  const ShiftReviewDialog({super.key, required this.shift, this.onSubmit});

  final ShiftSummary shift;

  /// Where the review is kept; the server when null. A Light tablet keeps
  /// it in its own records.
  final Future<void> Function(
    ShiftReviewReason reason,
    String? note,
    bool chargeToStaff,
  )?
  onSubmit;

  @override
  ConsumerState<ShiftReviewDialog> createState() => _ShiftReviewDialogState();
}

class _ShiftReviewDialogState extends ConsumerState<ShiftReviewDialog> {
  ShiftReviewReason _reason = ShiftReviewReason.countError;
  final _note = TextEditingController();
  bool _charge = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _noteRequired =>
      (widget.shift.varianceCents ?? 0).abs() > widget.shift.toleranceCents;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final note = _note.text.trim();
    if (_noteRequired && note.isEmpty) {
      setState(() => _error = l10n.tuReviewNoteRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final submit = widget.onSubmit;
      if (submit != null) {
        await submit(_reason, note.isEmpty ? null : note, _charge);
      } else {
        await ref
            .read(restClientProvider)
            .shifts
            .reviewShift(
              shiftId: widget.shift.id,
              body: ShiftReview(
                reason: _reason,
                note: note.isEmpty ? null : note,
                chargeToStaff: _charge,
              ),
            );
      }
      if (mounted) Navigator.of(context).pop(true);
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
    final s = widget.shift;
    final cashier = s.closedByName ?? s.openedByName;
    final reasons = [
      (ShiftReviewReason.countError, l10n.tuReasonCountError),
      (ShiftReviewReason.wrongChange, l10n.tuReasonWrongChange),
      (ShiftReviewReason.unrecordedWithdrawal, l10n.tuReasonWithdrawal),
      (ShiftReviewReason.other, l10n.tuReasonOther),
    ];
    return AlertDialog(
      key: const Key('tu-review-dialog'),
      title: Text(l10n.tuReviewTitle(s.zLabel ?? '')),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.tuReviewDiff(
                s.branchName,
                _signed(s.varianceCents ?? 0),
                cashier,
              ),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: _diffColor(s),
              ),
            ),
            const SizedBox(height: 12),
            Text(l10n.tuReviewWhat),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (r, label) in reasons)
                  ChoiceChip(
                    key: Key('tu-reason-${r.json}'),
                    label: Text(label),
                    selected: _reason == r,
                    onSelected: (_) => setState(() => _reason = r),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('tu-review-note'),
              controller: _note,
              maxLength: 500,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.tuReviewNote,
                border: const OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              key: const Key('tu-review-charge'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _charge,
              title: Text(l10n.tuChargeStaff(cashier)),
              onChanged: (v) => setState(() => _charge = v ?? false),
            ),
            if (_error != null)
              Text(
                _error!,
                key: const Key('tu-review-error'),
                style: const TextStyle(color: BoColors.danger),
              ),
            Text(
              l10n.tuReviewAudit,
              style: const TextStyle(fontSize: 12, color: BoColors.muted),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('tu-review-save'),
          style: FilledButton.styleFrom(backgroundColor: BoColors.danger),
          onPressed: _busy ? null : _save,
          child: Text(l10n.tuMarkReviewed),
        ),
      ],
    );
  }
}

/// Turnos › Movimientos sin PIN (Caja sin PIN, 30 Dec 2026): what cashiers
/// did without a PIN, Urgente first, for the owner to mark reviewed or not
/// authorised. It stays in the cashier's history; the corte doesn't change.
class _NoPinTab extends ConsumerStatefulWidget {
  const _NoPinTab({super.key, required this.branchId});

  final String? branchId;

  @override
  ConsumerState<_NoPinTab> createState() => _NoPinTabState();
}

class _NoPinTabState extends ConsumerState<_NoPinTab> {
  List<NoPinItem> _items = const [];
  bool _all = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref
          .read(noPinApiProvider)
          .list(branchId: widget.branchId, all: _all);
      if (mounted) setState(() => _items = page.items);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = commonAdminError(AppLocalizations.of(context)!, e),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String?> _review(NoPinItem item, String outcome, String? note) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(noPinApiProvider).review(item.id, outcome, note);
    } catch (e) {
      return apiErrorCode(e) == 'ALREADY_REVIEWED'
          ? l10n.npAlreadyReviewed
          : commonAdminError(l10n, e);
    }
    ref.invalidate(noPinPendingCountProvider);
    await _load();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.npTabHint,
                  style: const TextStyle(color: BoColors.muted),
                ),
              ),
              FilterChip(
                key: const Key('no-pin-show-all'),
                label: Text(l10n.npShowReviewed),
                selected: _all,
                showCheckmark: false,
                onSelected: (v) {
                  setState(() => _all = v);
                  _load();
                },
              ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: AdminErrorBanner(message: _error!),
            ),
          const SizedBox(height: 12),
          Expanded(
            child: NoPinReviewPanel(
              items: _items,
              loading: _loading,
              onReview: _review,
            ),
          ),
        ],
      ),
    );
  }
}
