// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'production_unit.g.dart';

@JsonSerializable()
class ProductionUnit {
  const ProductionUnit({
    required this.name,
    required this.pieces,
    required this.isDefault,
  });

  factory ProductionUnit.fromJson(Map<String, Object?> json) =>
      _$ProductionUnitFromJson(json);

  final String name;
  final int pieces;

  /// Chosen first in Registrar producción
  final bool isDefault;

  Map<String, Object?> toJson() => _$ProductionUnitToJson(this);
}
