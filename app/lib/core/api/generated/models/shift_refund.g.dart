// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shift_refund.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ShiftRefund _$ShiftRefundFromJson(Map<String, dynamic> json) => ShiftRefund(
  id: json['id'] as String,
  occurredAt: DateTime.parse(json['occurredAt'] as String),
  totalCents: (json['totalCents'] as num).toInt(),
  folio: json['folio'] as String,
);

Map<String, dynamic> _$ShiftRefundToJson(ShiftRefund instance) =>
    <String, dynamic>{
      'id': instance.id,
      'occurredAt': instance.occurredAt.toIso8601String(),
      'totalCents': instance.totalCents,
      'folio': instance.folio,
    };
