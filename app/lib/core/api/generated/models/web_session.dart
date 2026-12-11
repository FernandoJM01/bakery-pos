// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'me.dart';

part 'web_session.g.dart';

@JsonSerializable()
class WebSession {
  const WebSession({
    required this.accessToken,
    required this.accessTokenExpiresAt,
    required this.sessionExpiresAt,
    required this.remember,
    required this.me,
  });

  factory WebSession.fromJson(Map<String, Object?> json) =>
      _$WebSessionFromJson(json);

  final String accessToken;
  final DateTime accessTokenExpiresAt;
  final DateTime sessionExpiresAt;
  final bool remember;
  final Me me;

  Map<String, Object?> toJson() => _$WebSessionToJson(this);
}
