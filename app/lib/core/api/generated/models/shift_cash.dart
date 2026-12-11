// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'shift_cash.g.dart';

/// M24 — how the drawer adds up; for an open shift, what should be in it now
@JsonSerializable()
class ShiftCash {
  const ShiftCash({
    required this.floatCents,
    required this.cashSalesCents,
    required this.cashSaleCount,
    required this.prepaidCents,
    required this.cashInCents,
    required this.cashOutCents,
    required this.cashRefundsCents,
    required this.expectedCents,
  });

  factory ShiftCash.fromJson(Map<String, Object?> json) =>
      _$ShiftCashFromJson(json);

  final int floatCents;
  final int cashSalesCents;
  final int cashSaleCount;
  final int prepaidCents;
  final int cashInCents;
  final int cashOutCents;
  final int cashRefundsCents;
  final int expectedCents;

  Map<String, Object?> toJson() => _$ShiftCashToJson(this);
}
