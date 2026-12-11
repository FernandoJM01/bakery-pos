// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shift_payment_total.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ShiftPaymentTotal _$ShiftPaymentTotalFromJson(Map<String, dynamic> json) =>
    ShiftPaymentTotal(
      method: PaymentMethod.fromJson(json['method'] as String),
      saleCount: (json['saleCount'] as num).toInt(),
      amountCents: (json['amountCents'] as num).toInt(),
    );

Map<String, dynamic> _$ShiftPaymentTotalToJson(ShiftPaymentTotal instance) =>
    <String, dynamic>{
      'method': _$PaymentMethodEnumMap[instance.method]!,
      'saleCount': instance.saleCount,
      'amountCents': instance.amountCents,
    };

const _$PaymentMethodEnumMap = {
  PaymentMethod.cash: 'CASH',
  PaymentMethod.prepaid: 'PREPAID',
  PaymentMethod.$unknown: r'$unknown',
};
