import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/local_database.dart';
import '../domain/pin_hasher.dart';

/// The roles a Light tablet hands out (M27). Panadero works when
/// Producción is on (Administrar › Negocio).
const localRoles = ['OWNER', 'BRANCH_MANAGER', 'CASHIER', 'BAKER'];

class LocalStaffException implements Exception {
  const LocalStaffException(this.code);

  /// `lastOwner`, `self` or `pinTaken`.
  final String code;
}

/// Staff on a Light tablet (M27): the tablet is the only place they live.
class LocalStaffRepository {
  LocalStaffRepository(this._db, [this._hasher = const PinHasher()]);

  final AppDatabase _db;
  final PinHasher _hasher;

  Future<List<StaffEntry>> all() async {
    final rows = await _db.getAllStaff();
    int rank(String r) {
      final i = localRoles.indexOf(r);
      return i < 0 ? localRoles.length : i;
    }

    return rows..sort((a, b) {
      final c = rank(a.role).compareTo(rank(b.role));
      return c != 0
          ? c
          : a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });
  }

  Future<String> add({
    required String name,
    required String role,
    required String pin,
    DateTime? now,
  }) async {
    final id = const Uuid().v7();
    await _db
        .into(_db.staffEntries)
        .insert(
          StaffEntriesCompanion.insert(
            id: id,
            displayName: name.trim(),
            role: role,
            offlinePinVerifier: await _hasher.hash(pin),
            pinUpdatedAt: (now ?? DateTime.now()).toUtc(),
          ),
        );
    return id;
  }

  Future<void> update(
    String id, {
    required String name,
    required String role,
    String? pin,
    required String byStaffId,
    DateTime? now,
  }) async {
    final current = await _db.getStaffById(id);
    if (current == null) return;
    if (current.role == 'OWNER' && role != 'OWNER') {
      await _keepAnOwner(id);
    }
    await (_db.update(_db.staffEntries)..where((s) => s.id.equals(id))).write(
      StaffEntriesCompanion(
        displayName: Value(name.trim()),
        role: Value(role),
        offlinePinVerifier: pin == null
            ? const Value.absent()
            : Value(await _hasher.hash(pin)),
        pinUpdatedAt: pin == null
            ? const Value.absent()
            : Value((now ?? DateTime.now()).toUtc()),
      ),
    );
    if (pin != null) await _db.resetLockout(id);
  }

  /// Removes someone from the tablet. Their past sales keep their name.
  Future<void> remove(String id, {required String byStaffId}) async {
    if (id == byStaffId) throw const LocalStaffException('self');
    final current = await _db.getStaffById(id);
    if (current == null) return;
    if (current.role == 'OWNER') await _keepAnOwner(id);
    await (_db.delete(_db.staffEntries)..where((s) => s.id.equals(id))).go();
  }

  Future<void> _keepAnOwner(String leaving) async {
    final owners = await (_db.select(
      _db.staffEntries,
    )..where((s) => s.role.equals('OWNER') & s.id.isNotValue(leaving))).get();
    if (owners.isEmpty) throw const LocalStaffException('lastOwner');
  }
}

final localStaffRepositoryProvider = Provider<LocalStaffRepository>(
  (ref) => LocalStaffRepository(ref.watch(tillDatabaseProvider)),
);
