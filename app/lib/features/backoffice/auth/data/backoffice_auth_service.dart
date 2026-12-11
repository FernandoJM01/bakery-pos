import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client_provider.dart';
import '../../../../core/api/backoffice_auth_interceptor.dart';
import '../../../../core/api/generated/models/me.dart';
import '../../../../core/api/generated/models/password_login_request.dart';
import '../../../../core/api/generated/models/refresh_request.dart';
import '../../../../core/api/generated/models/staff.dart';
import '../../../../core/api/generated/models/token_pair.dart';
import '../../../../core/api/generated/models/web_login_request.dart';
import '../../../../core/api/generated/models/web_session.dart';
import '../../../../core/api/generated/models/x_requested_with.dart';
import '../../../../core/api/generated/rest_client.dart';
import '../domain/backoffice_auth_exceptions.dart';

class BackofficeSession {
  const BackofficeSession({
    required this.accessToken,
    required this.refreshToken,
    this.accessTokenExpiresAt,
    this.refreshTokenExpiresAt,
    required this.me,
    this.remember = false,
  });

  final String accessToken;

  /// Empty in the browser: there the refresh token lives in an HttpOnly
  /// cookie that this code never sees.
  final String refreshToken;

  /// "Mantener sesión iniciada": no sign-out after inactivity.
  final bool remember;
  final DateTime? accessTokenExpiresAt;
  final DateTime? refreshTokenExpiresAt;
  final Me me;

  Staff get staff => me.staff;
  List<String> get permissions => me.permissions
      .map((p) => p.json ?? '')
      .where((s) => s.isNotEmpty)
      .toList();
  bool hasPermission(String permission) => permissions.contains(permission);
}

final backofficeAuthServiceProvider = Provider<BackofficeAuthService>((ref) {
  final dio = ref.watch(dioProvider);
  final restClient = ref.watch(restClientProvider);
  return BackofficeAuthService(restClient: restClient, dio: dio);
});

/// How the back office was signed out, for the sign-in screen's message.
enum BackofficeSignOutReason { user, idle, expired }

class BackofficeAuthService extends ChangeNotifier {
  /// In the browser [cookieSession] is on: the session survives a reload in
  /// an HttpOnly cookie (`/v1/auth/web/*`). Elsewhere the token pair stays
  /// in memory, as before.
  BackofficeAuthService({
    required this.restClient,
    this.dio,
    DateTime Function()? clock,
    bool? cookieSession,
    this.idleLimit = const Duration(minutes: 30),
  }) : _clock = clock ?? DateTime.now,
       cookieSession = cookieSession ?? kIsWeb {
    if (dio != null) {
      _authInterceptor = BackofficeAuthInterceptor(
        dio: dio,
        getAccessToken: () => _currentSession?.accessToken,
        silentRefresh: silentRefresh,
        onSessionExpired: clearLocalSession,
      );
      dio!.interceptors.insert(0, _authInterceptor!);
    }
  }

  final RestClient restClient;
  final Dio? dio;
  final DateTime Function() _clock;
  final bool cookieSession;

  /// Without "Mantener sesión iniciada", no use for this long signs out.
  final Duration idleLimit;
  Timer? _idleTimer;
  DateTime _lastActivity = DateTime.fromMillisecondsSinceEpoch(0);

  /// Why the last session ended, until the next sign-in.
  BackofficeSignOutReason? lastSignOut;

  /// True until [restore] has asked the server about a saved session.
  bool get isRestoring => _restoring;
  bool _restoring = false;

  BackofficeAuthInterceptor? _authInterceptor;
  BackofficeSession? _currentSession;
  Timer? _refreshTimer;
  Completer<String?>? _refreshCompleter;

  BackofficeSession? get currentSession => _currentSession;
  bool get isAuthenticated => _currentSession != null;

  BackofficeSession _fromWeb(WebSession w) => BackofficeSession(
    accessToken: w.accessToken,
    refreshToken: '',
    accessTokenExpiresAt: w.accessTokenExpiresAt,
    refreshTokenExpiresAt: w.sessionExpiresAt,
    me: w.me,
    remember: w.remember,
  );

  void _start(BackofficeSession session) {
    _currentSession = session;
    lastSignOut = null;
    _scheduleSilentRefresh(session.accessTokenExpiresAt);
    noteActivity(force: true);
    notifyListeners();
  }

