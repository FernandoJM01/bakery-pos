import 'dart:math';

import 'fake_api_interceptor.dart';

/// Two weeks of made-up sales for the demo build (`USE_FAKE_API`), so
/// Ventas has something to show. Tests seed their own sales instead.
extension FakeDemoSales on FakeApiInterceptor {
  void seedDemoSales({DateTime? now}) {
    final today = (now ?? DateTime.now()).toUtc();
    final random = Random(7);
    const menu = [
      ('Concha', 'Vainilla', 1800),
      ('Concha', 'Chocolate', 1800),
      ('Bolillo', 'Pieza', 500),
      ('Cuernito', 'Mantequilla', 2200),
      ('Oreja', 'Pieza', 1600),
      ('Dona', 'Glaseada', 2000),
      ('Pastel', 'Tres leches', 32000),
      ('Café americano', 'Grande', 3500),
    ];
    const cashiers = [
      ('0192e2b0-0030-7000-8000-000000000030', 'Ana Pérez'),
      ('0192e2b0-0031-7000-8000-000000000031', 'Luis Romero'),
      ('0192e2b0-0032-7000-8000-000000000032', 'María José'),
    ];
    final folios = {branchId1: 0, branchId2: 0};
    for (var day = 13; day >= 0; day--) {
      final count = 6 + random.nextInt(6);
      for (var n = 0; n < count; n++) {
        final branch = random.nextInt(3) == 0 ? branchId2 : branchId1;
        final folio = folios[branch] = folios[branch]! + 1;
        final at = DateTime.utc(
          today.year,
          today.month,
          today.day - day,
          13 + random.nextInt(10),
          random.nextInt(60),
        );
        if (at.isAfter(today)) continue;
        final lines = <Map<String, Object?>>[];
        final kinds = 1 + random.nextInt(3);
        for (var i = 0; i < kinds; i++) {
          final (product, variant, price) = menu[random.nextInt(menu.length)];
          final qty = price > 10000 ? 1 : 1 + random.nextInt(4);
          lines.add({
            'lineNo': i + 1,
            'variantId':
                '0192e2b0-0400-7000-8000-${(i + 1).toString().padLeft(12, '0')}',
            'productName': product,
            'variantName': variant,
            'quantity': qty,
            'unitPriceCents': price,
            'grossCents': qty * price,
            'lineDiscountCents': 0,
            'orderDiscountCents': 0,
            'netCents': qty * price,
            'ivaRateId': '0192e2b0-0500-7000-8000-000000000001',
            'ivaBp': 0,
            'iepsRateId': null,
            'iepsBp': 0,
            'baseCents': qty * price,
            'iepsCents': 0,
            'ivaCents': 0,
            'refundedQuantity': 0,
          });
        }
        final total = lines.fold(0, (a, l) => a + (l['netCents'] as int));
        final roll = random.nextInt(20);
        final status = roll == 0
            ? 'VOIDED'
            : roll == 1
            ? 'PARTIALLY_REFUNDED'
            : 'COMPLETED';
        final refunded = status == 'PARTIALLY_REFUNDED'
            ? lines.first['unitPriceCents'] as int
            : status == 'VOIDED'
            ? total
            : 0;
        if (refunded > 0 && status == 'PARTIALLY_REFUNDED') {
          lines.first['refundedQuantity'] = 1;
        }
        final (cashierId, cashierName) = cashiers[random.nextInt(3)];
        final prepaid = random.nextInt(8) == 0;
        final tendered = prepaid ? total : ((total + 9999) ~/ 10000) * 10000;
        final code = branch == branchId1 ? 'SUC1' : 'SUC2';
        catalog.sales.add({
          'id':
              '0192e2b0-5a1e-7000-9000-${(catalog.sales.length + 1).toString().padLeft(12, '0')}',
          'folio': '$code-01-${folio.toString().padLeft(6, '0')}',
          'folioNumber': folio,
          'branchId': branch,
          'deviceId': deviceId,
          'cashierStaffId': cashierId,
          'cashierName': cashierName,
          'occurredAt': at.toIso8601String(),
          'status': status,
          'grossCents': total,
          'discountCents': 0,
          'totalCents': total,
          'refundedCents': refunded,
          'lines': lines,
          'taxes': [
            {'kind': 'IVA', 'rateBp': 0, 'baseCents': total, 'taxCents': 0},
          ],
          'payments': [
            {
              'method': prepaid ? 'PREPAID' : 'CASH',
              'amountCents': total,
              'tenderedCents': tendered,
              'changeCents': tendered - total,
            },
          ],
        });
      }
    }
  }
}
