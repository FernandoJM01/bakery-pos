// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shift_prepayment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ShiftPrepayment _$ShiftPrepaymentFromJson(Map<String, dynamic> json) =>
    ShiftPrepayment(
      occurredAt: DateTime.parse(json['occurredAt'] as String),
      amountCents: (json['amountCents'] as num).toInt(),
      customerName: json['customerName'] as String,
    );

Map<String, dynamic> _$ShiftPrepaymentToJson(ShiftPrepayment instance) =>
    <String, dynamic>{
      'occurredAt': instance.occurredAt.toIso8601String(),
      'amountCents': instance.amountCents,
      'customerName': instance.customerName,
    };
