import 'package:drift/drift.dart';

/// Shifts on this till (M4 brief 4), one row per drawer from float to Z
/// report. `OPEN` while selling, `COUNTED` when a flagged close still needs
/// its note, then `CLOSED`.
class LocalShifts extends Table {
  TextColumn get id => text()();
  TextColumn get status => text()();
  DateTimeColumn get openedAt => dateTime()();
  TextColumn get openedByStaffId => text()();
  TextColumn get openedByName => text()();
  IntColumn get floatCents => integer()();
  IntColumn get zNumber => integer().nullable()();
  DateTimeColumn get closedAt => dateTime().nullable()();
  TextColumn get closedByStaffId => text().nullable()();
  TextColumn get closedByName => text().nullable()();
  IntColumn get expectedCents => integer().nullable()();
  IntColumn get countedCents => integer().nullable()();
  IntColumn get varianceCents => integer().nullable()();
  BoolColumn get flagged => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable()();

  /// The owner's review of a flagged difference (Light).
  DateTimeColumn get reviewedAt => dateTime().nullable()();
  TextColumn get reviewedByName => text().nullable()();

  /// `COUNT_ERROR`, `WRONG_CHANGE`, `UNRECORDED_WITHDRAWAL` or `OTHER`.
  TextColumn get reviewReason => text().nullable()();
  TextColumn get reviewNote => text().nullable()();
  BoolColumn get chargedToStaff =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalCashMovements extends Table {
  TextColumn get id => text()();
  TextColumn get shiftId => text()();

  /// `IN` or `OUT`.
  TextColumn get kind => text()();
  IntColumn get amountCents => integer()();
  TextColumn get reason => text()();
  TextColumn get note => text().nullable()();

  /// Who was paid (M27).
  TextColumn get payee => text().nullable()();
  TextColumn get staffId => text()();
  TextColumn get approverStaffId => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();

  /// Caja sin PIN (30 Dec 2026): a cashier did it without a PIN.
  BoolColumn get noPin => boolean().withDefault(const Constant(false))();

  /// Over the no-PIN limit with no manager there, and why.
  BoolColumn get urgent => boolean().withDefault(const Constant(false))();
  TextColumn get urgentReason => text().nullable()();

  /// The «Comprobante de salida» it printed: `S-<prefix>-000001`.
  TextColumn get slipFolio => text().nullable()();

  /// Light: the owner's review in Administrar › Caja: `REVIEWED` or
  /// `UNAUTHORIZED`, with a note, when and by whom. A connected till is
  /// reviewed in the back office instead.
  TextColumn get reviewOutcome => text().nullable()();
  TextColumn get reviewNote => text().nullable()();
  DateTimeColumn get reviewedAt => dateTime().nullable()();
  TextColumn get reviewedByName => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalCashCounts extends Table {
  TextColumn get shiftId => text()();

  /// `OPEN` or `CLOSE`.
  TextColumn get stage => text()();
  IntColumn get denominationCents => integer()();
  IntColumn get quantity => integer()();

  @override
  Set<Column> get primaryKey => {shiftId, stage, denominationCents};
}
