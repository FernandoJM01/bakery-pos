// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'top_waste.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TopWaste _$TopWasteFromJson(Map<String, dynamic> json) => TopWaste(
  variantId: json['variantId'] as String,
  productName: json['productName'] as String,
  variantName: json['variantName'] as String,
  units: (json['units'] as num).toInt(),
  costCents: (json['costCents'] as num).toInt(),
);

Map<String, dynamic> _$TopWasteToJson(TopWaste instance) => <String, dynamic>{
  'variantId': instance.variantId,
  'productName': instance.productName,
  'variantName': instance.variantName,
  'units': instance.units,
  'costCents': instance.costCents,
};
