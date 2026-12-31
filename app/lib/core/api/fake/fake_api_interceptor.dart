import 'package:dio/dio.dart';

import 'fake_catalog.dart';

class FakeApiInterceptor extends Interceptor {
  FakeApiInterceptor({this.latency = Duration.zero});

  final Duration latency;

  /// Tutorials seen (M31).
  final Map<String, String> fakeTutorials = {};

  // In-memory mock state
  final String branchId1 = '0192e2b0-0001-7000-8000-000000000001';
  final String branchId2 = '0192e2b0-0002-7000-8000-000000000002';
  final String ownerId = '0192e2b0-0010-7000-8000-000000000010';
  final String managerId = '0192e2b0-0020-7000-8000-000000000020';
  final String cashierId = '0192e2b0-0030-7000-8000-000000000030';
  final String bakerId = '0192e2b0-0040-7000-8000-000000000040';
  final String deviceId = '0192e2b0-0100-7000-8000-000000000100';

  String? currentStaffId;
  String? currentStaffRole;
  List<String>? currentStaffPermissions;
  bool rejectRefresh = false;

  /// The back office session cookie, as the browser would hold it; null
  /// when signed out. Survives "reloads" that build a new service.
  Map<String, dynamic>? webSession;
  int webRefreshes = 0;
  bool expireAccessToken = false;

  /// Simulates a server that cannot be reached: every call fails with a
  /// connection error, as when the till has no network.
  bool offline = false;

  /// Catalog and sync routes (M2), sharing this fake's branches.
  late final FakeCatalog catalog = FakeCatalog(
    branchIds: [branchId1, branchId2],
    deviceId: deviceId,
  );

  late final List<Map<String, dynamic>> branches = [
    {
      'id': branchId1,
      'code': 'SUC1',
      'name': 'Sucursal Centro',
      'address': 'Av. Juárez 100',
      'timezone': 'America/Mexico_City',
      'isActive': true,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    },
    {
      'id': branchId2,
      'code': 'SUC2',
      'name': 'Sucursal Norte',
      'address': 'Blvd. Diaz Ordaz 200',
      'timezone': 'America/Mexico_City',
      'isActive': true,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    },
  ];

  late final List<Map<String, dynamic>> devices = [
    {
      'id': deviceId,
      'branchId': branchId1,
      'name': 'Caja 1',
      'type': 'TILL',
      'status': 'ACTIVE',
      'tillNumber': 1,
      'folioPrefix': 'SUC1-01',
      'lastSeenAt': '2026-10-25T13:05:00.000Z',
      'createdAt': '2026-10-01T00:00:00.000Z',
    },
  ];

  late final List<Map<String, dynamic>> staff = [
    {
      'id': ownerId,
      'fullName': 'Fernando Dueño',
      'displayName': 'Fernando',
      'role': 'OWNER',
      'email': 'owner@bakery.com',
      'branchIds': [branchId1, branchId2],
      'isActive': true,
      'hasPassword': true,
      'createdAt': '2026-10-01T00:00:00.000Z',
      'updatedAt': '2026-10-01T00:00:00.000Z',
    },
    {
      'id': cashierId,
      'fullName': 'Ana Pérez',
      'displayName': 'Ana',
      'role': 'CASHIER',
      'branchIds': [branchId1],
      'isActive': true,
      'hasPassword': false,
      'createdAt': '2026-10-01T00:00:00.000Z',
      'updatedAt': '2026-10-01T00:00:00.000Z',
    },
  ];

  /// The ticket settings (M28), never saved until a PUT.
  Map<String, dynamic> receiptSettings = {
    'design': 'classic',
    'tradeName': '',
    'legalName': '',
    'rfc': '',
    'address': '',
    'phone': '',
    'footer': '',
    'qrUrl': '',
    'logo': null,
    'updatedAt': null,
  };

  /// The bodies of every save, for tests.
  final List<Map<String, dynamic>> receiptPuts = [];

  /// Caja sin PIN (30 Dec 2026): the owner's rules, and the movements made
  /// without a PIN with how each was reviewed.
  Map<String, dynamic> cashSettings = {
    'cashInNoPin': true,
    'cashOutNoPinLimitCents': 100000,
    'safeDropNoPin': true,
    'bankDropNoPin': true,
    'allowUrgent': true,
    'mermaPieceLimit': 20,
    'mermaValueLimitCents': 20000,
    'updatedAt': null,
  };
  final List<Map<String, dynamic>> cashSettingsPuts = [];
  final List<Map<String, dynamic>> noPinMovements = [];
  final List<Map<String, dynamic>> noPinReviews = [];

  /// Each branch's own ticket (M28) and what was saved, in order.
  final Map<String, Map<String, dynamic>> branchReceipts = {};
  final List<Map<String, dynamic>> branchReceiptPuts = [];

