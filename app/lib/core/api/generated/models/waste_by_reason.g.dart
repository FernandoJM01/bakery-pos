// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'waste_by_reason.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WasteByReason _$WasteByReasonFromJson(Map<String, dynamic> json) =>
    WasteByReason(
      reason: WasteReason.fromJson(json['reason'] as String),
      units: (json['units'] as num).toInt(),
      costCents: (json['costCents'] as num).toInt(),
    );

Map<String, dynamic> _$WasteByReasonToJson(WasteByReason instance) =>
    <String, dynamic>{
      'reason': _$WasteReasonEnumMap[instance.reason]!,
      'units': instance.units,
      'costCents': instance.costCents,
    };

const _$WasteReasonEnumMap = {
  WasteReason.burnt: 'BURNT',
  WasteReason.expired: 'EXPIRED',
  WasteReason.damaged: 'DAMAGED',
  WasteReason.unsold: 'UNSOLD',
  WasteReason.employee: 'EMPLOYEE',
  WasteReason.defective: 'DEFECTIVE',
  WasteReason.$unknown: r'$unknown',
};
