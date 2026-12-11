// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_production_undone_payload.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StockProductionUndonePayload _$StockProductionUndonePayloadFromJson(
  Map<String, dynamic> json,
) => StockProductionUndonePayload(
  entryId: json['entryId'] as String,
  variantId: json['variantId'] as String,
  pieces: (json['pieces'] as num).toInt(),
  staffId: json['staffId'] as String,
  reason: json['reason'] as String?,
);

Map<String, dynamic> _$StockProductionUndonePayloadToJson(
  StockProductionUndonePayload instance,
) => <String, dynamic>{
  'entryId': instance.entryId,
  'variantId': instance.variantId,
  'pieces': instance.pieces,
  'staffId': instance.staffId,
  'reason': ?instance.reason,
};
