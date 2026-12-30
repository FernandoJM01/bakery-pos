// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'local_date.dart';

part 'skipped_ticket.g.dart';

@JsonSerializable()
class SkippedTicket {
  const SkippedTicket({
    required this.id,
    required this.orderId,
    required this.dueDate,
  });

  factory SkippedTicket.fromJson(Map<String, Object?> json) =>
      _$SkippedTicketFromJson(json);

  final String id;
  final String orderId;
  final LocalDate dueDate;

  Map<String, Object?> toJson() => _$SkippedTicketToJson(this);
}
