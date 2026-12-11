// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'production_log_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProductionLogEntry _$ProductionLogEntryFromJson(Map<String, dynamic> json) =>
    ProductionLogEntry(
      id: json['id'] as String,
      variantId: json['variantId'] as String,
      productName: json['productName'] as String,
      variantName: json['variantName'] as String,
      staffId: json['staffId'] as String,
      staffName: json['staffName'] as String,
      pieces: (json['pieces'] as num).toInt(),
      unitName: json['unitName'] as String?,
      unitPieces: (json['unitPieces'] as num?)?.toInt(),
      unitQty: json['unitQty'] as num?,
      note: json['note'] as String?,
      occurredAt: DateTime.parse(json['occurredAt'] as String),
      undoneAt: json['undoneAt'] == null
          ? null
          : DateTime.parse(json['undoneAt'] as String),
      undoneByName: json['undoneByName'] as String?,
      undoReason: json['undoReason'] as String?,
    );

Map<String, dynamic> _$ProductionLogEntryToJson(ProductionLogEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'variantId': instance.variantId,
      'productName': instance.productName,
      'variantName': instance.variantName,
      'staffId': instance.staffId,
      'staffName': instance.staffName,
      'pieces': instance.pieces,
      'unitName': ?instance.unitName,
      'unitPieces': ?instance.unitPieces,
      'unitQty': ?instance.unitQty,
      'note': ?instance.note,
      'occurredAt': instance.occurredAt.toIso8601String(),
      'undoneAt': ?instance.undoneAt?.toIso8601String(),
      'undoneByName': ?instance.undoneByName,
      'undoReason': ?instance.undoReason,
    };
