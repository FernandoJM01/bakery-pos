// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'sale_counts.g.dart';

@JsonSerializable()
class SaleCounts {
  const SaleCounts({
    required this.all,
    required this.completed,
    required this.refunded,
    required this.voided,
  });

  factory SaleCounts.fromJson(Map<String, Object?> json) =>
      _$SaleCountsFromJson(json);

  final int all;
  final int completed;

  /// Partly or wholly refunded
  final int refunded;
  final int voided;

  Map<String, Object?> toJson() => _$SaleCountsToJson(this);
}
