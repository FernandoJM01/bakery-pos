import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

/// Days only, no time: the start of [d] in local time.
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// The quick choices beside the calendar, as inclusive day ranges ending no
/// later than [today].
enum RangePreset {
  today,
  yesterday,
  last7,
  thisWeek,
  lastWeek,
  thisMonth,
  lastMonth,
  last30;

  DateTimeRange of(DateTime now) {
    final t = dayOf(now);
    final monday = t.subtract(Duration(days: t.weekday - 1));
    return switch (this) {
      today => DateTimeRange(start: t, end: t),
      yesterday => DateTimeRange(
        start: t.subtract(const Duration(days: 1)),
        end: t.subtract(const Duration(days: 1)),
      ),
      last7 => DateTimeRange(
        start: t.subtract(const Duration(days: 6)),
        end: t,
      ),
      thisWeek => DateTimeRange(start: monday, end: t),
      lastWeek => DateTimeRange(
        start: monday.subtract(const Duration(days: 7)),
        end: monday.subtract(const Duration(days: 1)),
      ),
      thisMonth => DateTimeRange(start: DateTime(t.year, t.month), end: t),
      lastMonth => DateTimeRange(
        start: DateTime(t.year, t.month - 1),
        end: DateTime(t.year, t.month, 0),
      ),
      last30 => DateTimeRange(
        start: t.subtract(const Duration(days: 29)),
        end: t,
      ),
    };
  }
}

/// How many calendar days an inclusive range covers.
int daysIn(DateTimeRange r) =>
    DateTime.utc(r.end.year, r.end.month, r.end.day)
        .difference(DateTime.utc(r.start.year, r.start.month, r.start.day))
        .inDays +
    1;

/// Choosing a range of days, from one day to another: quick choices on the
/// left, Desde and Hasta, and two months side by side. Days after [today] or
/// before [first] can't be chosen. Returns the inclusive day range.
Future<DateTimeRange?> showSalesRangeDialog(
  BuildContext context, {
  required DateTime today,
  required DateTime first,
  DateTimeRange? initial,
}) => showDialog<DateTimeRange>(
  context: context,
  builder: (_) => SalesRangeDialog(
    today: dayOf(today),
    first: dayOf(first),
    initial: initial,
  ),
);

class SalesRangeDialog extends StatefulWidget {
  const SalesRangeDialog({
    super.key,
    required this.today,
    required this.first,
    this.initial,
  });

  final DateTime today;
  final DateTime first;
  final DateTimeRange? initial;

  @override
  State<SalesRangeDialog> createState() => _SalesRangeDialogState();
}

class _SalesRangeDialogState extends State<SalesRangeDialog> {
  DateTime? _start;
  DateTime? _end;

