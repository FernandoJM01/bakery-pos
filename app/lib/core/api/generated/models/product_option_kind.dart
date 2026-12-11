// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

/// What the variants of a product are, so the till can ask "¿Qué sabor?".
/// and let the cashier pick several at once.
///
@JsonEnum()
enum ProductOptionKind {
  @JsonValue('FLAVOR')
  flavor('FLAVOR'),
  @JsonValue('SIZE')
  size('SIZE'),
  @JsonValue('FILLING')
  filling('FILLING'),
  @JsonValue('PRESENTATION')
  presentation('PRESENTATION'),
  @JsonValue('OTHER')
  other('OTHER'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const ProductOptionKind(this.json);

  factory ProductOptionKind.fromJson(String json) =>
      values.firstWhere((e) => e.json == json, orElse: () => $unknown);

  final String? json;

  @override
  String toString() => json?.toString() ?? super.toString();

  /// Returns all defined enum values excluding the $unknown value.
  static List<ProductOptionKind> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
