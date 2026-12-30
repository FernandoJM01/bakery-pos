import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/escpos.dart';
import '../../reports/data/insights.dart';
import '../../reports/presentation/production_tab.dart';
import '../../reports/presentation/pulse_tab.dart';
import '../../sale/domain/ticket.dart';
import '../../stock/domain/stock_math.dart';
import '../data/local_insights.dart';

/// The baker's list for the ticket printer: what to make tomorrow.
List<PrintLine> bakerTicket(AppLocalizations l10n, ProductionReport r) => [
  PrintLine(l10n.rpBakerTitle, bold: true, center: true, large: true),
  PrintLine(
    l10n.rpForTomorrow(
      weekdayName(l10n, r.tomorrow),
      shortDate(l10n, r.tomorrow),
    ),
    center: true,
  ),
  const PrintLine.rule(),
  PrintLine(l10n.reportsProduct, right: l10n.rpMake, bold: true),
  for (final x in r.items)
    if (x.suggested > 0) PrintLine(x.name, right: l10n.rpPieces(x.suggested)),
  const PrintLine.rule(),
  PrintLine(l10n.rpSuggested, right: l10n.rpPieces(r.suggested), bold: true),
];

/// ¿Cómo vamos? or Producción vs venta on a Light tablet (M28): the same
/// screens as the back office, worked out from this tablet's own records,
/// for the day picked here.
class LocalInsightsTab extends ConsumerStatefulWidget {
  const LocalInsightsTab({super.key, this.production = false});

  /// Producción vs venta instead of ¿Cómo vamos?.
  final bool production;

  @override
  ConsumerState<LocalInsightsTab> createState() => _LocalInsightsTabState();
}

class _LocalInsightsTabState extends ConsumerState<LocalInsightsTab> {
  String? _day;

  Future<bool> _print(ProductionReport r) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      return await ref.read(printerServiceProvider).print(bakerTicket(l10n, r));
    } on Object {
      return false;
    }
  }

  Future<void> _pick(String today) async {
    final now = DateTime.parse(today);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(_day ?? today),
      firstDate: now.subtract(const Duration(days: 730)),
      lastDate: now,
    );
    if (picked != null) setState(() => _day = localDayOf(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final today = localDayOf(ref.read(saleClockProvider)());
    final day = _day ?? today;
    final source = ref.watch(localInsightsProvider);
    return Theme(
      data: AppTheme.backoffice(),
      child: ColoredBox(
        color: BoColors.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    key: const Key('insights-day'),
                    onPressed: () => _pick(today),
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(
                      day == today
                          ? l10n.rpToday
                          : '${weekdayName(l10n, day)} ${shortDate(l10n, day)}',
                    ),
                  ),
                  if (day != today) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      key: const Key('insights-today'),
                      onPressed: () => setState(() => _day = null),
                      child: Text(l10n.rpToday),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: widget.production
                  ? ProductionTab(
                      key: ValueKey('lv$day'),
                      date: day,
                      source: source,
                      printList: _print,
                    )
                  : PulseTab(
                      key: ValueKey('lp$day'),
                      date: day,
                      source: source,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
