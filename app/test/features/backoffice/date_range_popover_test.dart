import 'package:bakery_pos/core/theme/app_theme.dart';
import 'package:bakery_pos/features/backoffice/common/date_range_popover.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 8);
  DateTimeRange? picked;

  Future<void> pump(WidgetTester t, Size size) async {
    picked = null;
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.backoffice(),
        locale: const Locale('es', 'MX'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: BoDateRangeButton(
                key: const Key('btn'),
                label: 'Fechas',
                range: null,
                firstDate: DateTime(2024),
                lastDate: today,
                today: today,
                onPicked: (r) => picked = r,
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('btn')));
    await t.pumpAndSettle();
  }

  testWidgets('desktop: panel opens under the button, not full screen', (
    t,
  ) async {
    await pump(t, const Size(1280, 900));
    final panel = t.getRect(find.byKey(const Key('range-panel')));
    final button = t.getRect(find.byKey(const Key('btn')));
    expect(panel.width, lessThan(800));
    expect(panel.top, greaterThan(button.bottom));
    expect(panel.left, closeTo(button.left, 1));
    // Two months: November and December 2026.
    expect(find.byKey(const Key('range-day-2026-11-15')), findsOneWidget);
    expect(find.byKey(const Key('range-day-2026-12-08')), findsOneWidget);
  });

  testWidgets('a quick range fills the summary and Aplicar returns it', (
    t,
  ) async {
    await pump(t, const Size(1280, 900));
    await t.tap(find.text('Últimos 7 días'));
    await t.pump();
    expect(find.textContaining('7 días'), findsWidgets);
    await t.tap(find.byKey(const Key('range-apply')));
    await t.pumpAndSettle();
    expect(picked, DateTimeRange(start: DateTime(2026, 12, 2), end: today));
    expect(find.byKey(const Key('range-panel')), findsNothing);
  });

  testWidgets('two taps pick a custom range; future days are disabled', (
    t,
  ) async {
    await pump(t, const Size(1280, 900));
    expect(
      t.widget<FilledButton>(find.byKey(const Key('range-apply'))).onPressed,
      isNull,
    );
    await t.tap(find.byKey(const Key('range-day-2026-11-20')));
    await t.tap(find.byKey(const Key('range-day-2026-12-03')));
    await t.pump();
    await t.tap(find.byKey(const Key('range-day-2026-12-20')));
    await t.pump();
    await t.tap(find.byKey(const Key('range-apply')));
    await t.pumpAndSettle();
    expect(
      picked,
      DateTimeRange(start: DateTime(2026, 11, 20), end: DateTime(2026, 12, 3)),
    );
  });

  testWidgets('Cancelar closes without a change', (t) async {
    await pump(t, const Size(1280, 900));
    await t.tap(find.text('Ayer'));
    await t.tap(find.byKey(const Key('range-cancel')));
    await t.pumpAndSettle();
    expect(picked, isNull);
  });

  testWidgets('narrow screens get one month, centered', (t) async {
    await pump(t, const Size(400, 800));
    final panel = t.getRect(find.byKey(const Key('range-panel')));
    expect(panel.width, lessThanOrEqualTo(340));
    expect(panel.center.dx, closeTo(200, 1));
    expect(find.byKey(const Key('range-day-2026-11-15')), findsNothing);
    expect(t.takeException(), isNull);
  });
}
