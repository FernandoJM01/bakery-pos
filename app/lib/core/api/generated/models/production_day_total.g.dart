// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'production_day_total.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProductionDayTotal _$ProductionDayTotalFromJson(Map<String, dynamic> json) =>
    ProductionDayTotal(
      variantId: json['variantId'] as String,
      productName: json['productName'] as String,
      variantName: json['variantName'] as String,
      produced: (json['produced'] as num).toInt(),
      sold: (json['sold'] as num).toInt(),
    );

Map<String, dynamic> _$ProductionDayTotalToJson(ProductionDayTotal instance) =>
    <String, dynamic>{
      'variantId': instance.variantId,
      'productName': instance.productName,
      'variantName': instance.variantName,
      'produced': instance.produced,
      'sold': instance.sold,
    };
