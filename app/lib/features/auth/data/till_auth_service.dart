import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/generated/models/login_response.dart';
import '../../../core/api/generated/models/pin_login_request.dart';
import '../../../core/api/generated/models/refresh_request.dart';
import '../../../core/api/generated/rest_client.dart';
import '../../../core/api/till_auth_interceptor.dart';
import '../../../core/edition/edition.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/sync/server_reachability.dart';
import '../../../core/storage/secure_storage.dart';
import '../domain/offline_pin_verifier.dart';
import '../domain/till_auth_state.dart';

final tillAuthServiceProvider = Provider<TillAuthService>((ref) {
  final dio = ref.watch(dioProvider);
  final restClient = ref.watch(restClientProvider);
  final database = ref.watch(tillDatabaseProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  final service = TillAuthService(
    restClient: restClient,
    dio: dio,
    database: database,
    secureStorage: secureStorage,
    verifier: const OfflinePinVerifier(),
  );
  ref.onDispose(service.dispose);
  return service;
});

final tillSessionProvider = NotifierProvider<TillSessionNotifier, TillSession?>(
  TillSessionNotifier.new,
);

class TillSessionNotifier extends Notifier<TillSession?> {
  @override
  TillSession? build() {
    final service = ref.watch(tillAuthServiceProvider);
    service.addListener(_onServiceChanged);
    ref.onDispose(() => service.removeListener(_onServiceChanged));
    return service.currentSession;
  }

  void _onServiceChanged() {
    state = ref.read(tillAuthServiceProvider).currentSession;
  }

  Future<TillSession> login({
    required StaffEntry staff,
    required String pin,
  }) async {
    final service = ref.read(tillAuthServiceProvider);
    final session = await service.loginWithPin(staff: staff, pin: pin);
    state = session;
    return session;
  }

  /// Light (M27): the roles changed on the tablet; take them again.
  Future<void> reloadLocalPermissions() async {
    await ref.read(tillAuthServiceProvider).reloadLocalPermissions();
    state = ref.read(tillAuthServiceProvider).currentSession;
  }

  /// Telling the server is a courtesy: without connection it must not keep
  /// the till waiting (the HTTP timeouts are 10 s each).
  Future<void> logout() async {
    final service = ref.read(tillAuthServiceProvider);
    await service.logout().timeout(
      pinOnlineBudget,
      onTimeout: service.clearLocalSession,
    );
    state = null;
  }

  Future<TillSession> reauthenticateOnline(String pin) async {
    final service = ref.read(tillAuthServiceProvider);
    final session = await service.reauthenticateOnline(pin);
    state = session;
    return session;
  }

  Future<List<String>> refreshPermissions() async {
    final service = ref.read(tillAuthServiceProvider);
    final perms = await service.refreshPermissions();
    state = service.currentSession;
    return perms;
  }
}

/// How long a PIN check waits for the server before it is done on the
/// tablet (see [TillAuthService.onlineLoginBudget]).
const pinOnlineBudget = Duration(seconds: 3);

/// How long it waits when the sync already found the server out of reach
/// (M31): just enough for a server that came back to answer.
const pinKnownOfflineBudget = Duration(milliseconds: 600);

/// Sign-in steps with their timing, to find where a sign-in waits on a
/// tablet (release builds too). Never logs the PIN or whether it matched.
void _trace(String step, Stopwatch sw) {
  debugPrint('[login] $step +${sw.elapsedMilliseconds}ms');
}

class TillAuthService extends ChangeNotifier {
  TillAuthService({
    required this.restClient,
    this.dio,
    required this.database,
    required this.secureStorage,
    this.verifier = const OfflinePinVerifier(),
    this.onlineLoginBudget = pinOnlineBudget,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    if (dio != null) {
      _authInterceptor = TillAuthInterceptor(
        dio: dio!,
        getAccessToken: () => _currentSession?.accessToken,
        isSessionOffline: () => _currentSession?.isOffline ?? false,
        refreshAccessToken: silentRefresh,
      );
      // Light (M27) turns requests away before anything else touches them.
      final light = dio!.interceptors.indexWhere(
        (i) => i is StandaloneInterceptor,
      );
      dio!.interceptors.insert(light + 1, _authInterceptor!);
    }
  }

  final RestClient restClient;
  final Dio? dio;
  final AppDatabase database;
  final SecureStorageService secureStorage;
  final OfflinePinVerifier verifier;

  /// How long a PIN sign-in or approval waits for the server before it checks the PIN
  /// on the tablet: a bad connection must not keep the cashier from
  /// selling (the 10 s HTTP timeouts are too long at the counter).
  final Duration onlineLoginBudget;
  final DateTime Function() _clock;

  TillAuthInterceptor? _authInterceptor;
  TillSession? _currentSession;
  Timer? _refreshTimer;
  Completer<String?>? _refreshCompleter;

  TillSession? get currentSession => _currentSession;

  Future<TillSession> loginWithPin({
    required StaffEntry staff,
    required String pin,
  }) async {
    final sw = Stopwatch()..start();
    _trace('start', sw);
    // If a different user is logging in, log out the previous user first.
    // Bounded: telling the server is a courtesy and must not hold up the
    // next cashier on a bad connection.
    if (_currentSession != null && _currentSession!.staff.id != staff.id) {
      await logout().timeout(pinOnlineBudget, onTimeout: clearLocalSession);
      _trace('previous user out', sw);
    }

    final now = _clock();

    // Check active local lockout
    final activeLockout = await database.getActiveLockout(staff.id, now);
    _trace('lockout checked', sw);
    if (activeLockout != null) {
      throw TillAuthLockoutException(activeLockout);
    }

    // The PIN is checked on the tablet while the server is asked (M31): the
    // check is slow on purpose, and waiting for the server first made a
    // sign-in without connection take the two one after the other.
    final localCheck = staff.offlinePinVerifier.isEmpty
        ? Future.value(false)
        : verifier.verify(pin, staff.offlinePinVerifier);
    final online = restClient.auth.pinLogin(
      body: PinLoginRequest(staffId: staff.id, pin: pin),
    );
    final budget = ServerReachability.recentlyUnreachable(now)
        ? pinKnownOfflineBudget
        : onlineLoginBudget;

    final LoginResponse response;
    try {
      response = await online.timeout(budget);
      _trace('server answered', sw);
    } on TimeoutException {
      // A timeout is "no connection" for brief 5.2. The answer may still
      // come: then it is taken (see [_takeLateAnswer]).
      _trace('server timed out', sw);
      final session = await _loginOffline(staff, pin, now, sw, localCheck);
      _takeLateAnswer(online, session);
      return session;
    } on DioException catch (e, st) {
      _trace('server error ${e.type.name} ${e.response?.statusCode}', sw);
      return _onLoginError(e, st, staff, pin, now, sw, localCheck);
    }
    await database.resetLockout(staff.id);
    await secureStorage.saveRefreshToken(response.refreshToken);

    final permissions = response.me.permissions
        .map((p) => p.json ?? p.name)
        .toList();

    final session = TillSession(
      staff: staff,
      permissions: permissions,
      isOffline: false,
      accessToken: response.accessToken,
      accessTokenExpiresAt: response.accessTokenExpiresAt,
    );

    _currentSession = session;
    _scheduleSilentRefresh(response.accessTokenExpiresAt);
    notifyListeners();
    return session;
  }

  Future<TillSession> _onLoginError(
    DioException e,
    StackTrace st,
    StaffEntry staff,
    String pin,
    DateTime now,
    Stopwatch sw,
    Future<bool> localCheck,
  ) async {
    {
      // Offline login only when the server cannot be reached (brief 5.2:
      // "no connection or a timeout"). A server that answers, even with an
      // error, never unlocks the offline path.
      if (isUnreachable(e)) {
        return _loginOffline(staff, pin, now, sw, localCheck);
      }

      final data = e.response?.data;
      final code = data is Map ? data['code']?.toString() : null;
      switch (code) {
        case 'DEVICE_REVOKED':
        case 'DEVICE_UNKNOWN':
          // The till interceptor handles revocation; rethrow without touching local database
          Error.throwWithStackTrace(e, st);
        case 'AUTH_INVALID_PIN':
          final lockedUntil = await database.recordFailedPinAttempt(
            staff.id,
            now,
          );
          if (lockedUntil != null) {
            throw TillAuthLockoutException(lockedUntil);
          }
          throw const TillAuthInvalidPinException();
        case 'AUTH_NOT_ALLOWED':
          throw const TillAuthNotAllowedException();
        case 'AUTH_LOCKED':
          DateTime? lockedUntil;
          if (data is Map && data['details'] is Map) {
            final timeStr = (data['details'] as Map)['lockedUntil'];
            if (timeStr is String) lockedUntil = DateTime.tryParse(timeStr);
          }
          lockedUntil ??= now.add(const Duration(minutes: 5));
          await database.setLockoutUntil(staff.id, lockedUntil);
          throw TillAuthLockoutException(lockedUntil);
        default:
          throw TillAuthGenericException(
            (data is Map && data['message'] is String)
                ? data['message'] as String
                : (code ?? e.message ?? 'HTTP ${e.response?.statusCode}'),
          );
      }
    }
  }

  static const _unreachableTypes = {
    DioExceptionType.connectionTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.connectionError,
  };

  /// No HTTP response at all: timeout or connection failure. Certificate
  /// errors are deliberately excluded.
  static bool isUnreachable(DioException e) {
    final status = e.response?.statusCode;
    // The proxy in front of the server answered for it: the server itself
    // is down or out of reach (502, 503, 504), which is no answer.
    if (status == 502 || status == 503 || status == 504) {
      return e.response?.data is! Map ||
          (e.response!.data as Map)['code'] == null;
    }
    return e.response == null &&
        (_unreachableTypes.contains(e.type) ||
            (e.type == DioExceptionType.unknown && e.error is SocketException));
  }

  /// Re-reads an offline session's permissions from the tablet, after a
  /// Light feature changed the roles (M27).
  Future<void> reloadLocalPermissions() async {
    final current = _currentSession;
    if (current == null || !current.isOffline) return;
    final permissions = await database.getPermissionsForRole(
      current.staff.role,
    );
    _currentSession = current.copyWith(permissions: permissions);
    notifyListeners();
  }

  Future<TillSession> _loginOffline(
    StaffEntry staff,
    String pin,
    DateTime now,
    Stopwatch sw, [
    Future<bool>? localCheck,
  ]) async {
    _trace('offline check starts', sw);
    final isValid =
        await (localCheck ?? verifier.verify(pin, staff.offlinePinVerifier));
    _trace('offline PIN checked', sw);
    if (!isValid) {
      final lockedUntil = await database.recordOfflinePinFailure(staff.id, now);
      if (lockedUntil != null) {
        throw TillAuthLockoutException(lockedUntil);
      }
      throw const TillAuthInvalidPinException();
    }

    await database.recordOfflineLoginSuccess(staff.id, now);
    final permissions = await database.getPermissionsForRole(staff.role);
    _trace('offline session ready (${permissions.length} permissions)', sw);
    final session = TillSession(
      staff: staff,
      permissions: permissions,
      isOffline: true,
    );
    _currentSession = session;
    notifyListeners();
    return session;
  }

  /// The server's answer to a sign-in that went ahead on the tablet (M31).
  /// A yes makes the same person's session an online one, with no new PIN;
  /// a no (wrong PIN, not allowed, locked) ends it, as the server's word
  /// always wins (brief 5.2). Nothing changes if someone else is signed in
  /// by then, or the server never answers.
  void _takeLateAnswer(Future<LoginResponse> online, TillSession offline) {
    online.then(
      (r) async {
        if (!identical(_currentSession, offline)) return;
        await database.resetLockout(offline.staff.id);
        await secureStorage.saveRefreshToken(r.refreshToken);
        if (!identical(_currentSession, offline)) return;
        _currentSession = TillSession(
          staff: offline.staff,
          permissions: r.me.permissions.map((p) => p.json ?? p.name).toList(),
          isOffline: false,
          accessToken: r.accessToken,
          accessTokenExpiresAt: r.accessTokenExpiresAt,
        );
        _scheduleSilentRefresh(r.accessTokenExpiresAt);
        debugPrint('[login] late server answer: online now');
        notifyListeners();
      },
      onError: (Object e) async {
        if (e is! DioException || isUnreachable(e)) return;
        if (!identical(_currentSession, offline)) return;
        final data = e.response?.data;
        final code = data is Map ? data['code']?.toString() : null;
        if (code != 'AUTH_INVALID_PIN' &&
            code != 'AUTH_NOT_ALLOWED' &&
            code != 'AUTH_LOCKED') {
          return;
        }
        debugPrint('[login] late server answer: refused ($code)');
        if (code == 'AUTH_LOCKED') {
          await database.setLockoutUntil(
            offline.staff.id,
            _clock().add(const Duration(minutes: 5)),
          );
        }
        if (identical(_currentSession, offline)) clearLocalSession();
      },
    );
  }

  Future<List<String>> refreshPermissions() async {
    final captured = _currentSession;
    if (captured == null) return [];

    if (!captured.isOffline && captured.accessToken != null) {
      try {
        final me = await restClient.auth.getMe();
        if (!identical(_currentSession, captured)) {
          return _currentSession?.permissions ?? [];
        }
        final permissions = me.permissions
            .map((p) => p.json ?? p.name)
            .toList();
        _currentSession = _currentSession!.copyWith(permissions: permissions);
        notifyListeners();
        return permissions;
      } on DioException catch (e) {
        if (!isUnreachable(e)) {
          rethrow;
        }
      }
    }

    if (!identical(_currentSession, captured)) {
      return _currentSession?.permissions ?? [];
    }

    final permissions = await database.getPermissionsForRole(
      captured.staff.role,
    );

    if (!identical(_currentSession, captured)) {
      return _currentSession?.permissions ?? [];
    }

    _currentSession = _currentSession!.copyWith(permissions: permissions);
    notifyListeners();
    return permissions;
  }

  void pauseForLock() {
    _refreshTimer?.cancel();
    if (_currentSession != null) {
      _currentSession = _currentSession!.copyWith(clearAccessToken: true);
      notifyListeners();
    }
  }

  void clearLocalSession() {
    _refreshTimer?.cancel();
    _currentSession = null;
    notifyListeners();
  }

  void _scheduleSilentRefresh(DateTime expiresAt) {
    _refreshTimer?.cancel();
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
    if (_currentSession == null || _currentSession!.isOffline) return null;
    final token = await secureStorage.getRefreshToken();
    if (token == null) {
      await logout();
      return null;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final res = await restClient.auth.refreshToken(
        body: RefreshRequest(refreshToken: token),
      );
      await secureStorage.saveRefreshToken(res.refreshToken);
      _currentSession = TillSession(
        staff: _currentSession!.staff,
        permissions: _currentSession!.permissions,
        isOffline: false,
        accessToken: res.accessToken,
        accessTokenExpiresAt: res.accessTokenExpiresAt,
      );
      _scheduleSilentRefresh(res.accessTokenExpiresAt);
      notifyListeners();
      completer.complete(res.accessToken);
      return res.accessToken;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await logout();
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

  Future<TillSession> reauthenticateOnline(String pin) async {
    if (_currentSession == null) {
      throw const TillAuthGenericException('No active session');
    }
    final previousSession = _currentSession!;
    final session = await loginWithPin(staff: previousSession.staff, pin: pin);
    if (session.isOffline) {
      _currentSession = previousSession;
      notifyListeners();
      throw const TillAuthGenericException('Still offline');
    }
    return session;
  }

  Future<void> logout() async {
    _refreshTimer?.cancel();
    if (_currentSession != null && !_currentSession!.isOffline) {
      try {
        if (_currentSession!.accessToken == null) {
          await silentRefresh();
        }
        await restClient.auth.logout();
      } catch (_) {}
    }
    _refreshTimer?.cancel();
    _currentSession = null;
    await secureStorage.deleteRefreshToken();
    notifyListeners();
  }

  bool _isDisposed = false;

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _refreshTimer?.cancel();
    if (_authInterceptor != null && dio != null) {
      dio!.interceptors.remove(_authInterceptor);
    }
    super.dispose();
  }
}
