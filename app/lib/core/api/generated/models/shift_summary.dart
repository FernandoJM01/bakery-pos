// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'any_cents.dart';
import 'shift_review_reason.dart';
import 'shift_status.dart';

part 'shift_summary.g.dart';

@JsonSerializable()
class ShiftSummary {
  const ShiftSummary({
    required this.id,
    required this.branchId,
    required this.deviceId,
    required this.status,
    required this.openedAt,
    required this.openedByStaffId,
    required this.openedByName,
    required this.floatCents,
    required this.flagged,
    required this.branchName,
    required this.deviceName,
    required this.saleCount,
    required this.salesCents,
    required this.toleranceCents,
    required this.needsReview,
    required this.chargedToStaff,
    this.zNumber,
    this.zLabel,
    this.closedAt,
    this.closedByStaffId,
    this.closedByName,
    this.expectedCents,
    this.countedCents,
    this.varianceCents,
    this.tillNumber,
    this.reviewedAt,
    this.reviewedByName,
    this.reviewReason,
  });

  factory ShiftSummary.fromJson(Map<String, Object?> json) =>
      _$ShiftSummaryFromJson(json);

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

  Map<String, Object?> toJson() => _$ShiftSummaryToJson(this);
}
