// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'shift_refund.g.dart';

@JsonSerializable()
class ShiftRefund {
  const ShiftRefund({
    required this.id,
    required this.occurredAt,
    required this.totalCents,
    required this.folio,
  });

  factory ShiftRefund.fromJson(Map<String, Object?> json) =>
      _$ShiftRefundFromJson(json);

  final String id;
  final DateTime occurredAt;
  final int totalCents;
  final String folio;

  Map<String, Object?> toJson() => _$ShiftRefundToJson(this);
}
