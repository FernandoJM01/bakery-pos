import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Below this width the panel shows one month, centered on the screen.
const double dateRangeTwoMonthWidth = 780;

DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// A date range button for the back office (design Option A, 8 Dec 2026).
/// It opens a panel under itself with quick ranges on the left, two months
/// side by side and Cancelar / Aplicar, instead of the full-screen picker.
class BoDateRangeButton extends StatelessWidget {
  const BoDateRangeButton({
    super.key,
    required this.label,
    required this.range,
    required this.firstDate,
    required this.lastDate,
    required this.onPicked,
    this.today,
  });

  final String label;
  final DateTimeRange? range;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTimeRange> onPicked;

  /// For tests; defaults to now.
  final DateTime? today;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    final anchor = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final picked = await showBoDateRangePanel(
      context,
      anchor: anchor,
      initial: range,
      firstDate: firstDate,
      lastDate: lastDate,
      today: today,
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.calendar_today_outlined, size: 18),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 4),
          const Icon(Icons.expand_more, size: 18),
        ],
      ),
      onPressed: () => _open(context),
    );
  }
}

/// Opens the range panel under [anchor] (or centered when there is no room
/// or no anchor). Returns null when cancelled or dismissed.
Future<DateTimeRange?> showBoDateRangePanel(
  BuildContext context, {
  Rect? anchor,
  DateTimeRange? initial,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? today,
}) {
  return showGeneralDialog<DateTimeRange>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.04),
    transitionDuration: const Duration(milliseconds: 120),
    pageBuilder: (context, _, _) {
      final size = MediaQuery.sizeOf(context);
      final twoMonths = size.width >= dateRangeTwoMonthWidth;
      final panelWidth = twoMonths ? 740.0 : 340.0;
      final panel = _RangePanel(
        initial: initial,
        firstDate: _dayOf(firstDate),
        lastDate: _dayOf(lastDate),
        today: _dayOf(today ?? DateTime.now()),
        twoMonths: twoMonths,
        width: panelWidth,
      );
      if (anchor == null || !twoMonths) {
        return Center(child: panel);
      }
      final left = anchor.left.clamp(16.0, size.width - panelWidth - 16);
      final top = anchor.bottom + 6;
      return Stack(
        children: [Positioned(left: left, top: top, child: panel)],
      );
    },
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

class _Preset {
  const _Preset(this.label, this.range);
  final String label;
  final DateTimeRange range;
}

class _RangePanel extends StatefulWidget {
  const _RangePanel({
    required this.initial,
    required this.firstDate,
    required this.lastDate,
    required this.today,
    required this.twoMonths,
    required this.width,
  });

  final DateTimeRange? initial;
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime today;
  final bool twoMonths;
  final double width;

  @override
  State<_RangePanel> createState() => _RangePanelState();
}

class _RangePanelState extends State<_RangePanel> {
  DateTime? _start;
  DateTime? _end;
  late DateTime _month; // first shown month

  @override
  void initState() {
    super.initState();
    _start = widget.initial == null ? null : _dayOf(widget.initial!.start);
    _end = widget.initial == null ? null : _dayOf(widget.initial!.end);
    _showAround(_end ?? widget.today);
  }

  void _showAround(DateTime d) {
    _month = widget.twoMonths
        ? DateTime(d.year, d.month - 1)
        : DateTime(d.year, d.month);
  }

  List<_Preset> _presets(AppLocalizations l10n) {
    final t = widget.today;
    DateTimeRange r(DateTime a, DateTime b) => DateTimeRange(start: a, end: b);
    return [
      _Preset(l10n.dateRangeToday, r(t, t)),
      _Preset(
        l10n.dateRangeYesterday,
        r(
          t.subtract(const Duration(days: 1)),
          t.subtract(const Duration(days: 1)),
        ),
      ),
      _Preset(l10n.dateRangeLast7, r(t.subtract(const Duration(days: 6)), t)),
      _Preset(l10n.dateRangeLast30, r(t.subtract(const Duration(days: 29)), t)),
      _Preset(l10n.dateRangeThisMonth, r(DateTime(t.year, t.month), t)),
      _Preset(
        l10n.dateRangeLastMonth,
        r(DateTime(t.year, t.month - 1), DateTime(t.year, t.month, 0)),
      ),
    ];
  }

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

  void _preset(DateTimeRange r) {
    setState(() {
      _start = r.start;
      _end = r.end;
      _showAround(r.end);
    });
  }