  /// Asks the server whether the browser still holds a session (a reload,
  /// or a new tab). Signed out quietly when it does not.
  Future<bool> restore() async {
    if (!cookieSession || _currentSession != null) return isAuthenticated;
    _restoring = true;
    notifyListeners();
    try {
      final w = await restClient.auth.webRefresh(
        xRequestedWith: XRequestedWith.bakeryPos,
      );
      _start(_fromWeb(w));
      return true;
    } catch (_) {
      return false;
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  Future<BackofficeSession> login(
    String email,
    String password, {
    bool remember = false,
  }) async {
    try {
      final BackofficeSession session;
      if (cookieSession) {
        session = _fromWeb(
          await restClient.auth.webLogin(
            xRequestedWith: XRequestedWith.bakeryPos,
            body: WebLoginRequest(
              email: email.trim(),
              password: password,
              remember: remember,
            ),
          ),
        );
      } else {
        final response = await restClient.auth.passwordLogin(
          body: PasswordLoginRequest(email: email.trim(), password: password),
        );
        session = BackofficeSession(
          accessToken: response.accessToken,
          refreshToken: response.refreshToken,
          accessTokenExpiresAt: response.accessTokenExpiresAt,
          refreshTokenExpiresAt: response.refreshTokenExpiresAt,
          me: response.me,
        );
      }
      _start(session);
      return session;
    } on DioException catch (e) {
      final data = e.response?.data;
      final code = data is Map ? data['code']?.toString() : null;

      if (code == 'AUTH_INVALID_CREDENTIALS') {
        throw const BackofficeAuthInvalidCredentialsException();
      }

      if (code == 'AUTH_LOCKED') {
        DateTime? lockedUntil;
        if (data is Map && data['details'] is Map) {
          final untilStr = (data['details'] as Map)['lockedUntil']?.toString();
          if (untilStr != null) {
            lockedUntil = DateTime.tryParse(untilStr);
          }
        }
        throw BackofficeAuthLockedException(lockedUntil: lockedUntil);
      }

      final msg = data is Map ? data['message']?.toString() : null;
      throw BackofficeAuthGenericException(msg ?? 'Error de autenticación');
    }
  }

  void cancelSilentRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  void _scheduleSilentRefresh(DateTime? expiresAt) {
    _refreshTimer?.cancel();
    if (expiresAt == null) return;

    final now = _clock();
    final diff = expiresAt.difference(now) - const Duration(minutes: 1);
    final delay = diff > Duration.zero ? diff : const Duration(seconds: 10);

    _refreshTimer = Timer(delay, () async {
      await silentRefresh();
    });
  }

  Future<String?> silentRefresh() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    if (_currentSession == null) return null;

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      if (cookieSession) {
        final w = await restClient.auth.webRefresh(
          xRequestedWith: XRequestedWith.bakeryPos,
        );
        // Who is signed in may have changed rights since; keep it current.
        _currentSession = _fromWeb(w);
        _scheduleSilentRefresh(w.accessTokenExpiresAt);
        notifyListeners();
        completer.complete(w.accessToken);
        return w.accessToken;
      }
      final TokenPair pair = await restClient.auth.refreshToken(
        body: RefreshRequest(refreshToken: _currentSession!.refreshToken),
      );

      _currentSession = BackofficeSession(
        accessToken: pair.accessToken,
        refreshToken: pair.refreshToken,
        accessTokenExpiresAt: pair.accessTokenExpiresAt,
        refreshTokenExpiresAt: pair.refreshTokenExpiresAt,
        me: _currentSession!.me,
      );

      _scheduleSilentRefresh(pair.accessTokenExpiresAt);
      notifyListeners();
      completer.complete(pair.accessToken);
      return pair.accessToken;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        lastSignOut = BackofficeSignOutReason.expired;
        clearLocalSession();
      }
      completer.complete(null);
      return null;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  void clearLocalSession() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _idleTimer?.cancel();
    _idleTimer = null;
    _currentSession = null;
    notifyListeners();
  }

  /// A click, tap or key press. Restarts the inactivity count; cheap to call
  /// on every event (the timer is only replaced every few seconds).
  void noteActivity({bool force = false}) {
    final session = _currentSession;
    if (session == null || session.remember) {
      _idleTimer?.cancel();
      _idleTimer = null;
      return;
    }
    final now = _clock();
    if (!force && now.difference(_lastActivity) < const Duration(seconds: 5)) {
      return;
    }
    _lastActivity = now;
    _idleTimer?.cancel();
    _idleTimer = Timer(idleLimit, () {
      logout(reason: BackofficeSignOutReason.idle);
    });
  }

  Future<void> logout({
    BackofficeSignOutReason reason = BackofficeSignOutReason.user,
  }) async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _idleTimer?.cancel();
    _idleTimer = null;

    try {
      if (cookieSession) {
        await restClient.auth.webLogout(
          xRequestedWith: XRequestedWith.bakeryPos,
        );
      } else {
        await restClient.auth.logout();
      }
    } catch (_) {
      // Swallowed on logout
    } finally {
      _currentSession = null;
      lastSignOut = reason;
      notifyListeners();
    }
  }

  bool _isDisposed = false;

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _refreshTimer?.cancel();
    _idleTimer?.cancel();
    if (dio != null && _authInterceptor != null) {
      dio!.interceptors.remove(_authInterceptor);
    }
    super.dispose();
  }
}
