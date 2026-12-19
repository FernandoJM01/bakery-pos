// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sale_counts.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SaleCounts _$SaleCountsFromJson(Map<String, dynamic> json) => SaleCounts(
  all: (json['all'] as num).toInt(),
  completed: (json['completed'] as num).toInt(),
  refunded: (json['refunded'] as num).toInt(),
  voided: (json['voided'] as num).toInt(),
);

Map<String, dynamic> _$SaleCountsToJson(SaleCounts instance) =>
    <String, dynamic>{
      'all': instance.all,
      'completed': instance.completed,
      'refunded': instance.refunded,
      'voided': instance.voided,
    };
