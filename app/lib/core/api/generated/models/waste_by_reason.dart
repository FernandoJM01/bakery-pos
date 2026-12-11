// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'waste_reason.dart';

part 'waste_by_reason.g.dart';

@JsonSerializable()
class WasteByReason {
  const WasteByReason({
    required this.reason,
    required this.units,
    required this.costCents,
  });

  factory WasteByReason.fromJson(Map<String, Object?> json) =>
      _$WasteByReasonFromJson(json);

  final WasteReason reason;
  final int units;
  final int costCents;

  Map<String, Object?> toJson() => _$WasteByReasonToJson(this);
}
