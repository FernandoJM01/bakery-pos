// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'payment_method.dart';

part 'shift_payment_total.g.dart';

@JsonSerializable()
class ShiftPaymentTotal {
  const ShiftPaymentTotal({
    required this.method,
    required this.saleCount,
    required this.amountCents,
  });

  factory ShiftPaymentTotal.fromJson(Map<String, Object?> json) =>
      _$ShiftPaymentTotalFromJson(json);

  final PaymentMethod method;
  final int saleCount;
  final int amountCents;

  Map<String, Object?> toJson() => _$ShiftPaymentTotalToJson(this);
}
