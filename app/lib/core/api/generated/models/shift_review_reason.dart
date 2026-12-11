// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

@JsonEnum()
enum ShiftReviewReason {
  @JsonValue('COUNT_ERROR')
  countError('COUNT_ERROR'),
  @JsonValue('WRONG_CHANGE')
  wrongChange('WRONG_CHANGE'),
  @JsonValue('UNRECORDED_WITHDRAWAL')
  unrecordedWithdrawal('UNRECORDED_WITHDRAWAL'),
  @JsonValue('OTHER')
  other('OTHER'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const ShiftReviewReason(this.json);

  factory ShiftReviewReason.fromJson(String json) =>
      values.firstWhere((e) => e.json == json, orElse: () => $unknown);

  final String? json;

  @override
  String toString() => json?.toString() ?? super.toString();

  /// Returns all defined enum values excluding the $unknown value.
  static List<ShiftReviewReason> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
