// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'local_date.dart';
import 'missed_rule.dart';
import 'order_line_input.dart';
import 'pickup_time.dart';
import 'weekdays.dart';

part 'order_change.g.dart';

/// OrderUpdate plus the first day the change applies to (M26). Tickets due before effectiveFrom keep their products and time, so a change made today does not touch today's pedido. Missing: from today.
@JsonSerializable()
class OrderChange {
  const OrderChange({
    required this.weekdays,
    required this.startDate,
    required this.pickupTime,
    required this.missedRule,
    required this.lines,
    this.endDate,
    this.note,
    this.effectiveFrom,
  });

  factory OrderChange.fromJson(Map<String, Object?> json) =>
      _$OrderChangeFromJson(json);

  final Weekdays weekdays;
  final LocalDate startDate;
  final LocalDate? endDate;
  final PickupTime pickupTime;
  final MissedRule missedRule;
  final String? note;
  final List<OrderLineInput> lines;
  final LocalDate? effectiveFrom;

  Map<String, Object?> toJson() => _$OrderChangeToJson(this);
}
