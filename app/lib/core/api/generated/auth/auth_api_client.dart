// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/approval_request.dart';
import '../models/approval_response.dart';
import '../models/login_response.dart';
import '../models/me.dart';
import '../models/password_login_request.dart';
import '../models/pin_login_request.dart';
import '../models/refresh_request.dart';
import '../models/token_pair.dart';
import '../models/web_login_request.dart';
import '../models/web_session.dart';
import '../models/x_requested_with.dart';

part 'auth_api_client.g.dart';

@RestApi()
abstract class AuthApiClient {
  factory AuthApiClient(Dio dio, {String? baseUrl}) = _AuthApiClient;

  /// Staff PIN login on an enrolled device
  @POST('/v1/auth/pin-login')
  Future<LoginResponse> pinLogin({@Body() required PinLoginRequest body});

  /// Back office login with email and password
  @POST('/v1/auth/password-login')
  Future<LoginResponse> passwordLogin({
    @Body() required PasswordLoginRequest body,
  });

  /// Rotate a refresh token for a new token pair
  @POST('/v1/auth/refresh')
  Future<TokenPair> refreshToken({@Body() required RefreshRequest body});

  /// Revoke the current session
  @POST('/v1/auth/logout')
  Future<void> logout();

  /// Back office sign-in that keeps the session in a protected cookie.
  ///
  /// For the back office in a browser. The refresh token never reaches.
  /// JavaScript: it is set as the `bp_session` cookie (HttpOnly,.
  /// SameSite=Strict, Path=/v1/auth/web, Secure over HTTPS). With.
  /// `remember` the cookie and the session last 7 days; without it the.
  /// cookie ends when the browser closes, the session after 12 hours, and.
  /// the server refuses a refresh after 45 minutes without one.
  ///
  /// [xRequestedWith] - Must be `BakeryPOS`. A page on another site cannot send it, so cookie requests cannot be forged from elsewhere.
  @POST('/v1/auth/web/login')
  Future<WebSession> webLogin({
    @Header('X-Requested-With') required XRequestedWith xRequestedWith,
    @Body() required WebLoginRequest body,
  });

  /// New access token from the session cookie (also on page reload).
  ///
  /// Rotates the cookie. Reusing an old cookie value revokes the session.
  ///
  /// [xRequestedWith] - Must be `BakeryPOS`. A page on another site cannot send it, so cookie requests cannot be forged from elsewhere.
  @POST('/v1/auth/web/refresh')
  Future<WebSession> webRefresh({
    @Header('X-Requested-With') required XRequestedWith xRequestedWith,
  });

  /// End the cookie session and clear the cookie.
  ///
  /// Succeeds also when there is no session, so a stale tab can always sign out.
  ///
  /// [xRequestedWith] - Must be `BakeryPOS`. A page on another site cannot send it, so cookie requests cannot be forged from elsewhere.
  @POST('/v1/auth/web/logout')
  Future<void> webLogout({
    @Header('X-Requested-With') required XRequestedWith xRequestedWith,
  });

  /// A manager approves a sensitive action with their PIN.
  ///
  /// Returns a single-use token valid for 2 minutes. The endpoint that performs the action.
  /// receives it in the `X-Approval-Token` header (used from M3 onwards).
  /// The approver must hold the permission named in `action` and work in the device's branch.
  @POST('/v1/auth/approvals')
  Future<ApprovalResponse> createApproval({
    @Body() required ApprovalRequest body,
  });

  /// Current staff member, branches and permissions
  @GET('/v1/me')
  Future<Me> getMe();
}
