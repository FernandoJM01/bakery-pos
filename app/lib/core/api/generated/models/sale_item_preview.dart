// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'sale_item_preview.g.dart';

@JsonSerializable()
class SaleItemPreview {
  const SaleItemPreview({
    required this.productName,
    required this.variantName,
    required this.quantity,
  });

  factory SaleItemPreview.fromJson(Map<String, Object?> json) =>
      _$SaleItemPreviewFromJson(json);

  final String productName;
  final String variantName;
  final int quantity;

  Map<String, Object?> toJson() => _$SaleItemPreviewToJson(this);
}
