import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/features/cash/data/shift_repository.dart';
import 'package:bakery_pos/features/sale/data/sale_repository.dart';
import 'package:bakery_pos/features/sale/domain/ticket.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sale/sale_test_data.dart';

void main() {
  late AppDatabase db;
  late ShiftRepository shifts;
  late SaleRepository sales;
  final now = DateTime.utc(2026, 11, 2, 15);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedTill(db);
    await db.delete(db.localShifts).go();
    shifts = ShiftRepository(db);
    sales = SaleRepository(db);
  });
  tearDown(() => db.close());

  test('Light: Caja ahora shows what the open drawer should hold, and the '
      'owner reviews a flagged difference', () async {
    expect(await shifts.cashNow(), isNull);
    await shifts.open(staff: cashier, count: const {50000: 2}, now: now);
    final receipt = await sales.completeSale(
      ticket: Ticket(lines: [TicketLine(item: pastel, quantity: 2)]),
      cashier: cashier,
      tenderedCents: 100000,
      now: now,
    );
    final total = receipt.totals.totalCents;
    final cash = (await shifts.cashNow())!;
    expect(cash.saleCount, 1);
    expect(cash.salesCents, total);
    expect(cash.expectedCents, 100000 + total);

    final counted = await shifts.confirmCount(
      shift: (await shifts.current())!,
      staff: cashier,
      count: const {50000: 1},
      now: now,
    );
    expect(counted.flagged, isTrue);
    await shifts.finishClose(counted.id, 'Faltante');
    expect(await shifts.cashNow(), isNull);

    await shifts.review(
      counted.id,
      reason: 'WRONG_CHANGE',
      note: 'Dio cambio de más',
      chargeToStaff: true,
      reviewerName: 'Isac',
      now: now,
    );
    final reviewed = (await shifts.closed()).single;
    expect(reviewed.reviewedByName, 'Isac');
    expect(reviewed.reviewReason, 'WRONG_CHANGE');
    expect(reviewed.reviewNote, 'Dio cambio de más');
    expect(reviewed.chargedToStaff, isTrue);
    expect(reviewed.reviewedAt, isNotNull);
  });
}
