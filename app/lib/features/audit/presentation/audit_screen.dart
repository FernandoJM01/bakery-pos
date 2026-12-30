import 'dart:convert';
import 'dart:typed_data';

import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/download/save_file.dart';
import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/backoffice/common/date_range_popover.dart';
import 'package:bakery_pos/features/backoffice/common/readable_fields.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/features/reports/presentation/pulse_tab.dart';
import 'package:bakery_pos/features/reports/presentation/report_tabs.dart';
import 'package:bakery_pos/features/staff/data/staff_admin_service.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String auditActionLabel(String action, AppLocalizations l10n) {
  switch (action) {
    case 'auth.login_success':
      return l10n.auditLoginSuccess;
    case 'auth.login_failure':
      return l10n.auditLoginFailure;
    case 'auth.locked':
      return l10n.auditLocked;
    case 'auth.logout':
      return l10n.auditLogout;
    case 'auth.approval_granted':
      return l10n.auditApprovalGranted;
    case 'auth.approval_denied':
      return l10n.auditApprovalDenied;
    case 'staff.created':
      return l10n.auditStaffCreated;
    case 'staff.updated':
      return l10n.auditStaffUpdated;
    case 'staff.deactivated':
      return l10n.auditStaffDeactivated;
    case 'staff.pin_changed':
      return l10n.auditStaffPinChanged;
    case 'device.created':
      return l10n.auditDeviceCreated;
    case 'device.activated':
      return l10n.auditDeviceActivated;
    case 'device.revoked':
      return l10n.auditDeviceRevoked;
    case 'branch.created':
      return l10n.auditBranchCreated;
    case 'branch.updated':
      return l10n.auditBranchUpdated;
    case 'sale.discount_over_limit':
      return l10n.auditSaleDiscountOverLimit;
    case 'sale.refunded':
      return l10n.auditSaleRefunded;
    case 'sale.voided':
      return l10n.auditSaleVoided;
    case 'sale.ticket_discarded':
      return l10n.auditSaleTicketDiscarded;
    case 'cash.shift_opened':
      return l10n.auditCashShiftOpened;
    case 'cash.movement':
      return l10n.auditCashMovement;
    case 'cash.shift_closed':
      return l10n.auditCashShiftClosed;
    case 'cash.variance_flagged':
      return l10n.auditCashVarianceFlagged;
    case 'cash.drawer_opened':
      return l10n.auditCashDrawerOpened;
    case 'cash.note_added':
      return l10n.auditCashNoteAdded;
    case 'cash.shift_reviewed':
      return l10n.auditCashShiftReviewed;
    default:
      final name = l10n.auActionName(action.replaceAll('.', '_'));
      return name == '-' ? action : name;
  }
}

/// Auditoría's categories (M29), by the start of the action.
enum AuditCategory { all, sales, cash, access, staff, stock, settings }

AuditCategory auditCategoryOf(String action) {
  final head = action.split('.').first;
  return switch (head) {
    'sale' || 'order' || 'oven' || 'customer' => AuditCategory.sales,
    'cash' => AuditCategory.cash,
    'auth' || 'device' => AuditCategory.access,
    'staff' => AuditCategory.staff,
    'stock' => AuditCategory.stock,
    _ => AuditCategory.settings,
  };
}

/// What happens many times a day and buries the rest.
const routineActions = {
  'stock.production_entered',
  'stock.waste_recorded',
  'auth.login_success',
  'auth.logout',
};

/// What an owner wants to see first: money back, cash that does not add up,
/// failed PINs and stock that does not match.
const sensitiveActions = {
  'auth.login_failure',
  'auth.locked',
  'auth.approval_denied',
  'sale.refunded',
  'sale.voided',
  'sale.ticket_discarded',
  'cash.variance_flagged',
  'cash.drawer_opened',
  'stock.count_adjusted',
  'stock.ledger_mismatch',
  'stock.transfer_mismatch',
  'device.revoked',
};

