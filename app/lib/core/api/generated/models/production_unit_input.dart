// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'production_unit_input.g.dart';

@JsonSerializable()
class ProductionUnitInput {
  const ProductionUnitInput({
    required this.name,
    required this.pieces,
    this.isDefault,
  });

  factory ProductionUnitInput.fromJson(Map<String, Object?> json) =>
      _$ProductionUnitInputFromJson(json);

  final String name;
  final int pieces;
  final bool? isDefault;

  Map<String, Object?> toJson() => _$ProductionUnitInputToJson(this);
}