  late final List<Map<String, dynamic>> auditLog = [
    {
      'id': '0192e2b0-0a00-7000-8000-000000000003',
      'occurredAt': '2026-10-25T15:10:00.000Z',
      'action': 'staff.pin_changed',
      'branchId': branchId1,
      'actorStaffId': ownerId,
      'entityType': 'staff',
      'entityId': cashierId,
      'data': <String, dynamic>{},
    },
    {
      'id': '0192e2b0-0a00-7000-8000-000000000002',
      'occurredAt': '2026-10-25T14:00:00.000Z',
      'action': 'auth.approval_granted',
      'branchId': branchId1,
      'deviceId': deviceId,
      'actorStaffId': cashierId,
      'approverStaffId': ownerId,
      'data': {'permission': 'sale.refund'},
    },
    {
      'id': '0192e2b0-0a00-7000-8000-000000000001',
      'occurredAt': '2026-10-25T13:00:00.000Z',
      'action': 'device.created',
      'branchId': branchId1,
      'actorStaffId': ownerId,
      'entityType': 'device',
      'entityId': deviceId,
      'data': {'name': 'Caja 1'},
    },
  ];

  Map<String, dynamic> _publicStaff(Map<String, dynamic> s) =>
      Map<String, dynamic>.from(s);

  /// The next till number of a branch and its folio prefix, like the
  /// server's trigger: `SUC1-02` for the second till of SUC1.
  Map<String, dynamic> _nextTill(Object? branchId) {
    final n =
        devices
            .where((d) => d['branchId'] == branchId && d['type'] == 'TILL')
            .length +
        1;
    final code = branches.firstWhere((b) => b['id'] == branchId)['code'];
    return {
      'tillNumber': n,
      'folioPrefix': '$code-${n.toString().padLeft(2, '0')}',
    };
  }

  Map<String, dynamic> _enrollment(Map<String, dynamic> device) => {
    'device': device,
    'enrollmentCode': 'K7M2XQ9P',
    'expiresAt': DateTime.now()
        .toUtc()
        .add(const Duration(minutes: 30))
        .toIso8601String(),
  };

  /// Who signs in with [email] and the token pair, as the server answers.
  Map<String, dynamic> _passwordLoginData(String email) {
    var staffId = ownerId;
    var fullName = 'Fernando Dueño';
    var displayName = 'Fernando';
    var role = 'OWNER';
    var perms = [
      'staff.manage',
      'devices.manage',
      'branches.manage',
      'audit.view',
      'sale.create',
      'catalog.manage',
      'catalog.cost',
      'reports.branch',
      'settings.manage',
    ];

    if (email == 'manager@panaderia.com') {
      staffId = managerId;
      fullName = 'Gerente Carlos';
      displayName = 'Carlos';
      role = 'BRANCH_MANAGER';
      perms = ['devices.manage', 'branches.manage', 'sale.create'];
    } else if (email == 'cashier@panaderia.com') {
      staffId = cashierId;
      fullName = 'Cajero Ana';
      displayName = 'Ana';
      role = 'CASHIER';
      perms = ['sale.create'];
    }
    return {
      'accessToken': 'fake-backoffice-access-token-jwt',
      'accessTokenExpiresAt': DateTime.now()
          .add(const Duration(minutes: 15))
          .toUtc()
          .toIso8601String(),
      'refreshToken': 'fake-backoffice-refresh-token',
      'refreshTokenExpiresAt': DateTime.now()
          .add(const Duration(hours: 12))
          .toUtc()
          .toIso8601String(),
      'me': {
        'staff': {
          'id': staffId,
          'fullName': fullName,
          'displayName': displayName,
          'role': role,
          'email': email,
          'branchIds': [branchId1, branchId2],
          'isActive': true,
          'hasPassword': true,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
        'permissions': perms,
        'deviceId': null,
      },
    };
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }

    final path = options.path;
    final method = options.method.toUpperCase();

    if (offline) {
      return handler.reject(
        DioException.connectionError(
          requestOptions: options,
          reason: 'fake server is offline',
        ),
      );
    }

    void ok(Object? data, {int status = 200}) => handler.resolve(
      Response(requestOptions: options, statusCode: status, data: data),
    );
    void fail(int status, String code, String message) => handler.reject(
      DioException(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: status,
          data: {'code': code, 'message': message},
        ),
      ),
    );

