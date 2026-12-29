import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/cash/data/shift_repository.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:bakery_pos/features/standalone/presentation/local_reports_tab.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sale/sale_test_data.dart';

void main() {
  late AppDatabase db;
  final now = DateTime.utc(2026, 11, 2, 15);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedTill(db);
    await db.delete(db.localShifts).go();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await t.pump();
    }
  }

  testWidgets('Light Reportes: Caja ahora, and the owner reviews a flagged '
      'difference on the tablet', (t) async {
    late String flaggedId;
    await t.runAsync(() async {
      final shifts = ShiftRepository(db);
      await shifts.open(staff: cashier, count: const {50000: 2}, now: now);
      final counted = await shifts.confirmCount(
        shift: (await shifts.current())!,
        staff: cashier,
        count: const {50000: 1},
        now: now,
      );
      flaggedId = counted.id;
      await shifts.finishClose(counted.id, 'Faltante');
      await shifts.open(
        staff: cashier,
        count: const {50000: 1},
        now: now.add(const Duration(minutes: 5)),
      );
    });
    t.view.physicalSize = const Size(1334, 1000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tillDatabaseProvider.overrideWithValue(db),
          saleClockProvider.overrideWithValue(
            () => DateTime.utc(2026, 11, 2, 15, 30),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: LocalReportsTab()),
        ),
      ),
    );
    await settle(t);

    expect(find.byKey(const Key('report-cash-now')), findsOneWidget);
    expect(find.text(r'$500.00'), findsWidgets);
    expect(find.byKey(const Key('report-print')), findsOneWidget);

    final review = find.byKey(Key('report-review-$flaggedId'));
    await t.ensureVisible(review);
    await t.pump();
    await t.tap(review);
    await settle(t);
    expect(find.byKey(const Key('tu-review-dialog')), findsOneWidget);
    await t.enterText(find.byKey(const Key('tu-review-note')), 'Contó mal');
    await t.tap(find.byKey(const Key('tu-review-save')));
    await settle(t);

    expect(find.byKey(const Key('tu-review-dialog')), findsNothing);
    expect(find.byKey(Key('report-review-$flaggedId')), findsNothing);
    expect(find.textContaining('Revisado por'), findsOneWidget);
    final s = await t.runAsync(
      () => (db.select(
        db.localShifts,
      )..where((x) => x.id.equals(flaggedId))).getSingle(),
    );
    expect(s!.reviewNote, 'Contó mal');
    expect(s.reviewReason, 'COUNT_ERROR');

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
