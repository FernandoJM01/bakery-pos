import 'package:bakery_pos/features/sales_history/presentation/date_range_dialog.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Saturday 12 Dec 2026.
  final today = DateTime(2026, 12, 12);

  group('RangePreset', () {
    DateTimeRange r(RangePreset p) => p.of(today);

    test('days and weeks end today or before', () {
      expect(r(RangePreset.today).start, today);
      expect(r(RangePreset.yesterday).end, DateTime(2026, 12, 11));
      expect(r(RangePreset.last7).start, DateTime(2026, 12, 6));
      expect(daysIn(r(RangePreset.last7)), 7);
      expect(r(RangePreset.thisWeek).start, DateTime(2026, 12, 7));
      expect(r(RangePreset.lastWeek).start, DateTime(2026, 11, 30));
      expect(r(RangePreset.lastWeek).end, DateTime(2026, 12, 6));
      expect(daysIn(r(RangePreset.last30)), 30);
    });

    test('months, across the year too', () {
      expect(r(RangePreset.thisMonth).start, DateTime(2026, 12, 1));
      expect(r(RangePreset.lastMonth).start, DateTime(2026, 11, 1));
      expect(r(RangePreset.lastMonth).end, DateTime(2026, 11, 30));
      final jan = RangePreset.lastMonth.of(DateTime(2027, 1, 5));
      expect(jan.start, DateTime(2026, 12, 1));
      expect(jan.end, DateTime(2026, 12, 31));
    });
  });

  group('SalesRangeDialog', () {
    Future<DateTimeRange?> open(
      WidgetTester t,
      Future<void> Function() act,
    ) async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      DateTimeRange? result;
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => result = await showSalesRangeDialog(
                  context,
                  today: today,
                  first: DateTime(2025, 1),
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await act();
      return result;
    }

    testWidgets('tapping a start and an end day gives that range', (t) async {
      final got = await open(t, () async {
        await t.tap(find.byKey(const Key('range-day-2026-11-28')));
        await t.pump();
        await t.tap(find.byKey(const Key('range-day-2026-12-3')));
        await t.pump();
        expect(find.text('Ver 6 días'), findsOneWidget);
        await t.tap(find.byKey(const Key('range-apply')));
        await t.pumpAndSettle();
      });
      expect(got!.start, DateTime(2026, 11, 28));
      expect(got.end, DateTime(2026, 12, 3));
    });

    testWidgets('a day before the start moves the start', (t) async {
      final got = await open(t, () async {
        await t.tap(find.byKey(const Key('range-day-2026-12-5')));
        await t.tap(find.byKey(const Key('range-day-2026-12-2')));
        await t.pump();
        await t.tap(find.byKey(const Key('range-apply')));
        await t.pumpAndSettle();
      });
      expect(got!.start, DateTime(2026, 12, 2));
      expect(got.end, DateTime(2026, 12, 2));
    });

    testWidgets('future days do nothing; a preset fills both ends', (t) async {
      final got = await open(t, () async {
        expect(find.byKey(const Key('range-next')), findsOneWidget);
        await t.tap(find.byKey(const Key('range-day-2026-12-20')));
        await t.pump();
        expect(find.text('Elige un día'), findsOneWidget);
        await t.tap(find.byKey(const Key('range-preset-lastMonth')));
        await t.pump();
        expect(find.text('Ver 30 días'), findsOneWidget);
        await t.tap(find.byKey(const Key('range-apply')));
        await t.pumpAndSettle();
      });
      expect(got!.start, DateTime(2026, 11, 1));
      expect(got.end, DateTime(2026, 11, 30));
    });

    testWidgets('the earlier months can be reached', (t) async {
      await open(t, () async {
        expect(find.byKey(const Key('range-day-2026-10-15')), findsNothing);
        await t.tap(find.byKey(const Key('range-prev')));
        await t.pump();
        expect(find.byKey(const Key('range-day-2026-10-15')), findsOneWidget);
      });
    });
  });
}
