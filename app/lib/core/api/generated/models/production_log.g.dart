// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'production_log.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProductionLog _$ProductionLogFromJson(Map<String, dynamic> json) =>
    ProductionLog(
      date: json['date'] as LocalDate,
      entries: (json['entries'] as List<dynamic>)
          .map((e) => ProductionLogEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      totals: (json['totals'] as List<dynamic>)
          .map((e) => ProductionDayTotal.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$ProductionLogToJson(ProductionLog instance) =>
    <String, dynamic>{
      'date': instance.date,
      'entries': instance.entries,
      'totals': instance.totals,
    };
