// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'stock_production_undone_payload.g.dart';

/// Payload of `stock.production_undone` (M20). The baker who made the entry may undo it within 5 minutes;.
/// later only staff with `stock.count_adjust`, with a reason. The pieces leave the entry's lot first, then the oldest.
///
@JsonSerializable()
class StockProductionUndonePayload {
  const StockProductionUndonePayload({
    required this.entryId,
    required this.variantId,
    required this.pieces,
    required this.staffId,
    this.reason,
  });

  factory StockProductionUndonePayload.fromJson(Map<String, Object?> json) =>
      _$StockProductionUndonePayloadFromJson(json);

  /// The stock.produced record (lot) id
  final String entryId;

  /// The entry's variant; must match
  final String variantId;

  /// The entry's pieces; must match
  final int pieces;
  final String staffId;
  final String? reason;

  Map<String, Object?> toJson() => _$StockProductionUndonePayloadToJson(this);
}
