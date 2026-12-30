import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('Database Migration', () {
    test('upgrades v1 schema to the current version and creates staffLockoutEntries and offlineApprovalEntries tables', () async {
      final sqliteDb = sqlite3.openInMemory();

      // Create v1 tables and set user_version = 1
      sqliteDb.execute('''
        CREATE TABLE staff_entries (
          id TEXT NOT NULL PRIMARY KEY,
          display_name TEXT NOT NULL,
          role TEXT NOT NULL,
          offline_pin_verifier TEXT NOT NULL,
          pin_updated_at INTEGER NOT NULL
        );
        CREATE TABLE role_permissions (
          role TEXT NOT NULL,
          permission_key TEXT NOT NULL,
          PRIMARY KEY (role, permission_key)
        );
        CREATE TABLE session_state_entries (
          key TEXT NOT NULL PRIMARY KEY,
          value TEXT NOT NULL
        );
        PRAGMA user_version = 1;
      ''');

      final userVerBefore = sqliteDb
          .select('PRAGMA user_version;')
          .first
          .values
          .first;
      expect(userVerBefore, 1);

      // Open AppDatabase with the existing connection
      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));

      // Attempting to query/record lockout triggers migration
      final lockout = await appDb.recordFailedPinAttempt(
        'staff-1',
        DateTime.utc(2026, 1, 1),
      );
      expect(lockout, isNull);

      final entry = await appDb.getLockout('staff-1');
      expect(entry, isNotNull);
      expect(entry!.failedAttempts, 1);

      // Verify offline_approval_entries was created
      await appDb.recordOfflineApproval(
        id: 'approval-1',
        approverStaffId: 'staff-1',
        requesterStaffId: 'staff-2',
        action: 'cash.open_drawer_no_sale',
        createdAt: DateTime.utc(2026, 1, 1),
      );
      final approvals = await appDb.getOfflineApprovals();
      expect(approvals.length, 1);
      expect(approvals.first.id, 'approval-1');
      expect(approvals.first.requesterStaffId, 'staff-2');
      expect(approvals.first.syncedAt, isNull);

      final userVerAfter = sqliteDb
          .select('PRAGMA user_version;')
          .first
          .values
          .first;
      expect(userVerAfter, 19);

      await appDb.close();
    });

    test('upgrades v2 schema to the current version and creates offlineApprovalEntries', () async {
      final sqliteDb = sqlite3.openInMemory();

      sqliteDb.execute('''
        CREATE TABLE staff_entries (
          id TEXT NOT NULL PRIMARY KEY,
          display_name TEXT NOT NULL,
          role TEXT NOT NULL,
          offline_pin_verifier TEXT NOT NULL,
          pin_updated_at INTEGER NOT NULL
        );
        CREATE TABLE role_permissions (
          role TEXT NOT NULL,
          permission_key TEXT NOT NULL,
          PRIMARY KEY (role, permission_key)
        );
        CREATE TABLE session_state_entries (
          key TEXT NOT NULL PRIMARY KEY,
          value TEXT NOT NULL
        );
        CREATE TABLE staff_lockout_entries (
          staff_id TEXT NOT NULL PRIMARY KEY,
          failed_attempts INTEGER NOT NULL DEFAULT 0,
          locked_until INTEGER
        );
        PRAGMA user_version = 2;
      ''');

      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      await appDb.recordOfflineApproval(
        id: 'approval-2',
        approverStaffId: 'staff-2',
        requesterStaffId: 'staff-1',
        action: 'cash.open_drawer_no_sale',
        reference: 'drawer-ref',
        createdAt: DateTime.utc(2026, 1, 2),
        syncedAt: DateTime.utc(2026, 1, 3),
      );
      final approvals = await appDb.getOfflineApprovals();
      expect(approvals.length, 1);
      expect(approvals.first.reference, 'drawer-ref');
      expect(approvals.first.requesterStaffId, 'staff-1');
      expect(approvals.first.syncedAt?.toUtc(), DateTime.utc(2026, 1, 3));

      final userVer = sqliteDb
          .select('PRAGMA user_version;')
          .first
          .values
          .first;
      expect(userVer, 19);

      await appDb.close();
    });

    test('upgrades v3 to the current version: adds the catalog, outbox and sale tables and keeps M1 data', () async {
      final sqliteDb = sqlite3.openInMemory();
      sqliteDb.execute('''
        CREATE TABLE staff_entries (
          id TEXT NOT NULL PRIMARY KEY,
          display_name TEXT NOT NULL,
          role TEXT NOT NULL,
          offline_pin_verifier TEXT NOT NULL,
          pin_updated_at INTEGER NOT NULL
        );
        CREATE TABLE role_permissions (
          role TEXT NOT NULL,
          permission_key TEXT NOT NULL,
          PRIMARY KEY (role, permission_key)
        );
        CREATE TABLE session_state_entries (
          key TEXT NOT NULL PRIMARY KEY,
          value TEXT NOT NULL
        );
        CREATE TABLE staff_lockout_entries (
          staff_id TEXT NOT NULL PRIMARY KEY,
          failed_attempts INTEGER NOT NULL DEFAULT 0,
          locked_until INTEGER
        );
        CREATE TABLE offline_approval_entries (
          id TEXT NOT NULL PRIMARY KEY,
          approver_staff_id TEXT NOT NULL,
          requester_staff_id TEXT NOT NULL,
          action TEXT NOT NULL,
          reference TEXT,
          created_at INTEGER NOT NULL,
          synced_at INTEGER
        );
        INSERT INTO session_state_entries VALUES ('settings.appearance', '{}');
        PRAGMA user_version = 3;
      ''');

      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      expect(await appDb.getSessionValue('settings.appearance'), '{}');
      await appDb
          .into(appDb.catalogBranchPrices)
          .insert(
            CatalogBranchPricesCompanion.insert(
              variantId: 'v1',
              priceCents: 1300,
            ),
          );
      expect(await appDb.select(appDb.catalogBranchPrices).get(), hasLength(1));
      for (final table in [
        'catalog_tax_rates',
        'catalog_categories',
        'catalog_products',
        'catalog_variants',
        'sync_state_entries',
        'outbox_entries',
        'local_sales',
        'local_sale_lines',
        'local_sale_discounts',
        'local_held_tickets',
        'local_refunds',
        'local_shifts',
        'local_cash_movements',
        'local_cash_counts',
      ]) {
        expect(
          sqliteDb.select(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
            [table],
          ),
          hasLength(1),
          reason: table,
        );
      }
      expect(sqliteDb.select('PRAGMA user_version;').first.values.first, 19);
      await appDb.close();
    });

    // The catalog tables as step 4 made them.
    const catalogV4 = '''
      CREATE TABLE catalog_products (
        id TEXT NOT NULL PRIMARY KEY,
        category_id TEXT NOT NULL,
        name TEXT NOT NULL,
        unit TEXT NOT NULL,
        photo_id TEXT,
        iva_rate_id TEXT NOT NULL,
        ieps_rate_id TEXT,
        day_old_discount_after_days INTEGER,
        day_old_discount_bp INTEGER,
        day_old_waste_after_days INTEGER,
        sort_order INTEGER NOT NULL,
        is_active INTEGER NOT NULL
      );
      CREATE TABLE sync_state_entries (
        key TEXT NOT NULL PRIMARY KEY,
        int_value INTEGER NOT NULL
      );
    ''';

    const salesV7 =
        '''
      $catalogV4
      CREATE TABLE catalog_variants (
        id TEXT NOT NULL PRIMARY KEY,
        product_id TEXT NOT NULL,
        name TEXT NOT NULL,
        sku TEXT,
        barcode TEXT,
        price_cents INTEGER NOT NULL,
        sort_order INTEGER NOT NULL,
        is_active INTEGER NOT NULL
      );
      CREATE TABLE local_sales (
        id TEXT NOT NULL PRIMARY KEY,
        folio TEXT NOT NULL UNIQUE,
        folio_number INTEGER NOT NULL UNIQUE,
        cashier_staff_id TEXT NOT NULL,
        cashier_name TEXT NOT NULL,
        occurred_at INTEGER NOT NULL,
        gross_cents INTEGER NOT NULL,
        discount_cents INTEGER NOT NULL,
        total_cents INTEGER NOT NULL,
        tendered_cents INTEGER NOT NULL,
        change_cents INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'COMPLETED',
        refunded_cents INTEGER NOT NULL DEFAULT 0,
        voided_lines_json TEXT NOT NULL DEFAULT '[]'
      );
      INSERT INTO local_sales (id, folio, folio_number, cashier_staff_id,
        cashier_name, occurred_at, gross_cents, discount_cents, total_cents,
        tendered_cents, change_cents)
      VALUES ('s1', 'SUC1-01-000001', 1, 'c1', 'Ana', 0, 100, 0, 100, 100, 0);
    ''';

    test('upgrades v7 to the current version and keeps the sales and refunds already stored', () async {
      final sqliteDb = sqlite3.openInMemory();
      sqliteDb.execute('''
        $salesV7
        CREATE TABLE local_refunds (
          id TEXT NOT NULL PRIMARY KEY,
          sale_id TEXT NOT NULL,
          folio TEXT NOT NULL,
          kind TEXT NOT NULL,
          reason TEXT NOT NULL,
          note TEXT,
          staff_id TEXT NOT NULL,
          approver_staff_id TEXT,
          occurred_at INTEGER NOT NULL,
          total_cents INTEGER NOT NULL,
          lines_json TEXT NOT NULL
        );
        INSERT INTO local_refunds (id, sale_id, folio, kind, reason, staff_id,
          occurred_at, total_cents, lines_json)
        VALUES ('r1', 's1', 'SUC1-01-000001', 'REFUND', 'OTHER', 'c1', 0, 100, '[]');
        PRAGMA user_version = 7;
      ''');
      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      final sale = (await appDb.select(appDb.localSales).get()).single;
      expect(sale.folio, 'SUC1-01-000001');
      expect(sale.shiftId, isNull);
      final refund = (await appDb.select(appDb.localRefunds).get()).single;
      expect(refund.shiftId, isNull);
      expect(refund.ratesJson, '[]');
      expect(await appDb.select(appDb.localShifts).get(), isEmpty);
      await appDb.close();
    });

    test('upgrades v6 to the current version: refunds are new, sales gain the shift', () async {
      final sqliteDb = sqlite3.openInMemory();
      sqliteDb.execute('$salesV7 PRAGMA user_version = 6;');
      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      expect(
        (await appDb.select(appDb.localSales).get()).single.shiftId,
        isNull,
      );
      expect(await appDb.select(appDb.localRefunds).get(), isEmpty);
      await appDb.close();
    });

    test('upgrades v11 to v13: catalog rows stay, gain flavor kind and variant photo, the catalog is pulled again, and oven dishes gain notes', () async {
      final sqliteDb = sqlite3.openInMemory();
      sqliteDb.execute('''
        $catalogV4
        CREATE TABLE catalog_variants (
          id TEXT NOT NULL PRIMARY KEY,
          product_id TEXT NOT NULL,
          name TEXT NOT NULL,
          sku TEXT,
          barcode TEXT,
          price_cents INTEGER NOT NULL,
          units_per_tray INTEGER,
          sort_order INTEGER NOT NULL,
          is_active INTEGER NOT NULL
        );
        INSERT INTO catalog_products VALUES ('p1', 'c1', 'Concha', 'PIECE',
          NULL, 'iva', NULL, NULL, NULL, NULL, 0, 1);
        INSERT INTO catalog_variants VALUES ('v1', 'p1', 'Vainilla', NULL,
          NULL, 1200, NULL, 0, 1);
        INSERT INTO sync_state_entries VALUES ('lastCatalogSeq', 42);
        CREATE TABLE local_oven_tickets (
          id TEXT NOT NULL PRIMARY KEY,
          tag TEXT NOT NULL,
          customer_name TEXT NOT NULL,
          phone TEXT,
          description TEXT NOT NULL,
          rule_id TEXT NOT NULL,
          weight_grams INTEGER NOT NULL,
          fee_cents INTEGER NOT NULL,
          requested_at INTEGER NOT NULL,
          status TEXT NOT NULL,
          ready_at INTEGER,
          paid INTEGER NOT NULL
        );
        INSERT INTO local_oven_tickets VALUES ('o1', '7', 'Rosa', NULL,
          'Pavo', 'r1', 3000, 20000, 0, 'RECEIVED', NULL, 0);
        PRAGMA user_version = 11;
      ''');
      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      final product = (await appDb.select(appDb.catalogProducts).get()).single;
      expect(product.name, 'Concha');
      expect(product.optionKind, isNull);
      final variant = (await appDb.select(appDb.catalogVariants).get()).single;
      expect(variant.priceCents, 1200);
      expect(variant.photoId, isNull);
      expect(await appDb.select(appDb.syncStateEntries).get(), isEmpty);
      // v13 (M18): oven dishes keep their rows and gain observations.
      final dish = (await appDb.select(appDb.localOvenTickets).get()).single;
      expect(dish.tag, '7');
      expect(dish.notes, isNull);
      await appDb.close();
    });

    test('upgrades v14 to v15: cash movements keep their rows and gain who '
        'was paid (M27)', () async {
      final sqliteDb = sqlite3.openInMemory();
      sqliteDb.execute('''
        CREATE TABLE local_cash_movements (
          id TEXT NOT NULL PRIMARY KEY,
          shift_id TEXT NOT NULL,
          kind TEXT NOT NULL,
          amount_cents INTEGER NOT NULL,
          reason TEXT NOT NULL,
          note TEXT,
          staff_id TEXT NOT NULL,
          approver_staff_id TEXT,
          occurred_at INTEGER NOT NULL
        );
        INSERT INTO local_cash_movements VALUES ('m1', 's1', 'OUT', 5000,
          'SUPPLIER_PAYMENT', NULL, 'st1', NULL, 0);
        PRAGMA user_version = 14;
      ''');
      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      final m = (await appDb.select(appDb.localCashMovements).get()).single;
      expect(m.amountCents, 5000);
      expect(m.payee, isNull);
      expect(sqliteDb.select('PRAGMA user_version;').first.values.first, 19);
      await appDb.close();
    });

    test('upgrades v15 to v16: shifts keep their rows and gain the owner '
        'review (Light)', () async {
      final sqliteDb = sqlite3.openInMemory();
      sqliteDb.execute('''
        CREATE TABLE local_shifts (
          id TEXT NOT NULL PRIMARY KEY,
          status TEXT NOT NULL,
          opened_at INTEGER NOT NULL,
          opened_by_staff_id TEXT NOT NULL,
          opened_by_name TEXT NOT NULL,
          float_cents INTEGER NOT NULL,
          z_number INTEGER,
          closed_at INTEGER,
          closed_by_staff_id TEXT,
          closed_by_name TEXT,
          expected_cents INTEGER,
          counted_cents INTEGER,
          variance_cents INTEGER,
          flagged INTEGER NOT NULL DEFAULT 0,
          note TEXT
        );
        INSERT INTO local_shifts VALUES ('s1', 'CLOSED', 0, 'st1', 'Ana',
          50000, 1, 0, 'st1', 'Ana', 150000, 146000, -4000, 1, 'cambio');
        PRAGMA user_version = 15;
      ''');
      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      final s = (await appDb.select(appDb.localShifts).get()).single;
      expect(s.varianceCents, -4000);
      expect(s.reviewedAt, isNull);
      expect(s.chargedToStaff, isFalse);
      expect(sqliteDb.select('PRAGMA user_version;').first.values.first, 19);
      await appDb.close();
    });

    test('upgrades v16: order tickets stay, customers and orders '
        'are kept on the tablet for Pedidos offline (M33)', () async {
      final sqliteDb = sqlite3.openInMemory();
      sqliteDb.execute('''
        CREATE TABLE local_order_tickets (
          id TEXT NOT NULL PRIMARY KEY,
          order_id TEXT NOT NULL,
          customer_id TEXT NOT NULL,
          customer_name TEXT NOT NULL,
          customer_phone TEXT,
          balance_cents INTEGER NOT NULL,
          due_date TEXT NOT NULL,
          pickup_time TEXT NOT NULL,
          status TEXT NOT NULL,
          total_cents INTEGER NOT NULL,
          lines_json TEXT NOT NULL
        );
        INSERT INTO local_order_tickets VALUES ('t1', 'o1', 'c1', 'Rosa',
          NULL, 0, '2026-12-30', '08:00', 'PENDING', 4500, '[]');
        PRAGMA user_version = 16;
      ''');
      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      expect(
        (await appDb.select(appDb.localOrderTickets).get()).single.id,
        't1',
      );
      expect(await appDb.select(appDb.localCustomers).get(), isEmpty);
      expect(await appDb.select(appDb.localOrders).get(), isEmpty);
      expect(sqliteDb.select('PRAGMA user_version;').first.values.first, 19);
      await appDb.close();
    });

    test('upgrades v16: products gain the pan frío bag size and the '
        'catalog is pulled again', () async {
      final sqliteDb = sqlite3.openInMemory();
      sqliteDb.execute('''
        CREATE TABLE catalog_products (
          id TEXT NOT NULL PRIMARY KEY,
          category_id TEXT NOT NULL,
          name TEXT NOT NULL,
          unit TEXT NOT NULL,
          photo_id TEXT,
          option_kind TEXT,
          production_units_json TEXT,
          iva_rate_id TEXT NOT NULL,
          ieps_rate_id TEXT,
          day_old_discount_after_days INTEGER,
          day_old_discount_bp INTEGER,
          day_old_waste_after_days INTEGER,
          sort_order INTEGER NOT NULL,
          is_active INTEGER NOT NULL
        );
        CREATE TABLE sync_state_entries (
          "key" TEXT NOT NULL PRIMARY KEY,
          int_value INTEGER NOT NULL
        );
        INSERT INTO catalog_products (id, category_id, name, unit,
          iva_rate_id, sort_order, is_active)
          VALUES ('p1', 'c1', 'Concha', 'PIECE', 'iva', 0, 1);
        INSERT INTO sync_state_entries VALUES ('lastCatalogSeq', 42);
        PRAGMA user_version = 16;
      ''');
      final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
      final p = (await appDb.select(appDb.catalogProducts).get()).single;
      expect(p.packSize, isNull);
      expect(
        sqliteDb.select(
          "SELECT * FROM sync_state_entries WHERE key = 'lastCatalogSeq'",
        ),
        isEmpty,
      );
      expect(sqliteDb.select('PRAGMA user_version;').first.values.first, 19);
      await appDb.close();
    });

    test(
      'upgrades v16 and v17: cash movements keep their rows and gain the '
      'no-PIN columns (Caja sin PIN); a v17 that already has some is fine',
      () async {
        for (final (version, extra) in [
          (16, ''),
          (17, ', no_pin INTEGER NOT NULL DEFAULT 0'),
        ]) {
          final sqliteDb = sqlite3.openInMemory();
          sqliteDb.execute('''
          CREATE TABLE local_cash_movements (
            id TEXT NOT NULL PRIMARY KEY,
            shift_id TEXT NOT NULL,
            kind TEXT NOT NULL,
            amount_cents INTEGER NOT NULL,
            reason TEXT NOT NULL,
            note TEXT,
            payee TEXT,
            staff_id TEXT NOT NULL,
            approver_staff_id TEXT,
            occurred_at INTEGER NOT NULL$extra
          );
          INSERT INTO local_cash_movements (id, shift_id, kind, amount_cents,
            reason, note, payee, staff_id, approver_staff_id, occurred_at)
            VALUES ('m1', 's1', 'OUT', 5000, 'PURCHASE', 'Gas', 'Beto',
            'st1', 'st2', 0);
          PRAGMA user_version = $version;
        ''');
          final appDb = AppDatabase(NativeDatabase.opened(sqliteDb));
          final m = (await appDb.select(appDb.localCashMovements).get()).single;
          expect(m.payee, 'Beto');
          expect(m.noPin, isFalse);
          expect(m.urgent, isFalse);
          expect(m.slipFolio, isNull);
          expect(m.reviewOutcome, isNull);
          expect(
            sqliteDb.select('PRAGMA user_version;').first.values.first,
            19,
          );
          await appDb.close();
        }
      },
    );
  });
}
