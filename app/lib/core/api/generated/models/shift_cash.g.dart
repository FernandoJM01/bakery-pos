// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shift_cash.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ShiftCash _$ShiftCashFromJson(Map<String, dynamic> json) => ShiftCash(
  floatCents: (json['floatCents'] as num).toInt(),
  cashSalesCents: (json['cashSalesCents'] as num).toInt(),
  cashSaleCount: (json['cashSaleCount'] as num).toInt(),
  prepaidCents: (json['prepaidCents'] as num).toInt(),
  cashInCents: (json['cashInCents'] as num).toInt(),
  cashOutCents: (json['cashOutCents'] as num).toInt(),
  cashRefundsCents: (json['cashRefundsCents'] as num).toInt(),
  expectedCents: (json['expectedCents'] as num).toInt(),
);

Map<String, dynamic> _$ShiftCashToJson(ShiftCash instance) => <String, dynamic>{
  'floatCents': instance.floatCents,
  'cashSalesCents': instance.cashSalesCents,
  'cashSaleCount': instance.cashSaleCount,
  'prepaidCents': instance.prepaidCents,
  'cashInCents': instance.cashInCents,
  'cashOutCents': instance.cashOutCents,
  'cashRefundsCents': instance.cashRefundsCents,
  'expectedCents': instance.expectedCents,
};
