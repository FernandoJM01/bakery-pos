// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shift_review.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ShiftReview _$ShiftReviewFromJson(Map<String, dynamic> json) => ShiftReview(
  reason: ShiftReviewReason.fromJson(json['reason'] as String),
  chargeToStaff: json['chargeToStaff'] as bool? ?? false,
  note: json['note'] as String?,
);

Map<String, dynamic> _$ShiftReviewToJson(ShiftReview instance) =>
    <String, dynamic>{
      'reason': _$ShiftReviewReasonEnumMap[instance.reason]!,
      'note': ?instance.note,
      'chargeToStaff': instance.chargeToStaff,
    };

const _$ShiftReviewReasonEnumMap = {
  ShiftReviewReason.countError: 'COUNT_ERROR',
  ShiftReviewReason.wrongChange: 'WRONG_CHANGE',
  ShiftReviewReason.unrecordedWithdrawal: 'UNRECORDED_WITHDRAWAL',
  ShiftReviewReason.other: 'OTHER',
  ShiftReviewReason.$unknown: r'$unknown',
};
