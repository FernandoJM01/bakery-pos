// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'skipped_ticket.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SkippedTicket _$SkippedTicketFromJson(Map<String, dynamic> json) =>
    SkippedTicket(
      id: json['id'] as String,
      orderId: json['orderId'] as String,
      dueDate: json['dueDate'] as LocalDate,
    );

Map<String, dynamic> _$SkippedTicketToJson(SkippedTicket instance) =>
    <String, dynamic>{
      'id': instance.id,
      'orderId': instance.orderId,
      'dueDate': instance.dueDate,
    };