  /// The month on the left; the right one is the month after.
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    _start = widget.initial == null ? null : dayOf(widget.initial!.start);
    _end = widget.initial == null ? null : dayOf(widget.initial!.end);
    final anchor = _end ?? widget.today;
    _month = _clampMonth(DateTime(anchor.year, anchor.month - 1));
  }

  DateTime get _lastLeft => DateTime(widget.today.year, widget.today.month - 1);
  DateTime get _firstLeft => DateTime(widget.first.year, widget.first.month);

  DateTime _clampMonth(DateTime m) {
    if (m.isAfter(_lastLeft)) return _lastLeft;
    if (m.isBefore(_firstLeft)) return _firstLeft;
    return m;
  }

  bool _enabled(DateTime d) =>
      !d.isAfter(widget.today) && !d.isBefore(widget.first);

  void _tap(DateTime d) {
    setState(() {
      if (_start == null || _end != null) {
        _start = d;
        _end = null;
      } else if (d.isBefore(_start!)) {
        _start = d;
      } else {
        _end = d;
      }
    });
  }

  void _preset(RangePreset p) {
    final r = p.of(widget.today);
    setState(() {
      _start = r.start.isBefore(widget.first) ? widget.first : r.start;
      _end = r.end;
      _month = _clampMonth(DateTime(_end!.year, _end!.month - 1));
    });
  }

  DateTimeRange? get _range => _start == null
      ? null
      : DateTimeRange(start: _start!, end: _end ?? _start!);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final m = MaterialLocalizations.of(context);
    final range = _range;
    final presets = {
      RangePreset.today: l10n.hiToday,
      RangePreset.yesterday: l10n.hiYesterday,
      RangePreset.last7: l10n.drLast7,
      RangePreset.thisWeek: l10n.drThisWeek,
      RangePreset.lastWeek: l10n.drLastWeek,
      RangePreset.thisMonth: l10n.drThisMonth,
      RangePreset.lastMonth: l10n.drLastMonth,
      RangePreset.last30: l10n.drLast30,
    };
    Widget field(String label, DateTime? d, bool active) => Expanded(
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.primaryAmber : AppColors.surfaceHighlight,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textMuted,
              ),
            ),
            Text(
              d == null ? '—' : m.formatFullDate(d),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
    final right = DateTime(_month.year, _month.month + 1);
    return Dialog(
      key: const Key('range-dialog'),
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 200,
                padding: const EdgeInsets.fromLTRB(10, 16, 10, 16),
                decoration: const BoxDecoration(
                  border: Border(
                    right: BorderSide(color: AppColors.surfaceElevated),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                      child: Text(
                        l10n.drQuick,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    for (final e in presets.entries)
                      _PresetTile(
                        key: Key('range-preset-${e.key.name}'),
                        label: e.value,
                        selected:
                            range != null &&
                            _end != null &&
                            _sameRange(range, e.key.of(widget.today)),
                        onTap: () => _preset(e.key),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          field(
                            l10n.drFrom,
                            _start,
                            _start == null || _end != null,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Icon(
                              Icons.arrow_forward,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                          ),
                          field(
                            l10n.drTo,
                            _end,
                            _start != null && _end == null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _Month(
                              month: _month,
                              start: _start,
                              end: _end,
                              enabled: _enabled,
                              onTap: _tap,
                              leading: IconButton(
                                key: const Key('range-prev'),
                                tooltip: l10n.drPrevMonth,
                                icon: const Icon(Icons.chevron_left),
                                onPressed: _month.isAfter(_firstLeft)
                                    ? () => setState(
                                        () => _month = DateTime(
                                          _month.year,
                                          _month.month - 1,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _Month(
                              month: right,
                              start: _start,
                              end: _end,
                              enabled: _enabled,
                              onTap: _tap,
                              trailing: IconButton(
                                key: const Key('range-next'),
                                tooltip: l10n.drNextMonth,
                                icon: const Icon(Icons.chevron_right),
                                onPressed: _month.isBefore(_lastLeft)
                                    ? () => setState(
                                        () => _month = DateTime(
                                          _month.year,
                                          _month.month + 1,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(
                        height: 24,
                        color: AppColors.surfaceElevated,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.drHint,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(l10n.commonCancel),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            key: const Key('range-apply'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(140, 48),
                            ),
                            onPressed: range == null
                                ? null
                                : () => Navigator.of(context).pop(range),
                            child: Text(
                              l10n.drApply(range == null ? 0 : daysIn(range)),
                            ),
                          ),
                        ],
                      ),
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

bool _sameRange(DateTimeRange a, DateTimeRange b) =>
    dayOf(a.start) == dayOf(b.start) && dayOf(a.end) == dayOf(b.end);

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.amberGlow : Colors.transparent,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected
                ? AppColors.primaryAmberHover
                : AppColors.textPrimary,
          ),
        ),
      ),
    ),
  );
}

/// One month as a grid of days, the chosen range shaded.
class _Month extends StatelessWidget {
  const _Month({
    required this.month,
    required this.start,
    required this.end,
    required this.enabled,
    required this.onTap,
    this.leading,
    this.trailing,
  });

  final DateTime month;
  final DateTime? start;
  final DateTime? end;
  final bool Function(DateTime) enabled;
  final ValueChanged<DateTime> onTap;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final m = MaterialLocalizations.of(context);
    final firstIndex = m.firstDayOfWeekIndex;
    final narrow = [
      for (var i = 0; i < 7; i++) m.narrowWeekdays[(firstIndex + i) % 7],
    ];
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    // DateTime.weekday: 1 = Monday … 7 = Sunday; narrowWeekdays starts Sunday.
    final offset =
        (DateTime(month.year, month.month).weekday % 7 - firstIndex) % 7;
    final cells = offset + days;
    final rows = (cells / 7).ceil();
    return Column(
      children: [
        SizedBox(
          height: 44,
          child: Row(
            children: [
              SizedBox(width: 44, child: leading),
              Expanded(
                child: Text(
                  m.formatMonthYear(month),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: 44, child: trailing),
            ],
          ),
        ),
        Row(
          children: [
            for (final w in narrow)
              Expanded(
                child: SizedBox(
                  height: 24,
                  child: Center(
                    child: Text(
                      w,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(child: _day(r * 7 + c - offset + 1, days)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _day(int n, int days) {
    if (n < 1 || n > days) return const SizedBox(height: 40);
    final d = DateTime(month.year, month.month, n);
    final isStart = start != null && d == start;
    final isEnd = end != null && d == end;
    final inside =
        start != null && end != null && d.isAfter(start!) && d.isBefore(end!);
    final on = enabled(d);
    final edge = isStart || isEnd;
    final shadeLeft = (inside || (isEnd && end != start));
    final shadeRight = (inside || (isStart && end != null && end != start));
    return SizedBox(
      height: 40,
      child: Stack(
        children: [
          if (shadeLeft || shadeRight)
            Row(
              children: [
                Expanded(
                  child: Container(
                    color: shadeLeft ? AppColors.amberGlow : null,
                  ),
                ),
                Expanded(
                  child: Container(
                    color: shadeRight ? AppColors.amberGlow : null,
                  ),
                ),
              ],
            ),
          Center(
            child: InkResponse(
              key: Key('range-day-${d.year}-${d.month}-${d.day}'),
              onTap: on ? () => onTap(d) : null,
              radius: 22,
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: edge
                    ? const BoxDecoration(
                        color: AppColors.primaryAmber,
                        shape: BoxShape.circle,
                      )
                    : null,
                child: Text(
                  n.toString(),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: edge ? FontWeight.w700 : FontWeight.w400,
                    color: edge
                        ? Colors.white
                        : !on
                        ? AppColors.textDisabled
                        : inside
                        ? AppColors.primaryAmberHover
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
