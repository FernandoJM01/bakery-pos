// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sale_item_preview.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SaleItemPreview _$SaleItemPreviewFromJson(Map<String, dynamic> json) =>
    SaleItemPreview(
      productName: json['productName'] as String,
      variantName: json['variantName'] as String,
      quantity: (json['quantity'] as num).toInt(),
    );

Map<String, dynamic> _$SaleItemPreviewToJson(SaleItemPreview instance) =>
    <String, dynamic>{
      'productName': instance.productName,
      'variantName': instance.variantName,
      'quantity': instance.quantity,
    };
