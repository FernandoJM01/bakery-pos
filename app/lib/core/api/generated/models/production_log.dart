// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'local_date.dart';
import 'production_day_total.dart';
import 'production_log_entry.dart';

part 'production_log.g.dart';

@JsonSerializable()
class ProductionLog {
  const ProductionLog({
    required this.date,
    required this.entries,
    required this.totals,
  });

  factory ProductionLog.fromJson(Map<String, Object?> json) =>
      _$ProductionLogFromJson(json);

  final LocalDate date;

  /// Newest first
  final List<ProductionLogEntry> entries;
  final List<ProductionDayTotal> totals;

  Map<String, Object?> toJson() => _$ProductionLogToJson(this);
}
