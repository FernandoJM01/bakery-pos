import 'dart:io';

import 'package:bakery_pos/core/edition/edition.dart';
import 'package:bakery_pos/core/storage/local_database.dart';
import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/auth/domain/offline_pin_verifier.dart';
import 'package:bakery_pos/features/printing/domain/business_info.dart';
import 'package:bakery_pos/features/sale/data/sale_repository.dart';
import 'package:bakery_pos/features/standalone/data/local_backup_service.dart';
import 'package:bakery_pos/features/standalone/data/standalone_setup.dart';
import 'package:bakery_pos/features/standalone/domain/pin_hasher.dart';
import 'package:bakery_pos/features/standalone/domain/role_permissions.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/memory_secure_storage.dart';

void main() {
  test('M27: a PIN hashed on the tablet passes the offline verifier', () async {
    final v = await const PinHasher().hash('4821');
    expect(v, startsWith(r'$argon2id$v=19$m=65536,t=3,p=1$'));
    expect(await const OfflinePinVerifier().verify('4821', v), isTrue);
    expect(await const OfflinePinVerifier().verify('4822', v), isFalse);
  });

  test('M27: PINs are 4 to 6 digits', () {
    expect(validPin('123'), isFalse);
    expect(validPin('1234'), isTrue);
    expect(validPin('123456'), isTrue);
    expect(validPin('1234567'), isFalse);
    expect(validPin('12a4'), isFalse);
  });

  test('M27: the role permissions match the server', () {
    final ts = File('../server/src/common/permissions.ts').readAsStringSync();
    final block = ts.substring(ts.indexOf('export const ROLE_PERMISSIONS'));
    List<String> keysOf(String role) {
      final start = block.indexOf('$role:');
      final open = block.indexOf('[', start);
      final close = block.indexOf(']', open);
      return RegExp(r"'([a-z_.]+)'")
          .allMatches(block.substring(open, close))
          .map((m) => m.group(1)!)
          .toList();
    }

    final all = RegExp(r"'([a-z_.]+)'")
        .allMatches(
          ts.substring(
            ts.indexOf('PERMISSION_KEYS = ['),
            ts.indexOf('] as const'),
          ),
        )
        .map((m) => m.group(1)!)
        .toList();
    expect(rolePermissions['OWNER'], all);
    for (final role in ['BRANCH_MANAGER', 'CASHIER', 'BAKER']) {
      expect(rolePermissions[role], keysOf(role), reason: role);
    }
  });

  test('M27: in Light no request leaves the tablet', () async {
    final dio = Dio()..interceptors.add(StandaloneInterceptor());
    await expectLater(
      dio.get<void>('http://example.invalid/v1/health'),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.connectionError,
        ),
      ),
    );
  });

  test(
    'M27: setup creates the owner, roles, taxes, folio and business',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final mem = MemorySecureStorage();
      final storage = SecureStorageService(mem);
      await StandaloneSetup(db, storage).run(
        business: const BusinessInfo(
          tradeName: 'Panadería La Espiga',
          legalName: '',
          rfc: '',
          branchAddress: 'Calle 5',
          branchPhone: '',
          footer: 'Gracias',
        ),
        branchName: 'Centro',
        ownerName: ' Rosa ',
        pin: '4821',
      );
      final staff = await db.getAllStaff();
      expect(staff.single.displayName, 'Rosa');
      expect(staff.single.role, 'OWNER');
      expect(
        await const OfflinePinVerifier().verify(
          '4821',
          staff.single.offlinePinVerifier,
        ),
        isTrue,
      );
      expect(await db.getPermissionsForRole('OWNER'), contains('staff.manage'));
      expect(
        await db.getPermissionsForRole('CASHIER'),
        isNot(contains('staff.manage')),
      );
      final taxes = await db.select(db.catalogTaxRates).get();
      expect(
        taxes.map((t) => t.id),
        containsAll(['iva-0', 'iva-16', 'ieps-8']),
      );
      expect(await db.getSessionValue(folioPrefixKey), standaloneFolioPrefix);
      expect(
        BusinessInfo.decode(await db.getSessionValue(businessInfoKey))!
            .tradeName,
        'Panadería La Espiga',
      );
      expect(await storage.getDeviceToken(), 'standalone');
      expect(await storage.getEnrolledBranchName(), 'Centro');
      expect(Edition.parse(await storage.getEdition()), Edition.standalone);
    },
  );

  test('M27: a backup restores on a clean tablet, and only with its '
      'password', () async {
    final a = AppDatabase(NativeDatabase.memory());
    addTearDown(a.close);
    final storageA = SecureStorageService(MemorySecureStorage());
    await StandaloneSetup(a, storageA).run(
      business: BusinessInfo.demo,
      branchName: 'Centro',
      ownerName: 'Rosa',
      pin: '4821',
    );
    await a.setSessionValue('probe', 'kept');
    final tmp = Directory.systemTemp.createTempSync('bk');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final bytes = await LocalBackupService(
      a,
      storageA,
      temp: tmp,
    ).export('secreto1');
    expect(bytes.length, greaterThan(1000));
    // Encrypted: the file does not start with the plain SQLite header.
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(await a.getSessionValue(lastBackupKey), isNotNull);

    final b = AppDatabase(NativeDatabase.memory());
    addTearDown(b.close);
    final memB = MemorySecureStorage();
    final storageB = SecureStorageService(memB);
    final service = LocalBackupService(b, storageB, temp: tmp);
    await expectLater(
      service.restore(bytes, 'otra-clave'),
      throwsA(isA<BackupException>()),
    );
    expect(await b.getAllStaff(), isEmpty);

    await service.restore(bytes, 'secreto1');
    expect((await b.getAllStaff()).single.displayName, 'Rosa');
    expect(await b.getSessionValue('probe'), 'kept');
    expect(await storageB.getEnrolledBranchName(), 'Centro');
    expect(await storageB.getDeviceToken(), 'standalone');
    expect(Edition.parse(await storageB.getEdition()), Edition.standalone);
  });
}