/// Worth a look, not alarming.
const reviewActions = {'sale.discount_over_limit', 'order.missed'};

String _categoryLabel(AppLocalizations l10n, AuditCategory c) => switch (c) {
  AuditCategory.all => l10n.auCatAll,
  AuditCategory.sales => l10n.auCatSales,
  AuditCategory.cash => l10n.auCatCash,
  AuditCategory.access => l10n.auCatAccess,
  AuditCategory.staff => l10n.auCatStaff,
  AuditCategory.stock => l10n.auCatStock,
  AuditCategory.settings => l10n.auCatSettings,
};

/// Back office Auditoría (M29): the period's sensitive events up top, the
/// log by category and by day, routine hidden, each entry readable.
class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  static const _pageSize = 50;

  AuditCategory _category = AuditCategory.all;
  bool _onlySensitive = false;
  bool _hideRoutine = true;
  String? _branchId;
  String? _staffId;
  late DateTimeRange _range = DateTimeRange(
    start: DateUtils.dateOnly(DateTime.now()).subtract(const Duration(days: 6)),
    end: DateUtils.dateOnly(DateTime.now()),
  );

  final List<Map<String, dynamic>> _items = [];
  Map<String, int> _counts = const {};
  String? _nextCursor;
  bool _loading = true;
  String? _error;

  /// Bumped on every request; a response for an older request (a filter
  /// changed or a reload started meanwhile) is dropped instead of mixing
  /// rows from two filters.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(reset: true));
  }

  Map<String, dynamic> get _scope => {
    'from': _range.start.toUtc().toIso8601String(),
    // Through the end of the last chosen day.
    'to': _range.end.add(const Duration(days: 1)).toUtc().toIso8601String(),
    'branchId': ?_branchId,
    'staffId': ?_staffId,
  };

  /// The actions the list asks for, from the category and the switches.
  Map<String, String> _actionQuery() {
    final known = _counts.keys;
    Iterable<String> only = _category == AuditCategory.all
        ? const []
        : known.where((a) => auditCategoryOf(a) == _category);
    if (_onlySensitive) {
      only = (_category == AuditCategory.all ? sensitiveActions : only).where(
        sensitiveActions.contains,
      );
      if (only.isEmpty) only = const ['-'];
    } else if (_category != AuditCategory.all && only.isEmpty) {
      only = const ['-'];
    }
    return {
      if (only.isNotEmpty) 'actions': only.join(','),
      if (_hideRoutine && !_onlySensitive)
        'excludeActions': routineActions.join(','),
    };
  }

  Future<Map<String, dynamic>> _page(String? cursor, int limit) async {
    final res = await ref
        .read(dioProvider)
        .get<Map<String, dynamic>>(
          '/v1/audit-log',
          queryParameters: {
            ..._scope,
            ..._actionQuery(),
            'limit': limit,
            'cursor': ?cursor,
          },
        );
    return res.data!;
  }

  Future<void> _load({required bool reset}) async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (reset) {
        final sum = await ref
            .read(dioProvider)
            .get<Map<String, dynamic>>(
              '/v1/audit-log/summary',
              queryParameters: _scope,
            );
        if (!mounted || generation != _generation) return;
        _counts = {
          for (final r in (sum.data!['items'] as List).cast<Map>())
            r['action'] as String: r['count'] as int,
        };
      }
      final page = await _page(reset ? null : _nextCursor, _pageSize);
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(
          (page['items'] as List).cast<Map>().map(
            (e) => e.cast<String, dynamic>(),
          ),
        );
        _nextCursor = page['nextCursor'] as String?;
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        final l10n = AppLocalizations.of(context)!;
        setState(() => _error = commonAdminError(l10n, e));
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _setFilter(VoidCallback change) {
    setState(change);
    _load(reset: true);
  }

  /// Up to 2,000 entries with the current filters, as a CSV file.
  Future<void> _export(
    Map<String, String> branchNames,
    Map<String, String> staffNames,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final rows = <Map<String, dynamic>>[];
      String? cursor;
      do {
        final page = await _page(cursor, 200);
        rows.addAll(
          (page['items'] as List).cast<Map>().map(
            (e) => e.cast<String, dynamic>(),
          ),
        );
        cursor = page['nextCursor'] as String?;
      } while (cursor != null && rows.length < 2000);
      String cell(String v) => '"${v.replaceAll('"', '""')}"';
      final lines = [
        [
          l10n.auWhen,
          l10n.auWhat,
          l10n.auWho,
          l10n.auWhere,
          l10n.auDetails,
        ].map(cell).join(','),
        for (final r in rows)
          [
            formatAdminDateTime(DateTime.parse(r['occurredAt'] as String)),
            auditActionLabel(r['action'] as String, l10n),
            r['actorStaffId'] == null
                ? l10n.auditSystem
                : staffNames[r['actorStaffId']] ?? l10n.auditUnknownPerson,
            branchNames[r['branchId']] ?? '',
            [for (final (k, v) in readableFields(l10n, r['data'])) '$k: $v']
                .join(' · '),
          ].map(cell).join(','),
      ];
      const name = 'auditoria.csv';
      await saveFile(
        name,
        Uint8List.fromList(utf8.encode('\uFEFF${lines.join('\r\n')}')),
        'text/csv',
      );
      messenger.showSnackBar(SnackBar(content: Text(l10n.auExported(name))));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(commonAdminError(l10n, e))),
      );
    }
  }

  int _count(bool Function(String) test) =>
      _counts.entries.where((e) => test(e.key)).fold(0, (a, e) => a + e.value);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final staff = ref.watch(staffAdminProvider).value ?? const [];
    final branchNames = {for (final b in branches) b.id: b.name};
    final staffNames = {for (final s in staff) s.id: s.displayName};
    final sensitive = _count(sensitiveActions.contains);
    final total = _count((_) => true);
    final routine = _count(routineActions.contains);

    final header = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        BoDateRangeButton(
          key: const Key('audit-date-filter'),
          label: l10n.auRange(
            formatAdminDateTime(_range.start).split(' ').first,
            formatAdminDateTime(_range.end).split(' ').first,
          ),
          range: _range,
          firstDate: DateTime(DateTime.now().year - 2),
          lastDate: DateTime.now(),
          onPicked: (r) => _setFilter(() => _range = r),
        ),
        SizedBox(
          width: 210,
          child: DropdownButtonFormField<String?>(
            key: const Key('audit-branch-filter'),
            initialValue: _branchId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.staffBranch,
              isDense: true,
            ),
            items: [
              DropdownMenuItem(value: null, child: Text(l10n.allBranches)),
              for (final b in branches)
                DropdownMenuItem(value: b.id, child: Text(b.name)),
            ],
            onChanged: (v) => _setFilter(() => _branchId = v),
          ),
        ),
        OutlinedButton.icon(
          key: const Key('audit-export'),
          icon: const Icon(Icons.download_outlined),
          label: Text(l10n.auExport),
          onPressed: () => _export(branchNames, staffNames),
        ),
        IconButton(
          tooltip: l10n.commonRefresh,
          icon: const Icon(Icons.refresh),
          onPressed: () => _load(reset: true),
        ),
      ],
    );

    final tiles = tileGrid([
      Tile(
        label: l10n.auSensitiveWeek,
        value: '$sensitive',
        valueKey: const Key('audit-kpi-sensitive'),
        alert: sensitive > 0,
        note: l10n.auSensitiveSub(
          _count((a) => a == 'sale.refunded' || a == 'sale.voided'),
          _count((a) => a == 'cash.variance_flagged'),
          _count((a) => a == 'auth.login_failure' || a == 'auth.locked'),
        ),
      ),
      Tile(
        label: l10n.auDiscounts,
        value: '${_count((a) => a == 'sale.discount_over_limit')}',
        note: l10n.auDiscountsSub,
      ),
      Tile(
        label: l10n.auRefunds,
        value:
            '${_count((a) => a == 'sale.refunded' || a == 'sale.voided' || a == 'sale.ticket_discarded')}',
        note: l10n.auRefundsSub,
      ),
      Tile(
        label: l10n.auTotal,
        value: '$total',
        valueKey: const Key('audit-kpi-total'),
        note: _hideRoutine ? l10n.auRoutineHidden(routine) : null,
      ),
    ]);

    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card2(
          padding: 8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                child: Text(
                  l10n.auCategory,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: BoColors.muted,
                  ),
                ),
              ),
              for (final c in AuditCategory.values)
                _CategoryButton(
                  key: Key('audit-cat-${c.name}'),
                  label: _categoryLabel(l10n, c),
                  count: c == AuditCategory.all
                      ? total - (_hideRoutine ? routine : 0)
                      : _count(
                          (a) =>
                              auditCategoryOf(a) == c &&
                              !(_hideRoutine && routineActions.contains(a)),
                        ),
                  selected: _category == c,
                  onTap: () => _setFilter(() => _category = c),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card2(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  key: const Key('audit-only-sensitive'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(l10n.auOnlySensitive),
                  value: _onlySensitive,
                  onChanged: (v) => _setFilter(() => _onlySensitive = v),
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  key: const Key('audit-hide-routine'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(l10n.auHideRoutine),
                  value: _hideRoutine,
                  onChanged: (v) => _setFilter(() => _hideRoutine = v),
                ),
              ),
              Text(
                l10n.auRoutineHelp,
                style: const TextStyle(fontSize: 12, color: BoColors.muted),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                key: const Key('audit-staff-filter'),
                initialValue: _staffId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.auditPerson,
                  isDense: true,
                ),
                items: [
                  DropdownMenuItem(
                    value: null,
                    child: Text(l10n.auditAllPeople),
                  ),
                  for (final s in staff)
                    DropdownMenuItem(value: s.id, child: Text(s.displayName)),
                ],
                onChanged: (v) => _setFilter(() => _staffId = v),
              ),
            ],
          ),
        ),
      ],
    );

    // The entries, a heading before each new day.
    final rows = <Widget>[];
    DateTime? day;
    for (final e in _items) {
      final at = DateTime.parse(e['occurredAt'] as String).toLocal();
      final d = DateUtils.dateOnly(at);
      if (d != day) {
        day = d;
        rows.add(_DayHeading(day: d));
      }
      rows.add(
        _AuditTile(
          key: Key('audit-entry-${e['id']}'),
          entry: e,
          at: at,
          branchNames: branchNames,
          staffNames: staffNames,
        ),
      );
    }

    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) AdminErrorBanner(message: _error!),
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator()
                  : Text(l10n.auditEmpty),
            ),
          ),
        ...rows,
        if (_nextCursor != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: OutlinedButton(
                key: const Key('audit-load-more'),
                onPressed: _loading ? null : () => _load(reset: false),
                child: Text(l10n.auditLoadMore),
              ),
            ),
          ),
      ],
    );

    return Scaffold(
      backgroundColor: BoColors.page,
      appBar: adminSectionBar(context, title: Text(l10n.auditTitle)),
      body: ListView(
        key: const Key('audit-list'),
        padding: const EdgeInsets.all(20),
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l10n.auIntro, style: const TextStyle(color: BoColors.muted)),
              header,
            ],
          ),
          const SizedBox(height: 16),
          tiles,
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) => c.maxWidth >= 900
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 250, child: side),
                      const SizedBox(width: 20),
                      Expanded(child: list),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [side, const SizedBox(height: 16), list],
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? BoColors.accentSoft : Colors.transparent,
    borderRadius: BorderRadius.circular(8),
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: selected ? BoColors.accentInk : BoColors.ink,
                ),
              ),
            ),
            Text(
              count.toString(),
              style: TextStyle(
                color: selected ? BoColors.accentInk : BoColors.muted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DayHeading extends StatelessWidget {
  const _DayHeading({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final today = DateUtils.dateOnly(DateTime.now());
    final full = MaterialLocalizations.of(context).formatFullDate(day);
    final text = day == today
        ? l10n.auPair(l10n.auToday, full)
        : day == today.subtract(const Duration(days: 1))
        ? l10n.auPair(l10n.auYesterday, full)
        : full;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 6),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: BoColors.muted,
          letterSpacing: .3,
        ),
      ),
    );
  }
}

