// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'top_waste.dart';
import 'waste_by_reason.dart';

part 'stock_summary.g.dart';

@JsonSerializable()
class StockSummary {
  const StockSummary({
    required this.from,
    required this.to,
    required this.producedUnits,
    required this.soldUnits,
    required this.wastedUnits,
    required this.wasteCostCents,
    required this.wasteByReason,
    required this.topWaste,
    required this.stockValueCents,
    required this.uncostedVariants,
  });

  factory StockSummary.fromJson(Map<String, Object?> json) =>
      _$StockSummaryFromJson(json);

  final DateTime from;
  final DateTime to;

  /// Net of undone entries
  final int producedUnits;

  /// Net of refunds
  final int soldUnits;
  final int wastedUnits;

  /// Only waste whose cost was known
  final int wasteCostCents;
  final List<WasteByReason> wasteByReason;

  /// Up to 5, by cost then units
  final List<TopWaste> topWaste;

  /// On hand now at the variants’ cost
  final int stockValueCents;

  /// Variants on hand with no cost, left out of the value
  final int uncostedVariants;

  Map<String, Object?> toJson() => _$StockSummaryToJson(this);
}
