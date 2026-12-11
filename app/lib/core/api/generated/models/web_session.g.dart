// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WebSession _$WebSessionFromJson(Map<String, dynamic> json) => WebSession(
  accessToken: json['accessToken'] as String,
  accessTokenExpiresAt: DateTime.parse(json['accessTokenExpiresAt'] as String),
  sessionExpiresAt: DateTime.parse(json['sessionExpiresAt'] as String),
  remember: json['remember'] as bool,
  me: Me.fromJson(json['me'] as Map<String, dynamic>),
);

Map<String, dynamic> _$WebSessionToJson(WebSession instance) =>
    <String, dynamic>{
      'accessToken': instance.accessToken,
      'accessTokenExpiresAt': instance.accessTokenExpiresAt.toIso8601String(),
      'sessionExpiresAt': instance.sessionExpiresAt.toIso8601String(),
      'remember': instance.remember,
      'me': instance.me,
    };
