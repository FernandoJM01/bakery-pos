// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'production_unit_input.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProductionUnitInput _$ProductionUnitInputFromJson(Map<String, dynamic> json) =>
    ProductionUnitInput(
      name: json['name'] as String,
      pieces: (json['pieces'] as num).toInt(),
      isDefault: json['isDefault'] as bool?,
    );

Map<String, dynamic> _$ProductionUnitInputToJson(
  ProductionUnitInput instance,
) => <String, dynamic>{
  'name': instance.name,
  'pieces': instance.pieces,
  'isDefault': ?instance.isDefault,
};
