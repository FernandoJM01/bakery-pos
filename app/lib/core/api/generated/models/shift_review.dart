// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'shift_review_reason.dart';

part 'shift_review.g.dart';

@JsonSerializable()
class ShiftReview {
  const ShiftReview({
    required this.reason,
    this.chargeToStaff = false,
    this.note,
  });

  factory ShiftReview.fromJson(Map<String, Object?> json) =>
      _$ShiftReviewFromJson(json);

  final ShiftReviewReason reason;

  /// Required when the difference is over the tolerance
  final String? note;

  /// The difference is charged to the cashier
  final bool chargeToStaff;

  Map<String, Object?> toJson() => _$ShiftReviewToJson(this);
}
