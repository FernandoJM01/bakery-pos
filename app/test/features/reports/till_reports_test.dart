import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/fake/fake_api_interceptor.dart';
import 'package:bakery_pos/core/api/generated/models/sales_report.dart';
import 'package:bakery_pos/core/api/generated/rest_client.dart';
import 'package:bakery_pos/core/api/generated/models/shift_status.dart';
import 'package:bakery_pos/features/reports/presentation/till_reports_screen.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shifts_admin/shifts_admin_screen_test.dart' as admin;

Map<String, Object?> _row(String label, int qty, int net, {int refund = 0}) => {
  'key': label,
  'label': label,
  'saleCount': 4,
  'quantity': qty,
  'grossCents': net,
  'discountCents': 0,
  'netCents': net,
  'cashCents': net,
  'prepaidCents': 0,
  'refundCents': refund,
  'baseCents': null,
  'taxCents': null,
};

SalesReport _report(
  String group,
  List<Map<String, Object?>> items,
  Map<String, Object?> totals,
) => SalesReport.fromJson({
  'from': '2026-12-29',
  'to': '2026-12-29',
  'groupBy': group,
  'items': items,
  'totals': totals,
});

void main() {
  shiftsTabTests();
  final l10n = lookupAppLocalizations(const Locale('es'));

  test('a shift ends open, balanced, short or over', () {
    expect(shiftOutcome(l10n, ShiftStatus.open, null), 'abierto');
    expect(shiftOutcome(l10n, ShiftStatus.closed, 0), 'cuadró');
    expect(shiftOutcome(l10n, ShiftStatus.closed, -4000), contains('faltó'));
    expect(shiftOutcome(l10n, ShiftStatus.closed, 1000), contains('sobró'));
  });

  test('the day summary prints the totals and what sold most first', () {
    final totals = {
      ..._row('Total', 0, 487000, refund: 3800),
      'saleCount': 212,
    };
    final doc = daySummaryDocument(
      l10n,
      SummaryFigures.fromServer(
        l10n,
        DaySummary(
          totals: _report('day', const [], totals),
          products: _report('product', [
            _row('Cuerno', 52, 49400),
            _row('Concha', 96, 91200),
          ], totals),
          shifts: const [],
        ),
      ),
      period: '29 dic 2026',
      branch: 'Centro',
      printedBy: 'Isac',
      now: DateTime(2026, 12, 29, 17, 41),
    );
    final text = doc.map((l) => '${l.left} ${l.right ?? ''}').toList();
    expect(text, contains(startsWith('VENDIDO')));
    expect(text.firstWhere((t) => t.startsWith('VENDIDO')), contains('4,832'));
    expect(text.firstWhere((t) => t.startsWith('Piezas')), contains('148'));
    final concha = text.indexWhere((t) => t.contains('Concha'));
    final cuerno = text.indexWhere((t) => t.contains('Cuerno'));
    expect(concha, lessThan(cuerno));
    expect(text.any((t) => t.contains('Impreso por Isac')), isTrue);
    // No shifts in the period: no POR TURNO block.
    expect(text.any((t) => t.contains('POR TURNO')), isFalse);
  });
}

void shiftsTabTests() {
  late FakeApiInterceptor fake;

  setUp(() {
    fake = FakeApiInterceptor();
    fake.catalog.shifts.addAll([
      admin.shift(_balancedId, 1, 150000, false),
      admin.shift(_shortId, 2, 140000, true),
    ]);
  });

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1334, 800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          restClientProvider.overrideWithValue(
            RestClient(Dio()..interceptors.add(fake)),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TillShiftsTab(
              range: DateTimeRange(
                start: DateTime(2026, 10, 26),
                end: DateTime(2026, 11, 1),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('Turnos on the tablet: warns, filters and opens the review', (
    t,
  ) async {
    await pump(t);
    expect(find.byKey(const Key('tr-shifts-pending')), findsOneWidget);
    expect(find.byKey(const Key('tr-shift-$_balancedId')), findsOneWidget);
    expect(find.textContaining('faltó'), findsOneWidget);
    expect(find.textContaining('cuadró'), findsOneWidget);

    await t.tap(find.byKey(const Key('tr-shifts-review')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('tr-shift-$_balancedId')), findsNothing);
    expect(find.byKey(const Key('tr-shift-$_shortId')), findsOneWidget);

    await t.tap(find.byKey(const Key('tr-review-$_shortId')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('tu-review-dialog')), findsOneWidget);
  });
}

const _balancedId = '0192e2b0-5a1e-7000-8000-00000000a001';
const _shortId = '0192e2b0-5a1e-7000-8000-00000000a002';
