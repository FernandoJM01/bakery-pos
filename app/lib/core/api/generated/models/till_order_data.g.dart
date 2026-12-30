// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'till_order_data.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TillOrderData _$TillOrderDataFromJson(Map<String, dynamic> json) =>
    TillOrderData(
      generatedAt: DateTime.parse(json['generatedAt'] as String),
      customers: (json['customers'] as List<dynamic>)
          .map((e) => Customer.fromJson(e as Map<String, dynamic>))
          .toList(),
      orders: (json['orders'] as List<dynamic>)
          .map((e) => CustomerOrder.fromJson(e as Map<String, dynamic>))
          .toList(),
      skippedTickets:
          (json['skippedTickets'] as List<dynamic>?)
              ?.map((e) => SkippedTicket.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );

Map<String, dynamic> _$TillOrderDataToJson(TillOrderData instance) =>
    <String, dynamic>{
      'generatedAt': instance.generatedAt.toIso8601String(),
      'customers': instance.customers,
      'orders': instance.orders,
      'skippedTickets': instance.skippedTickets,
    };
