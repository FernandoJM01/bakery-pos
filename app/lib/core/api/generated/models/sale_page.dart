// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'sale_counts.dart';
import 'sale_summary.dart';

part 'sale_page.g.dart';

@JsonSerializable()
class SalePage {
  const SalePage({required this.items, this.nextCursor, this.counts});

  factory SalePage.fromJson(Map<String, Object?> json) =>
      _$SalePageFromJson(json);

  final List<SaleSummary> items;
  final String? nextCursor;

  /// On the first page only; every other filter applies, statusGroup does not
  final SaleCounts? counts;

  Map<String, Object?> toJson() => _$SalePageToJson(this);
}
