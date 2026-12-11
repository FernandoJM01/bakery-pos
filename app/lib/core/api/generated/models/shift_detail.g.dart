// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shift_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ShiftDetail _$ShiftDetailFromJson(Map<String, dynamic> json) => ShiftDetail(
  refunds: (json['refunds'] as List<dynamic>)
      .map((e) => ShiftRefund.fromJson(e as Map<String, dynamic>))
      .toList(),
  branchId: json['branchId'] as String,
  deviceId: json['deviceId'] as String,
  status: ShiftStatus.fromJson(json['status'] as String),
  openedAt: DateTime.parse(json['openedAt'] as String),
  openedByStaffId: json['openedByStaffId'] as String,
  openedByName: json['openedByName'] as String,
  floatCents: (json['floatCents'] as num).toInt(),
  id: json['id'] as String,
  flagged: json['flagged'] as bool,
  branchName: json['branchName'] as String,
  deviceName: json['deviceName'] as String,
  saleCount: (json['saleCount'] as num).toInt(),
  salesCents: (json['salesCents'] as num).toInt(),
  toleranceCents: (json['toleranceCents'] as num).toInt(),
  chargedToStaff: json['chargedToStaff'] as bool,
  openCount: (json['openCount'] as List<dynamic>)
      .map((e) => CashCountRow.fromJson(e as Map<String, dynamic>))
      .toList(),
  prepayments: (json['prepayments'] as List<dynamic>)
      .map((e) => ShiftPrepayment.fromJson(e as Map<String, dynamic>))
      .toList(),
  payments: (json['payments'] as List<dynamic>)
      .map((e) => ShiftPaymentTotal.fromJson(e as Map<String, dynamic>))
      .toList(),
  needsReview: json['needsReview'] as bool,
  movements: (json['movements'] as List<dynamic>)
      .map((e) => CashMovement.fromJson(e as Map<String, dynamic>))
      .toList(),
  notes: (json['notes'] as List<dynamic>)
      .map((e) => ShiftNote.fromJson(e as Map<String, dynamic>))
      .toList(),
  cash: ShiftCash.fromJson(json['cash'] as Map<String, dynamic>),
  expectedCents: (json['expectedCents'] as num?)?.toInt(),
  reviewedAt: json['reviewedAt'] == null
      ? null
      : DateTime.parse(json['reviewedAt'] as String),
  zReport: json['zReport'] == null
      ? null
      : ZReport.fromJson(json['zReport'] as Map<String, dynamic>),
  reviewReason: json['reviewReason'] == null
      ? null
      : ShiftReviewReason.fromJson(json['reviewReason'] as String),
  varianceCents: (json['varianceCents'] as num?)?.toInt(),
  countedCents: (json['countedCents'] as num?)?.toInt(),
  closedByName: json['closedByName'] as String?,
  firstFolio: json['firstFolio'] as String?,
  lastFolio: json['lastFolio'] as String?,
  reviewedByName: json['reviewedByName'] as String?,
  closedByStaffId: json['closedByStaffId'] as String?,
  closedAt: json['closedAt'] == null
      ? null
      : DateTime.parse(json['closedAt'] as String),
  closeCount: (json['closeCount'] as List<dynamic>?)
      ?.map((e) => CashCountRow.fromJson(e as Map<String, dynamic>))
      .toList(),
  zLabel: json['zLabel'] as String?,
  zNumber: (json['zNumber'] as num?)?.toInt(),
  tillNumber: (json['tillNumber'] as num?)?.toInt(),
);

Map<String, dynamic> _$ShiftDetailToJson(ShiftDetail instance) =>
    <String, dynamic>{
      'id': instance.id,
      'branchId': instance.branchId,
      'deviceId': instance.deviceId,
      'status': _$ShiftStatusEnumMap[instance.status]!,
      'zNumber': ?instance.zNumber,
      'zLabel': ?instance.zLabel,
      'openedAt': instance.openedAt.toIso8601String(),
      'openedByStaffId': instance.openedByStaffId,
      'openedByName': instance.openedByName,
      'closedAt': ?instance.closedAt?.toIso8601String(),
      'closedByStaffId': ?instance.closedByStaffId,
      'closedByName': ?instance.closedByName,
      'floatCents': instance.floatCents,
      'expectedCents': ?instance.expectedCents,
      'countedCents': ?instance.countedCents,
      'varianceCents': ?instance.varianceCents,
      'flagged': instance.flagged,
      'branchName': instance.branchName,
      'deviceName': instance.deviceName,
      'tillNumber': ?instance.tillNumber,
      'saleCount': instance.saleCount,
      'salesCents': instance.salesCents,
      'toleranceCents': instance.toleranceCents,
      'needsReview': instance.needsReview,
      'reviewedAt': ?instance.reviewedAt?.toIso8601String(),
      'reviewedByName': ?instance.reviewedByName,
      'reviewReason': ?_$ShiftReviewReasonEnumMap[instance.reviewReason],
      'chargedToStaff': instance.chargedToStaff,
      'cash': instance.cash,
      'payments': instance.payments,
      'firstFolio': ?instance.firstFolio,
      'lastFolio': ?instance.lastFolio,
      'refunds': instance.refunds,
      'prepayments': instance.prepayments,
      'openCount': instance.openCount,
      'closeCount': ?instance.closeCount,
      'movements': instance.movements,
      'notes': instance.notes,
      'zReport': ?instance.zReport,
    };

const _$ShiftStatusEnumMap = {
  ShiftStatus.open: 'OPEN',
  ShiftStatus.closed: 'CLOSED',
  ShiftStatus.$unknown: r'$unknown',
};

const _$ShiftReviewReasonEnumMap = {
  ShiftReviewReason.countError: 'COUNT_ERROR',
  ShiftReviewReason.wrongChange: 'WRONG_CHANGE',
  ShiftReviewReason.unrecordedWithdrawal: 'UNRECORDED_WITHDRAWAL',
  ShiftReviewReason.other: 'OTHER',
  ShiftReviewReason.$unknown: r'$unknown',
};