class _AuditTile extends StatefulWidget {
  const _AuditTile({
    super.key,
    required this.entry,
    required this.at,
    required this.branchNames,
    required this.staffNames,
  });

  final Map<String, dynamic> entry;
  final DateTime at;
  final Map<String, String> branchNames;
  final Map<String, String> staffNames;

  @override
  State<_AuditTile> createState() => _AuditTileState();
}

class _AuditTileState extends State<_AuditTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final e = widget.entry;
    final action = e['action'] as String;
    final actor = e['actorStaffId'] as String?;
    final approver = e['approverStaffId'] as String?;
    final branch = e['branchId'] as String?;
    final who = actor == null
        ? l10n.auditSystem
        : widget.staffNames[actor] ?? l10n.auditUnknownPerson;
    final parts = [
      who,
      if (approver != null)
        l10n.auditApprovedBy(
          widget.staffNames[approver] ?? l10n.auditUnknownPerson,
        ),
      if (branch != null) widget.branchNames[branch] ?? '—',
    ];
    final fields = readableFields(l10n, e['data']);
    final amount = mainAmountCents(e['data']);
    final sensitive = sensitiveActions.contains(action);
    final review = reviewActions.contains(action);
    final tone = sensitive
        ? BoColors.danger
        : review
        ? BoColors.warning
        : null;
    final time = TimeOfDay.fromDateTime(widget.at).format(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: sensitive ? BoColors.dangerBg : BoColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BoColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: tone ?? Colors.transparent, width: 4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: fields.isEmpty
                  ? null
                  : () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        time,
                        style: const TextStyle(
                          fontSize: 13,
                          color: BoColors.muted,
                        ),
                      ),
                    ),
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: sensitive
                          ? BoColors.dangerBg
                          : review
                          ? BoColors.warningBg
                          : BoColors.neutralBg,
                      child: Text(
                        who.characters.first.toUpperCase(),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: tone ?? BoColors.neutral,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auditActionLabel(action, l10n),
                            style: TextStyle(
                              fontWeight: sensitive || review
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                          Text(
                            parts.join(' · '),
                            style: const TextStyle(
                              fontSize: 13,
                              color: BoColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (amount != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          formatCents(amount),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    if (sensitive || review)
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Chip2(
                          sensitive ? l10n.auSensitive : l10n.auReview,
                          sensitive ? 'bad' : 'flat',
                        ),
                      ),
                    if (fields.isNotEmpty)
                      Icon(
                        _open ? Icons.expand_less : Icons.expand_more,
                        color: BoColors.muted,
                      ),
                  ],
                ),
              ),
            ),
            if (_open)
              Padding(
                padding: const EdgeInsets.fromLTRB(110, 0, 16, 14),
                child: Wrap(
                  key: Key('audit-details-${e['id']}'),
                  spacing: 24,
                  runSpacing: 6,
                  children: [
                    for (final (k, v) in fields)
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: l10n.auLabel(k),
                              style: const TextStyle(color: BoColors.muted),
                            ),
                            TextSpan(text: v),
                          ],
                        ),
                        style: const TextStyle(fontSize: 13),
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
