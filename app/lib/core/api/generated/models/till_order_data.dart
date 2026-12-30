// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'customer.dart';
import 'customer_order.dart';
import 'skipped_ticket.dart';

part 'till_order_data.g.dart';

@JsonSerializable()
class TillOrderData {
  const TillOrderData({
    required this.generatedAt,
    required this.customers,
    required this.orders,
    this.skippedTickets = const [],
  });

  factory TillOrderData.fromJson(Map<String, Object?> json) =>
      _$TillOrderDataFromJson(json);

  final DateTime generatedAt;
  final List<Customer> customers;
  final List<CustomerOrder> orders;

  /// Skipped days, so a till that brings one back reuses the id.
  @JsonKey(defaultValue: <SkippedTicket>[])
  final List<SkippedTicket> skippedTickets;

  Map<String, Object?> toJson() => _$TillOrderDataToJson(this);
}
