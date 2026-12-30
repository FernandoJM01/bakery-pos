import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/edition/edition.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/storage/secure_storage.dart';
import '../../printing/domain/business_info.dart';
import '../../sale/data/sale_repository.dart';
import '../domain/pin_hasher.dart';
import 'local_backup_service.dart';
import '../domain/role_permissions.dart';

/// Light folios: the server gives each till its own prefix; one tablet
/// alone uses this one (M27).
const standaloneFolioPrefix = 'T1';

/// The tax rates a Light tablet starts with, as the server seeds them.
const standaloneTaxRates = [
  ('iva-0', 'IVA', 'IVA 0%', 0),
  ('iva-16', 'IVA', 'IVA 16%', 1600),
  ('ieps-8', 'IEPS', 'IEPS 8%', 800),
];

/// Sets up a tablet for the Light edition: business, owner with PIN, role
/// permissions, tax rates, folio prefix, and the edition itself (M27).
class StandaloneSetup {
  StandaloneSetup(this._db, this._storage, [this._hasher = const PinHasher()]);

  final AppDatabase _db;
  final SecureStorageService _storage;
  final PinHasher _hasher;

  Future<void> run({
    required BusinessInfo business,
    required String branchName,
    required String ownerName,
    required String pin,
    DateTime? now,
  }) async {
    const uuid = Uuid();
    final at = (now ?? DateTime.now()).toUtc();
    final verifier = await _hasher.hash(pin);
    await _db.replaceStaffBundle(
      staff: [
        StaffEntriesCompanion.insert(
          id: uuid.v7(),
          displayName: ownerName.trim(),
          role: 'OWNER',
          offlinePinVerifier: verifier,
          pinUpdatedAt: at,
        ),
      ],
      permissions: lightRolePermissions(EditionCapabilities.standalone),
    );
    await _db.batch((b) {
      for (final (id, kind, name, bp) in standaloneTaxRates) {
        b.insert(
          _db.catalogTaxRates,
          CatalogTaxRatesCompanion.insert(
            id: id,
            kind: kind,
            name: name,
            rateBp: bp,
            isActive: true,
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
    await _db.setSessionValue(folioPrefixKey, standaloneFolioPrefix);
    await _db.setSessionValue(businessInfoKey, jsonEncode(business.toJson()));
    final device = jsonEncode({
      'id': uuid.v7(),
      'name': 'Tableta',
      'folioPrefix': standaloneFolioPrefix,
    });
    final branch = jsonEncode({'id': uuid.v7(), 'name': branchName.trim()});
    // Kept in the database too, so a backup brings them back.
    await _db.setSessionValue(standaloneDeviceKey, device);
    await _db.setSessionValue(standaloneBranchKey, branch);
    await _storage.saveEnrolledDevice(
      // Not a server token: it only tells the router this tablet is set up.
      deviceToken: 'standalone',
      deviceJson: device,
      branchJson: branch,
      branchName: branchName.trim(),
    );
    await _storage.saveEdition(Edition.standalone.name);
  }
}

/// Every role's permissions on a Light tablet with [caps] (M27).
List<RolePermissionsCompanion> lightRolePermissions(EditionCapabilities caps) =>
    [
      for (final e in rolePermissions.entries)
        for (final p in caps.grantable(e.value))
          RolePermissionsCompanion.insert(role: e.key, permissionKey: p),
    ];

/// Rewrites the roles after a Light feature is turned on or off.
Future<void> applyLightRoles(AppDatabase db, EditionCapabilities caps) =>
    db.transaction(() async {
      await db.delete(db.rolePermissions).go();
      await db.batch(
        (b) => b.insertAll(db.rolePermissions, lightRolePermissions(caps)),
      );
    });

final standaloneSetupProvider = Provider<StandaloneSetup>(
  (ref) => StandaloneSetup(
    ref.watch(tillDatabaseProvider),
    ref.watch(secureStorageProvider),
  ),
);
