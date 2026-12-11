// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'shift_prepayment.g.dart';

@JsonSerializable()
class ShiftPrepayment {
  const ShiftPrepayment({
    required this.occurredAt,
    required this.amountCents,
    required this.customerName,
  });

  factory ShiftPrepayment.fromJson(Map<String, Object?> json) =>
      _$ShiftPrepaymentFromJson(json);

  final DateTime occurredAt;
  final int amountCents;
  final String customerName;

  Map<String, Object?> toJson() => _$ShiftPrepaymentToJson(this);
}
