// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'top_waste.g.dart';

@JsonSerializable()
class TopWaste {
  const TopWaste({
    required this.variantId,
    required this.productName,
    required this.variantName,
    required this.units,
    required this.costCents,
  });

  factory TopWaste.fromJson(Map<String, Object?> json) =>
      _$TopWasteFromJson(json);

  final String variantId;
  final String productName;
  final String variantName;
  final int units;
  final int costCents;

  Map<String, Object?> toJson() => _$TopWasteToJson(this);
}
