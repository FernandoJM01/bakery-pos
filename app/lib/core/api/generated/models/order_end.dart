// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'order_end.g.dart';

@JsonSerializable()
class OrderEnd {
  const OrderEnd({this.reason});

  factory OrderEnd.fromJson(Map<String, Object?> json) =>
      _$OrderEndFromJson(json);

  final String? reason;

  Map<String, Object?> toJson() => _$OrderEndToJson(this);
}
