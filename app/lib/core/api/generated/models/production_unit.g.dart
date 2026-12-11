// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'production_unit.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProductionUnit _$ProductionUnitFromJson(Map<String, dynamic> json) =>
    ProductionUnit(
      name: json['name'] as String,
      pieces: (json['pieces'] as num).toInt(),
      isDefault: json['isDefault'] as bool,
    );

Map<String, dynamic> _$ProductionUnitToJson(ProductionUnit instance) =>
    <String, dynamic>{
      'name': instance.name,
      'pieces': instance.pieces,
      'isDefault': instance.isDefault,
    };
