// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'production_log_entry.g.dart';

@JsonSerializable()
class ProductionLogEntry {
  const ProductionLogEntry({
    required this.id,
    required this.variantId,
    required this.productName,
    required this.variantName,
    required this.staffId,
    required this.staffName,
    required this.pieces,
    required this.unitName,
    required this.unitPieces,
    required this.unitQty,
    required this.note,
    required this.occurredAt,
    required this.undoneAt,
    required this.undoneByName,
    required this.undoReason,
  });

  factory ProductionLogEntry.fromJson(Map<String, Object?> json) =>
      _$ProductionLogEntryFromJson(json);

  final String id;
  final String variantId;
  final String productName;
  final String variantName;
  final String staffId;
  final String staffName;
  final int pieces;
  final String? unitName;
  final int? unitPieces;
  final num? unitQty;
  final String? note;
  final DateTime occurredAt;
  final DateTime? undoneAt;
  final String? undoneByName;
  final String? undoReason;

  Map<String, Object?> toJson() => _$ProductionLogEntryToJson(this);
}