  bool _canGo(int delta) {
    final first = DateTime(_month.year, _month.month + delta);
    final last = DateTime(
      first.year,
      first.month + (widget.twoMonths ? 2 : 1),
      0,
    );
    return !last.isBefore(widget.firstDate) && !first.isAfter(widget.lastDate);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ml = MaterialLocalizations.of(context);
    final end = _end ?? _start;
    final days = _start == null ? 0 : end!.difference(_start!).inDays + 1;
    final presets = _presets(l10n);

    Widget navButton(int delta, IconData icon, String tooltip, Key key) =>
        SizedBox(
          width: 36,
          height: 36,
          child: IconButton(
            key: key,
            tooltip: tooltip,
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              side: const BorderSide(color: BoColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: Icon(icon, size: 18, color: BoColors.body),
            onPressed: _canGo(delta)
                ? () => setState(
                    () => _month = DateTime(_month.year, _month.month + delta),
                  )
                : null,
          ),
        );

    final months = [
      for (var i = 0; i < (widget.twoMonths ? 2 : 1); i++)
        _MonthGrid(
          month: DateTime(_month.year, _month.month + i),
          start: _start,
          end: _end,
          today: widget.today,
          firstDate: widget.firstDate,
          lastDate: widget.lastDate,
          onTap: _tap,
        ),
    ];

    final calendar = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            navButton(
              -1,
              Icons.chevron_left,
              ml.previousMonthTooltip,
              const Key('range-prev'),
            ),
            Expanded(
              child: Row(
                children: [
                  for (final m in months)
                    Expanded(
                      child: Text(
                        ml.formatMonthYear(m.month),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: BoColors.ink,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            navButton(
              1,
              Icons.chevron_right,
              ml.nextMonthTooltip,
              const Key('range-next'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < months.length; i++) ...[
              if (i > 0) const SizedBox(width: 24),
              Expanded(child: months[i]),
            ],
          ],
        ),
      ],
    );

    final quick = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
          child: Text(
            l10n.dateRangeQuick.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: BoColors.muted,
            ),
          ),
        ),
        for (var i = 0; i < presets.length; i++)
          _PresetTile(
            key: Key('range-preset-$i'),
            label: presets[i].label,
            selected:
                _start == presets[i].range.start && end == presets[i].range.end,
            onTap: () => _preset(presets[i].range),
          ),
      ],
    );

    final chips = Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < presets.length; i++)
          ChoiceChip(
            key: Key('range-preset-$i'),
            label: Text(presets[i].label),
            selected:
                _start == presets[i].range.start && end == presets[i].range.end,
            onSelected: (_) => _preset(presets[i].range),
          ),
      ],
    );

    return Material(
      color: BoColors.surface,
      elevation: 8,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        key: const Key('range-panel'),
        width: widget.width,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: BoColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.twoMonths)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 156, child: quick),
                    const VerticalDivider(
                      width: 33,
                      thickness: 1,
                      color: BoColors.divider,
                    ),
                    Expanded(child: calendar),
                  ],
                ),
              )
            else ...[
              chips,
              const SizedBox(height: 12),
              calendar,
            ],
            const SizedBox(height: 14),
            const Divider(height: 1, color: BoColors.divider),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text.rich(
                  key: const Key('range-summary'),
                  TextSpan(
                    children: _start == null
                        ? [
                            TextSpan(
                              text: l10n.dateRangePick,
                              style: const TextStyle(color: BoColors.muted),
                            ),
                          ]
                        : [
                            TextSpan(
                              text:
                                  '${ml.formatShortMonthDay(_start!)} – ${ml.formatShortMonthDay(end!)} ${end.year}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: BoColors.ink,
                              ),
                            ),
                            TextSpan(
                              text: ' · ${l10n.dateRangeDays(days)}',
                              style: const TextStyle(color: BoColors.muted),
                            ),
                          ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      key: const Key('range-cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.commonCancel),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('range-apply'),
                      onPressed: _start == null
                          ? null
                          : () => Navigator.of(context)
                                .pop(DateTimeRange(start: _start!, end: end!)),
                      child: Text(l10n.dateRangeApply),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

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
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? BoColors.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? BoColors.accentInk : BoColors.body,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.start,
    required this.end,
    required this.today,
    required this.firstDate,
    required this.lastDate,
    required this.onTap,
  });

  final DateTime month;
  final DateTime? start;
  final DateTime? end;
  final DateTime today;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final ml = MaterialLocalizations.of(context);
    final firstWeekday = ml.firstDayOfWeekIndex; // 0 = Sunday
    final offset =
        (DateTime(month.year, month.month).weekday % 7 - firstWeekday) % 7;
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    final last = end ?? start;

    Widget cell(int i) {
      if (i < offset || i >= offset + count) return const SizedBox(height: 36);
      final d = DateTime(month.year, month.month, i - offset + 1);
      final enabled = !d.isBefore(firstDate) && !d.isAfter(lastDate);
      final isEdge = d == start || d == last;
      final inRange =
          start != null &&
          last != null &&
          d.isAfter(start!) &&
          d.isBefore(last);
      final isToday = d == today;
      return SizedBox(
        height: 36,
        child: Material(
          color: isEdge
              ? BoColors.accent
              : inRange
              ? BoColors.accentSoft
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(inRange ? 0 : 8),
            side: isToday && !isEdge
                ? const BorderSide(color: BoColors.accent)
                : BorderSide.none,
          ),
          child: InkWell(
            key: Key(
              'range-day-${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
            ),
            borderRadius: BorderRadius.circular(8),
            onTap: enabled ? () => onTap(d) : null,
            child: Center(
              child: Text(
                ml.formatDecimal(d.day),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isEdge ? FontWeight.w600 : FontWeight.w400,
                  color: isEdge
                      ? Colors.white
                      : !enabled
                      ? BoColors.disabled
                      : inRange
                      ? BoColors.accentInk
                      : BoColors.ink,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final total = ((offset + count) / 7).ceil() * 7;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    ml.narrowWeekdays[(firstWeekday + i) % 7],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: BoColors.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var row = 0; row < total ~/ 7; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++) Expanded(child: cell(row * 7 + c)),
              ],
            ),
          ),
      ],
    );
  }
}
