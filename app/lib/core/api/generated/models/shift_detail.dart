// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'any_cents.dart';
import 'cash_count.dart';
import 'cash_movement.dart';
import 'shift_cash.dart';
import 'shift_note.dart';
import 'shift_payment_total.dart';
import 'shift_prepayment.dart';
import 'shift_refund.dart';
import 'shift_review_reason.dart';
import 'shift_status.dart';
import 'z_report.dart';

part 'shift_detail.g.dart';

@JsonSerializable()
class ShiftDetail {
  const ShiftDetail({
    required this.refunds,
    required this.branchId,
    required this.deviceId,
    required this.status,
    required this.openedAt,
    required this.openedByStaffId,
    required this.openedByName,
    required this.floatCents,
    required this.id,
    required this.flagged,
    required this.branchName,
    required this.deviceName,
    required this.saleCount,
    required this.salesCents,
    required this.toleranceCents,
    required this.chargedToStaff,
    required this.openCount,
    required this.prepayments,
    required this.payments,
    required this.needsReview,
    required this.movements,
    required this.notes,
    required this.cash,
    this.expectedCents,
    this.reviewedAt,
    this.zReport,
    this.reviewReason,
    this.varianceCents,
    this.countedCents,
    this.closedByName,
    this.firstFolio,
    this.lastFolio,
    this.reviewedByName,
    this.closedByStaffId,
    this.closedAt,
    this.closeCount,
    this.zLabel,
    this.zNumber,
    this.tillNumber,
  });

  factory ShiftDetail.fromJson(Map<String, Object?> json) =>
      _$ShiftDetailFromJson(json);

  final String id;
  final String branchId;
  final String deviceId;
  final ShiftStatus status;
  final int? zNumber;
  final String? zLabel;
  final DateTime openedAt;
  final String openedByStaffId;
  final String openedByName;
  final DateTime? closedAt;
  final String? closedByStaffId;
  final String? closedByName;
  final AnyCents floatCents;
  final int? expectedCents;
  final int? countedCents;
  final int? varianceCents;
  final bool flagged;

  /// M24
  final String branchName;
  final String deviceName;
  final int? tillNumber;

  /// Sales in the shift
  final int saleCount;

  /// What those sales added up to
  final int salesCents;

  /// A difference above this is flagged
  final int toleranceCents;

  /// Flagged and not reviewed yet
  final bool needsReview;
  final DateTime? reviewedAt;
  final String? reviewedByName;
  final ShiftReviewReason? reviewReason;
  final bool chargedToStaff;
  final ShiftCash cash;

  /// M24 — sales by payment method
  final List<ShiftPaymentTotal> payments;
  final String? firstFolio;
  final String? lastFolio;
  final List<ShiftRefund> refunds;
  final List<ShiftPrepayment> prepayments;
  final CashCount openCount;
  final CashCount? closeCount;
  final List<CashMovement> movements;
  final List<ShiftNote> notes;
  final ZReport? zReport;

  Map<String, Object?> toJson() => _$ShiftDetailToJson(this);
}
