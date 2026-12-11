// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StockSummary _$StockSummaryFromJson(Map<String, dynamic> json) => StockSummary(
  from: DateTime.parse(json['from'] as String),
  to: DateTime.parse(json['to'] as String),
  producedUnits: (json['producedUnits'] as num).toInt(),
  soldUnits: (json['soldUnits'] as num).toInt(),
  wastedUnits: (json['wastedUnits'] as num).toInt(),
  wasteCostCents: (json['wasteCostCents'] as num).toInt(),
  wasteByReason: (json['wasteByReason'] as List<dynamic>)
      .map((e) => WasteByReason.fromJson(e as Map<String, dynamic>))
      .toList(),
  topWaste: (json['topWaste'] as List<dynamic>)
      .map((e) => TopWaste.fromJson(e as Map<String, dynamic>))
      .toList(),
  stockValueCents: (json['stockValueCents'] as num).toInt(),
  uncostedVariants: (json['uncostedVariants'] as num).toInt(),
);

Map<String, dynamic> _$StockSummaryToJson(StockSummary instance) =>
    <String, dynamic>{
      'from': instance.from.toIso8601String(),
      'to': instance.to.toIso8601String(),
      'producedUnits': instance.producedUnits,
      'soldUnits': instance.soldUnits,
      'wastedUnits': instance.wastedUnits,
      'wasteCostCents': instance.wasteCostCents,
      'wasteByReason': instance.wasteByReason,
      'topWaste': instance.topWaste,
      'stockValueCents': instance.stockValueCents,
      'uncostedVariants': instance.uncostedVariants,
    };
