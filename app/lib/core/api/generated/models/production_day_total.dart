// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'production_day_total.g.dart';

@JsonSerializable()
class ProductionDayTotal {
  const ProductionDayTotal({
    required this.variantId,
    required this.productName,
    required this.variantName,
    required this.produced,
    required this.sold,
  });

  factory ProductionDayTotal.fromJson(Map<String, Object?> json) =>
      _$ProductionDayTotalFromJson(json);

  final String variantId;
  final String productName;
  final String variantName;

  /// Pieces baked, not counting undone entries
  final int produced;

  /// Pieces sold that day, for products baked that day
  final int sold;

  Map<String, Object?> toJson() => _$ProductionDayTotalToJson(this);
}