    final token = options.headers['X-Device-Token'] as String?;
    if (token == 'revoked-token') {
      return handler.reject(
        DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 401,
            data: {
              'code': 'DEVICE_REVOKED',
              'message': 'Device token has been revoked',
            },
          ),
        ),
      );
    }
    if (token == 'unknown-token') {
      return handler.reject(
        DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 401,
            data: {
              'code': 'DEVICE_UNKNOWN',
              'message': 'Device token is unknown',
            },
          ),
        ),
      );
    }

    final authHeader = options.headers['Authorization'] as String?;
    if (expireAccessToken &&
        authHeader != null &&
        !path.endsWith('/v1/auth/refresh') &&
        !path.endsWith('/v1/auth/password-login')) {
      return handler.reject(
        DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 401,
            data: {
              'code': 'AUTH_TOKEN_EXPIRED',
              'message': 'Access token expired',
            },
          ),
        ),
        true,
      );
    }

    // Caja sin PIN (30 Dec 2026).
    if (path.endsWith('/v1/cash/settings') && method == 'PUT') {
      final body = Map<String, dynamic>.from(options.data as Map);
      cashSettingsPuts.add(body);
      cashSettings = {
        ...cashSettings,
        ...body,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      };
      return ok(cashSettings);
    }
    if ((path.endsWith('/v1/cash/settings') ||
            path.endsWith('/v1/cash/settings/admin')) &&
        method == 'GET') {
      return ok(cashSettings);
    }
    final noPinReview = RegExp(r'/v1/cash/no-pin/([^/]+)/review$')
        .firstMatch(path);
    if (noPinReview != null && method == 'POST') {
      final id = noPinReview.group(1)!;
      final i = noPinMovements.indexWhere((m) => m['id'] == id);
      if (i < 0) {
        return ok({'code': 'NOT_FOUND', 'message': 'Not found'}, status: 404);
      }
      if (noPinMovements[i]['reviewedAt'] != null) {
        return ok({
          'code': 'ALREADY_REVIEWED',
          'message': 'Already reviewed',
        }, status: 409);
      }
      final body = Map<String, dynamic>.from(options.data as Map);
      noPinReviews.add({'id': id, ...body});
      noPinMovements[i] = {
        ...noPinMovements[i],
        'state': body['outcome'],
        'reviewNote': body['note'],
        'reviewedAt': DateTime.now().toUtc().toIso8601String(),
        'reviewedByName': 'Dueña',
      };
      return ok(noPinMovements[i]);
    }
    if (path.endsWith('/v1/cash/no-pin') && method == 'GET') {
      const open = {'URGENT', 'PENDING'};
      final all = options.queryParameters['status'] == 'all';
      return ok({
        'items': [
          for (final m in noPinMovements)
            if (all || m['reviewedAt'] == null) m,
        ],
        'pendingCount': noPinMovements
            .where((m) => open.contains(m['state']))
            .length,
      });
    }

    // Ticket settings (M28): one record; the logo is kept only if sent.
    if (path.endsWith('/v1/receipt/settings') && method == 'PUT') {
      final body = Map<String, dynamic>.from(options.data as Map);
      receiptPuts.add(body);
      receiptSettings = {
        ...receiptSettings,
        ...body,
        if (!body.containsKey('logo')) 'logo': receiptSettings['logo'],
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      };
      return ok(receiptSettings);
    }
    if (path.endsWith('/v1/receipt/settings/admin') && method == 'GET') {
      return ok(receiptSettings);
    }
    if (path.endsWith('/v1/receipt/settings') && method == 'GET') {
      final since = options.queryParameters['since'];
      if (since != null && since == receiptSettings['updatedAt']) {
        return ok(null, status: 204);
      }
      return ok(receiptSettings);
    }

    final branchTicket = RegExp(r'/v1/receipt/branches/([^/]+)$')
        .firstMatch(path);
    if (branchTicket != null) {
      final id = branchTicket.group(1)!;
      if (method == 'PUT') {
        final body = Map<String, dynamic>.from(options.data as Map);
        branchReceiptPuts.add({...body, 'branchId': id});
        final was = branchReceipts[id] ?? const <String, dynamic>{};
        branchReceipts[id] = {
          ...was,
          ...body,
          if (!body.containsKey('logo')) 'logo': was['logo'],
        };
      }
      final b = branches.firstWhere(
        (x) => x['id'] == id,
        orElse: () => {'id': id, 'name': 'Sucursal'},
      );
      final own = branchReceipts[id] ?? const <String, dynamic>{};
      final style = own['ownStyle'] == true;
      return ok({
        'branchId': id,
        'name': b['name'],
        'address': own['address'] ?? b['address'] ?? '',
        'phone': own['phone'] ?? '',
        'tradeName': own['tradeName'],
        'footer': own['footer'],
        'ownStyle': style,
        'design': style ? own['design'] : receiptSettings['design'],
        'qrUrl': style ? own['qrUrl'] ?? '' : receiptSettings['qrUrl'],
        'logo': style ? own['logo'] : receiptSettings['logo'],
        'company': receiptSettings,
      });
    }

    // 1. /health
    if (path.endsWith('/health') && method == 'GET') {
      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {'status': 'ok', 'database': 'ok', 'version': '0.1.0-m1'},
        ),
      );
    }

    // 2. /v1/devices/activate
    if (path.endsWith('/v1/devices/activate') && method == 'POST') {
      final body = options.data as Map<String, dynamic>? ?? {};
      final code = body['enrollmentCode'] as String? ?? '';

      if (code == 'EXPIRED1' ||
          code == 'USEDCODE' ||
          code == 'USED2345' ||
          code == 'EXPR2345') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 410,
              data: {
                'code': 'DEVICE_CODE_INVALID',
                'message': 'Code already used or expired',
              },
            ),
          ),
        );
      }

      if (code == 'RATELMT2') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 429,
              data: {
                'code': 'RATE_LIMITED',
                'message': 'Too many attempts, please wait',
              },
            ),
          ),
        );
      }

      if (code == 'BADCD234') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 400,
              data: {
                'code': 'VALIDATION_FAILED',
                'message': 'Enrollment code format is invalid',
              },
            ),
          ),
        );
      }

      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'device': {
              'id': deviceId,
              'branchId': branchId1,
              'name': 'Caja 1',
              'type': 'TILL',
              'status': 'ACTIVE',
              'tillNumber': 1,
              'folioPrefix': 'SUC1-01',
              'createdAt': DateTime.now().toUtc().toIso8601String(),
            },
            'deviceToken': 'fake-device-token-secret-32-bytes',
            'branch': {
              'id': branchId1,
              'code': 'SUC1',
              'name': 'Sucursal Centro',
              'timezone': 'America/Mexico_City',
              'isActive': true,
              'createdAt': DateTime.now().toUtc().toIso8601String(),
              'updatedAt': DateTime.now().toUtc().toIso8601String(),
            },
          },
        ),
      );
    }

    // 3. /v1/devices/me/staff
    if (path.endsWith('/v1/devices/me/staff') && method == 'GET') {
      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'branchId': branchId1,
            'folioPrefix': 'SUC1-01',
            'saleSettings': {
              'discountLimitBp': 1000,
              'cashVarianceFlagCents': 5000,
            },
            'generatedAt': DateTime.now().toUtc().toIso8601String(),
            'staff': [
              {
                'id': managerId,
                'displayName': 'Carlos (Gerente)',
                'role': 'BRANCH_MANAGER',
                'offlinePinVerifier': r'$argon2id$v=19$m=65536,t=3,p=1$dGVzdHNhbHQxMjM0$a3eQTmzY2EF7EnnZVEMeIqJEhBxWE2OCvFk+kud2a/4',
                'pinUpdatedAt': DateTime.now().toUtc().toIso8601String(),
              },
              {
                'id': cashierId,
                'displayName': 'Ana (Cajera)',
                'role': 'CASHIER',
                'offlinePinVerifier': r'$argon2id$v=19$m=65536,t=3,p=1$dGVzdHNhbHQxMjM0$a3eQTmzY2EF7EnnZVEMeIqJEhBxWE2OCvFk+kud2a/4',
                'pinUpdatedAt': DateTime.now().toUtc().toIso8601String(),
              },
              {
                'id': bakerId,
                'displayName': 'Beto (Panadero)',
                'role': 'BAKER',
                'offlinePinVerifier': r'$argon2id$v=19$m=65536,t=3,p=1$dGVzdHNhbHQxMjM0$a3eQTmzY2EF7EnnZVEMeIqJEhBxWE2OCvFk+kud2a/4',
                'pinUpdatedAt': DateTime.now().toUtc().toIso8601String(),
              },
            ],
            'roles': {
              'OWNER': [
                'sale.create',
                'sale.void_line_before_payment',
                'sale.void_after_payment',
                'sale.refund',
                'sale.discount_within_limit',
                'sale.discount_over_limit',
                'cash.open_shift',
                'cash.close_shift',
                'cash.movement',
                'cash.open_drawer_no_sale',
                'stock.production_entry',
                'stock.waste',
                'stock.count_adjust',
                'stock.transfer',
                'orders.manage',
                'orders.pickup',
                'oven.intake_pickup',
                'oven.board',
                'catalog.manage',
                'staff.manage',
                'devices.manage',
                'branches.manage',
                'reports.branch',
                'reports.all',
                'audit.view',
                'settings.manage',
              ],
              'BRANCH_MANAGER': [
                'sale.create',
                'sale.void_line_before_payment',
                'sale.void_after_payment',
                'sale.refund',
                'sale.discount_within_limit',
                'sale.discount_over_limit',
                'cash.open_shift',
                'cash.close_shift',
                'cash.movement',
                'cash.open_drawer_no_sale',
                'stock.production_entry',
                'stock.waste',
                'stock.count_adjust',
                'stock.transfer',
                'orders.manage',
                'orders.pickup',
                'oven.intake_pickup',
                'oven.board',
                'reports.branch',
              ],
              'CASHIER': [
                'sale.create',
                'sale.void_line_before_payment',
                'sale.discount_within_limit',
                'cash.open_shift',
                'cash.close_shift',
                'orders.manage',
                'orders.pickup',
                'oven.intake_pickup',
              ],
              'BAKER': ['stock.production_entry', 'stock.waste', 'oven.board'],
            },
          },
        ),
      );
    }

    // 4. /v1/auth/pin-login
    if (path.endsWith('/v1/auth/pin-login') && method == 'POST') {
      final body = options.data as Map<String, dynamic>? ?? {};
      final pin = body['pin'] as String? ?? '';
      final staffId = body['staffId'] as String? ?? '';

      if (pin == '999999') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 423,
              data: {
                'code': 'AUTH_LOCKED',
                'message': 'Account locked due to 5 failed attempts',
                'details': {
                  'lockedUntil': DateTime.now()
                      .add(const Duration(minutes: 5))
                      .toUtc()
                      .toIso8601String(),
                },
              },
            ),
          ),
        );
      }

      if (pin == '0000' || staffId == 'not-allowed-id') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 401,
              data: {
                'code': 'AUTH_NOT_ALLOWED',
                'message': 'Staff member is not allowed on this device',
              },
            ),
          ),
        );
      }

      if (pin != '1234') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 401,
              data: {'code': 'AUTH_INVALID_PIN', 'message': 'Invalid PIN'},
            ),
          ),
        );
      }

      final role = staffId == managerId
          ? 'BRANCH_MANAGER'
          : staffId == bakerId
          ? 'BAKER'
          : 'CASHIER';

      final permissions = role == 'BRANCH_MANAGER'
          ? [
              'sale.create',
              'sale.void_line_before_payment',
              'sale.void_after_payment',
              'sale.refund',
              'sale.discount_within_limit',
              'sale.discount_over_limit',
              'cash.open_shift',
              'cash.close_shift',
              'cash.movement',
              'cash.open_drawer_no_sale',
              'stock.production_entry',
              'stock.waste',
              'stock.count_adjust',
              'stock.transfer',
              'orders.manage',
              'orders.pickup',
              'oven.intake_pickup',
              'oven.board',
              'reports.branch',
            ]
          : role == 'BAKER'
          ? ['stock.production_entry', 'stock.waste', 'oven.board']
          : [
              'sale.create',
              'sale.void_line_before_payment',
              'sale.discount_within_limit',
              'cash.open_shift',
              'cash.close_shift',
              'orders.manage',
              'orders.pickup',
              'oven.intake_pickup',
            ];

      currentStaffId = staffId;
      currentStaffRole = role;
      currentStaffPermissions = permissions;

      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'accessToken': 'fake-access-token-jwt',
            'accessTokenExpiresAt': DateTime.now()
                .add(const Duration(minutes: 15))
                .toUtc()
                .toIso8601String(),
            'refreshToken': 'fake-refresh-token',
            'refreshTokenExpiresAt': DateTime.now()
                .add(const Duration(hours: 12))
                .toUtc()
                .toIso8601String(),
            'me': {
              'staff': {
                'id': staffId,
                'fullName': 'Empleado $role',
                'displayName': 'Empleado',
                'role': role,
                'branchIds': [branchId1],
                'isActive': true,
                'hasPassword': false,
                'createdAt': DateTime.now().toUtc().toIso8601String(),
                'updatedAt': DateTime.now().toUtc().toIso8601String(),
              },
              'permissions': permissions,
              'deviceId': deviceId,
            },
          },
        ),
      );
    }

    // 4b. /v1/auth/refresh
    if (path.endsWith('/v1/auth/refresh') && method == 'POST') {
      final body = options.data as Map<String, dynamic>? ?? {};
      final refreshToken = body['refreshToken'] as String? ?? '';
      if (rejectRefresh ||
          refreshToken.isEmpty ||
          refreshToken == 'invalid-token') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 401,
              data: {
                'code': 'AUTH_REFRESH_INVALID',
                'message': 'Refresh token is invalid or expired',
              },
            ),
          ),
        );
      }
      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'accessToken': 'fake-refreshed-jwt',
            'accessTokenExpiresAt': DateTime.now()
                .add(const Duration(minutes: 15))
                .toUtc()
                .toIso8601String(),
            'refreshToken': 'fake-new-refresh-token',
            'refreshTokenExpiresAt': DateTime.now()
                .add(const Duration(hours: 12))
                .toUtc()
                .toIso8601String(),
          },
        ),
      );
    }

    // 4c. /v1/auth/logout
    if (path.endsWith('/v1/auth/logout') && method == 'POST') {
      final authHeader = options.headers['Authorization'] as String?;
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 401,
              data: {
                'code': 'AUTH_REQUIRED',
                'message': 'Authentication required',
              },
            ),
          ),
        );
      }
      return handler.resolve(
        Response(requestOptions: options, statusCode: 204),
      );
    }

    // 4d. /v1/auth/web/*: the back office in a browser. The "cookie" is
    // [webSession], kept here as the browser would keep it.
    if (path.contains('/v1/auth/web/') && method == 'POST') {
      Future<void> reject(int status, String code) async => handler.reject(
        DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: status,
            data: {'code': code, 'message': code},
          ),
        ),
      );
      if ('${options.headers['X-Requested-With']}' != 'BakeryPOS') {
        return reject(403, 'AUTH_CLIENT_REQUIRED');
      }
      Map<String, dynamic> session(
        Map<String, dynamic> login,
        bool remember,
      ) => {
        'accessToken': login['accessToken'],
        'accessTokenExpiresAt': login['accessTokenExpiresAt'],
        'sessionExpiresAt': DateTime.now()
            .add(remember ? const Duration(days: 7) : const Duration(hours: 12))
            .toUtc()
            .toIso8601String(),
        'remember': remember,
        'me': login['me'],
      };
      if (path.endsWith('/v1/auth/web/login')) {
        final body = options.data as Map<String, dynamic>? ?? {};
        if (body['password'] != 'Admin123456!') {
          return reject(401, 'AUTH_INVALID_CREDENTIALS');
        }
        final remember = body['remember'] == true;
        webSession = session(
          _passwordLoginData(body['email'] as String? ?? ''),
          remember,
        );
        return handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: webSession),
        );
      }
      if (path.endsWith('/v1/auth/web/refresh')) {
        final current = webSession;
        if (current == null || rejectRefresh) {
          webSession = null;
          return reject(401, 'AUTH_REFRESH_INVALID');
        }
        webRefreshes++;
        return handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {...current, 'accessToken': 'fake-refreshed-jwt'},
          ),
        );
      }
      if (path.endsWith('/v1/auth/web/logout')) {
        webSession = null;
        return handler.resolve(
          Response(requestOptions: options, statusCode: 204),
        );
      }
    }

    // 5. /v1/auth/password-login
    if (path.endsWith('/v1/auth/password-login') && method == 'POST') {
      final body = options.data as Map<String, dynamic>? ?? {};
      final email = body['email'] as String? ?? '';
      final password = body['password'] as String? ?? '';

      if (email == 'locked@panaderia.com') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 423,
              data: {
                'code': 'AUTH_LOCKED',
                'message': 'Account is locked',
                'details': {
                  'lockedUntil': DateTime.now()
                      .add(const Duration(minutes: 15))
                      .toUtc()
                      .toIso8601String(),
                },
              },
            ),
          ),
        );
      }

      if (password != 'Admin123456!') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 401,
              data: {
                'code': 'AUTH_INVALID_CREDENTIALS',
                'message': 'Invalid credentials',
              },
            ),
          ),
        );
      }

      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: _passwordLoginData(email),
        ),
      );
    }

    // 5b. /v1/auth/approvals
    if (path.endsWith('/v1/auth/approvals') && method == 'POST') {
      final body = options.data as Map<String, dynamic>? ?? {};
      final approverStaffId = body['approverStaffId'] as String? ?? '';
      final pin = body['pin'] as String? ?? '';
      final action = body['action'] as String? ?? '';

      if (pin == 'locked') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 423,
              data: {
                'code': 'AUTH_LOCKED',
                'message': 'Approver is locked',
                'details': {
                  'lockedUntil': DateTime.now()
                      .add(const Duration(minutes: 5))
                      .toUtc()
                      .toIso8601String(),
                },
              },
            ),
          ),
        );
      }

      if (pin != '1234') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 401,
              data: {'code': 'AUTH_INVALID_PIN', 'message': 'Invalid PIN'},
            ),
          ),
        );
      }

      if (approverStaffId == cashierId &&
          action == 'cash.open_drawer_no_sale') {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 403,
              data: {
                'code': 'PERMISSION_DENIED',
                'message': 'Approver lacks permission',
              },
            ),
          ),
        );
      }

      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 201,
          data: {
            'approvalToken': 'fake-approval-token-xyz',
            'expiresAt': DateTime.now()
                .add(const Duration(minutes: 2))
                .toUtc()
                .toIso8601String(),
            'approverStaffId': approverStaffId,
            'action': action,
          },
        ),
      );
    }

    // The free download page.
    if (path.endsWith('/v1/app-update/latest') && method == 'GET') {
      return handler.resolve(
        Response(
          requestOptions: options,
          data: {
            'latest': {
              'versionName': '1.1.7',
              'versionCode': 9,
              'sizeBytes': 29000000,
              'sha256': 'a' * 64,
              'createdAt': '2026-12-22T20:00:00Z',
            },
          },
        ),
      );
    }

    // The licence (device places).
    if (path.endsWith('/v1/devices/license') && method == 'GET') {
      return handler.resolve(
        Response(
          requestOptions: options,
          data: {
            'valid': true,
            'problem': null,
            'customer': 'Panadería de prueba',
            'tills': 2,
            'tillsUsed': 1,
            'productionDevices': null,
            'productionUsed': 0,
          },
        ),
      );
    }

    // Tutorials (M31).
    if (path.endsWith('/v1/me/tutorials') && method == 'GET') {
      return handler.resolve(
        Response(requestOptions: options, data: {'seen': fakeTutorials}),
      );
    }
    if (path.contains('/v1/tutorials/') &&
        path.endsWith('/staff') &&
        method == 'GET') {
      // The demo has only the signed-in person's own record.
      return handler.resolve(
        Response(requestOptions: options, data: {'seen': <String, String>{}}),
      );
    }
    if (path.contains('/v1/me/tutorials/') && method == 'PUT') {
      final key = path.split('/').last;
      final body = options.data as Map<String, dynamic>? ?? {};
      if (body['seen'] == false) {
        fakeTutorials.remove(key);
      } else {
        fakeTutorials[key] = DateTime.now().toUtc().toIso8601String();
      }
      return handler.resolve(
        Response(requestOptions: options, data: {'seen': fakeTutorials}),
      );
    }

    // 6. /v1/me
    if (path.endsWith('/v1/me') && method == 'GET') {
      final authHeader = options.headers['Authorization'] as String?;
      final isTillStaff = authHeader == 'Bearer fake-access-token-jwt';
      final role = isTillStaff ? (currentStaffRole ?? 'CASHIER') : 'OWNER';
      final staffId = isTillStaff ? (currentStaffId ?? cashierId) : ownerId;
      final permissions = isTillStaff
          ? (currentStaffPermissions ??
                [
                  'sale.create',
                  'sale.discount_within_limit',
                  'cash.open_shift',
                  'cash.close_shift',
                  'orders.manage',
                  'orders.pickup',
                  'oven.intake_pickup',
                ])
          : [
              'staff.manage',
              'devices.manage',
              'branches.manage',
              'audit.view',
              'sale.create',
              'catalog.manage',
              'settings.manage',
            ];
      final isOwner = role == 'OWNER';

      return handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'staff': {
              'id': staffId,
              'fullName': isOwner ? 'Fernando Dueño' : 'Empleado $role',
              'displayName': isOwner ? 'Fernando' : 'Empleado',
              'role': role,
              'email': isOwner ? 'owner@bakery.com' : null,
              'branchIds': isOwner ? [branchId1, branchId2] : [branchId1],
              'isActive': true,
              'hasPassword': isOwner,
              'createdAt': DateTime.now().toUtc().toIso8601String(),
              'updatedAt': DateTime.now().toUtc().toIso8601String(),
            },
            'permissions': permissions,
            'deviceId': isOwner ? null : deviceId,
          },
        ),
      );
    }

    // 7. /v1/branches
    if (path.endsWith('/v1/branches') && method == 'GET') {
      return handler.resolve(
        Response(requestOptions: options, statusCode: 200, data: branches),
      );
    }

    if (path.endsWith('/v1/branches') && method == 'POST') {
      final body = options.data as Map<String, dynamic>? ?? {};
      final code = body['code'] as String?;
      final name = body['name'] as String?;

      if (name == 'Trigger400' ||
          code == null ||
          name == null ||
          !RegExp(r'^[A-Z0-9]{2,10}$').hasMatch(code)) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 400,
              data: {
                'code': 'VALIDATION_FAILED',
                'message': 'Code must be 2-10 uppercase alphanumeric chars',
              },
            ),
          ),
        );
      }

      if (branches.any((b) => b['code'] == code)) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 409,
              data: {
                'code': 'CONFLICT',
                'message': 'Branch code already in use',
              },
            ),
          ),
        );
      }

      final newBranch = {
        'id':
            '0192e2b0-000${branches.length + 1}-7000-8000-00000000000${branches.length + 1}',
        'code': code,
        'name': name,
        'address': body['address'],
        'timezone': body['timezone'] ?? 'America/Mexico_City',
        'isActive': true,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      };
      branches.add(newBranch);
      return handler.resolve(
        Response(requestOptions: options, statusCode: 201, data: newBranch),
      );
    }

    if (path.contains('/v1/branches/') && method == 'PATCH') {
      final branchId = path.split('/v1/branches/').last.split('?').first;
      final body = options.data as Map<String, dynamic>? ?? {};

      final index = branches.indexWhere((b) => b['id'] == branchId);
      if (index == -1) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 404,
              data: {'code': 'NOT_FOUND', 'message': 'Branch not found'},
            ),
          ),
        );
      }

      final updated = Map<String, dynamic>.from(branches[index]);
      if (body.containsKey('name')) updated['name'] = body['name'];
      if (body.containsKey('address')) updated['address'] = body['address'];
      if (body.containsKey('timezone')) updated['timezone'] = body['timezone'];
      if (body.containsKey('isActive')) updated['isActive'] = body['isActive'];
      updated['updatedAt'] = DateTime.now().toUtc().toIso8601String();
      branches[index] = updated;

      return handler.resolve(
        Response(requestOptions: options, statusCode: 200, data: updated),
      );
    }

    // 8. /v1/devices (admin)
    if (path.endsWith('/v1/sync/overview') && method == 'GET') {
      return ok({
        'at': DateTime.now().toUtc().toIso8601String(),
        'tills': [
          for (final d in devices)
            if (d['status'] == 'ACTIVE')
              {
                'deviceId': d['id'],
                'name': d['name'],
                'type': d['type'] ?? 'TILL',
                'branchId': d['branchId'],
                'branchName': 'Sucursal Centro',
                'health': 'ONLINE',
                'lastSeenAt': d['lastSeenAt'],
                'lastPushAt': d['lastSeenAt'],
                'pendingRecords': 0,
                'pendingReportedAt': d['lastSeenAt'],
                ...?catalog.syncTills[d['id']],
              },
        ],
        'last24h': {
          'byType': [
            {'type': 'sale.completed', 'applied': 12, 'quarantined': 0},
          ],
          'byHour': <Object>[],
        },
        'quarantine': {
          'open': catalog.quarantine
              .where((q) => q['resolvedAt'] == null)
              .length,
          'resolved': catalog.quarantine
              .where((q) => q['resolvedAt'] != null)
              .length,
        },
      });
    }
    if (path.endsWith('/v1/devices') && method == 'GET') {
      final branch = options.queryParameters['branchId'];
      return ok([
        for (final d in devices)
          if (branch == null || d['branchId'] == branch) d,
      ]);
    }

    if (path.endsWith('/v1/devices') && method == 'POST') {
      final body = options.data as Map<String, dynamic>? ?? {};
      final branch = branches.firstWhere(
        (b) => b['id'] == body['branchId'],
        orElse: () => <String, dynamic>{},
      );
      if (branch.isEmpty || branch['isActive'] != true) {
        return fail(400, 'VALIDATION_FAILED', 'Branch inactive');
      }
      final now = DateTime.now().toUtc();
      final device = <String, dynamic>{
        'id':
            '0192e2b0-0100-7000-8000-${(100 + devices.length).toString().padLeft(12, '0')}',
        'branchId': body['branchId'],
        'name': body['name'],
        'type': body['type'] ?? 'TILL',
        'status': 'PENDING',
        if ((body['type'] ?? 'TILL') == 'TILL') ..._nextTill(body['branchId']),
        'createdAt': now.toIso8601String(),
      };
      devices.add(device);
      return ok(_enrollment(device), status: 201);
    }

    final deviceAction = RegExp(
      r'/v1/devices/([^/]+)/(enrollment-code|revoke)$',
    ).firstMatch(path);
    if (deviceAction != null && method == 'POST') {
      final index = devices.indexWhere((d) => d['id'] == deviceAction[1]);
      if (index == -1) {
        return fail(404, 'NOT_FOUND', 'Device not found');
      }
      final device = Map<String, dynamic>.from(devices[index]);
      if (deviceAction[2] == 'revoke') {
        device['status'] = 'REVOKED';
        device['revokedAt'] = DateTime.now().toUtc().toIso8601String();
        devices[index] = device;
        return ok(device);
      }
      if (device['status'] != 'PENDING') {
        return fail(409, 'CONFLICT', 'Device is not pending');
      }
      return ok(_enrollment(device));
    }

    // 9. /v1/staff (admin)
    if (path.endsWith('/v1/staff') && method == 'GET') {
      final includeInactive =
          options.queryParameters['includeInactive'] == true;
      return ok([
        for (final s in staff)
          if (includeInactive || s['isActive'] == true) _publicStaff(s),
      ]);
    }

    if (path.endsWith('/v1/staff') && method == 'POST') {
      final body = options.data as Map<String, dynamic>? ?? {};
      if (body['role'] == 'OWNER' &&
          (body['email'] == null || body['password'] == null)) {
        return fail(400, 'VALIDATION_FAILED', 'Owner needs email and password');
      }
      if (body['email'] != null &&
          staff.any((s) => s['email'] == body['email'])) {
        return fail(409, 'CONFLICT', 'Email already in use');
      }
      final now = DateTime.now().toUtc().toIso8601String();
      final created = <String, dynamic>{
        'id':
            '0192e2b0-0050-7000-8000-${(50 + staff.length).toString().padLeft(12, '0')}',
        'fullName': body['fullName'],
        'displayName': body['displayName'],
        'role': body['role'],
        if (body['email'] != null) 'email': body['email'],
        'branchIds': body['branchIds'],
        'isActive': true,
        'hasPassword': body['password'] != null,
        'createdAt': now,
        'updatedAt': now,
      };
      staff.add(created);
      return ok(_publicStaff(created), status: 201);
    }

    final staffMatch = RegExp(r'/v1/staff/([^/]+)(/pin)?$').firstMatch(path);
    if (staffMatch != null) {
      final index = staff.indexWhere((s) => s['id'] == staffMatch[1]);
      if (index == -1) {
        return fail(404, 'NOT_FOUND', 'Staff not found');
      }
      if (staffMatch[2] == '/pin' && method == 'PUT') {
        final updated = Map<String, dynamic>.from(staff[index])
          ..remove('lockedUntil');
        staff[index] = updated;
        return handler.resolve(
          Response(requestOptions: options, statusCode: 204),
        );
      }
      if (method == 'GET') return ok(_publicStaff(staff[index]));
      if (method == 'PATCH') {
        final body = options.data as Map<String, dynamic>? ?? {};
        final current = staff[index];
        final losesOwner =
            current['role'] == 'OWNER' &&
            current['isActive'] == true &&
            (body['isActive'] == false ||
                (body['role'] != null && body['role'] != 'OWNER'));
        final activeOwners = staff
            .where((s) => s['role'] == 'OWNER' && s['isActive'] == true)
            .length;
        if (losesOwner && activeOwners <= 1) {
          return fail(
            409,
            'CONFLICT',
            'Cannot deactivate or demote the last active owner',
          );
        }
        if (body['email'] != null &&
            staff.any(
              (s) => s['email'] == body['email'] && s['id'] != current['id'],
            )) {
          return fail(409, 'CONFLICT', 'Email already in use');
        }
        final updated = Map<String, dynamic>.from(current);
        for (final key in [
          'fullName',
          'displayName',
          'role',
          'email',
          'branchIds',
          'isActive',
        ]) {
          if (body.containsKey(key)) updated[key] = body[key];
        }
        if (body['password'] != null) updated['hasPassword'] = true;
        updated['updatedAt'] = DateTime.now().toUtc().toIso8601String();
        staff[index] = updated;
        return ok(_publicStaff(updated));
      }
    }

    // 10. /v1/audit-log, newest first, two entries per page
    bool inScope(Map<String, dynamic> e, Map<String, dynamic> q) =>
        (q['branchId'] == null || e['branchId'] == q['branchId']) &&
        (q['staffId'] == null ||
            e['actorStaffId'] == q['staffId'] ||
            e['approverStaffId'] == q['staffId']);
    if (path.endsWith('/v1/audit-log/summary') && method == 'GET') {
      final counts = <String, int>{};
      for (final e in auditLog) {
        if (!inScope(e, options.queryParameters)) continue;
        final a = e['action'] as String;
        counts[a] = (counts[a] ?? 0) + 1;
      }
      return ok({
        'items': [
          for (final c in counts.entries) {'action': c.key, 'count': c.value},
        ],
      });
    }
    if (path.endsWith('/v1/audit-log') && method == 'GET') {
      final q = options.queryParameters;
      final only = q['actions']?.toString().split(',');
      final without = q['excludeActions']?.toString().split(',') ?? const [];
      final filtered = [
        for (final e in auditLog)
          if ((only == null || only.contains(e['action'])) &&
              !without.contains(e['action']) &&
              (q['action'] == null || e['action'] == q['action'].toString()) &&
              (q['branchId'] == null || e['branchId'] == q['branchId']) &&
              (q['staffId'] == null ||
                  e['actorStaffId'] == q['staffId'] ||
                  e['approverStaffId'] == q['staffId']))
            e,
      ];
      final start = int.tryParse(q['cursor']?.toString() ?? '') ?? 0;
      const pageSize = 2;
      final end = (start + pageSize).clamp(0, filtered.length);
      return ok({
        'items': filtered.sublist(start, end),
        if (end < filtered.length) 'nextCursor': '$end',
      });
    }

    // 11. Catalog and sync (M2)
    final reply = catalog.handle(
      method,
      path,
      options.queryParameters,
      options.data,
    );
    if (reply != null) {
      if (reply.status >= 400) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: reply.status,
              data: reply.body,
            ),
          ),
        );
      }
      return ok(reply.body, status: reply.status);
    }

    // Default passthrough
    return handler.next(options);
  }
}
