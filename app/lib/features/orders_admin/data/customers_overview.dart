import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';

/// Where a customer's orders stand (M28), as the server sums them up.
enum OrderState { active, paused, none }

/// One row of the back office's Pedidos list.
class CustomerRow {
  const CustomerRow({
    required this.id,
    required this.name,
    required this.phone,
    required this.rfc,
    required this.notes,
    required this.isActive,
    required this.balanceCents,
    this.standingWeekdays = 0,
    this.orderState = OrderState.none,
    this.pausedUntil,
    this.nextDate,
    this.nextTime,
    this.weeklyCents = 0,
  });

  final String id;
  final String name;
  final String? phone;
  final String? rfc;
  final String? notes;
  final bool isActive;

  /// Negative when the customer owes the business.
  final int balanceCents;

  /// Monday = 1 ... Sunday = 64.
  final int standingWeekdays;
  final OrderState orderState;
  final String? pausedUntil;

  /// YYYY-MM-DD and HH:MM of the next pickup, if any.
  final String? nextDate;
  final String? nextTime;
  final int weeklyCents;

  bool get owes => balanceCents < 0;

  static CustomerRow fromJson(Map<String, dynamic> j) {
    final next = j['nextPickup'] as Map<String, dynamic>?;
    return CustomerRow(
      id: j['id'] as String,
      name: j['name'] as String,
      phone: j['phone'] as String?,
      rfc: j['rfc'] as String?,
      notes: j['notes'] as String?,
      isActive: j['isActive'] as bool? ?? true,
      balanceCents: j['balanceCents'] as int? ?? 0,
      standingWeekdays: j['standingWeekdays'] as int? ?? 0,
      orderState: switch (j['orderState']) {
        'ACTIVE' => OrderState.active,
        'PAUSED' => OrderState.paused,
        _ => OrderState.none,
      },
      pausedUntil: j['pausedUntil'] as String?,
      nextDate: next?['date'] as String?,
      nextTime: next?['time'] as String?,
      weeklyCents: j['weeklyCents'] as int? ?? 0,
    );
  }
}

/// The figures over the list.
class CustomersSummary {
  const CustomersSummary({
    required this.today,
    required this.customers,
    required this.owingCustomers,
    required this.owedCents,
    required this.standingCustomers,
    required this.weeklyCents,
    required this.todayOrders,
    required this.todayPickedUp,
  });

  final String today;
  final int customers;
  final int owingCustomers;
  final int owedCents;
  final int standingCustomers;
  final int weeklyCents;
  final int todayOrders;
  final int todayPickedUp;

  static CustomersSummary fromJson(Map<String, dynamic> j) => CustomersSummary(
    today: j['today'] as String,
    customers: j['customers'] as int,
    owingCustomers: j['owingCustomers'] as int,
    owedCents: j['owedCents'] as int,
    standingCustomers: j['standingCustomers'] as int,
    weeklyCents: j['weeklyCents'] as int,
    todayOrders: j['todayOrders'] as int,
    todayPickedUp: j['todayPickedUp'] as int,
  );
}

enum PaymentMethod {
  cash('CASH'),
  transfer('TRANSFER'),
  card('CARD');

  const PaymentMethod(this.wire);
  final String wire;
}

/// How a back office payment came in, and its note (M28), by entry id.
typedef EntryExtra = ({String? method, String? note});

class CustomersApi {
  CustomersApi(this._dio);
  final Dio _dio;

  Future<List<CustomerRow>> list({String? q}) async {
    final r = await _dio.get<Map<String, dynamic>>(
      '/v1/customers',
      queryParameters: {'q': ?q},
    );
    return [
      for (final j in r.data!['items'] as List)
        CustomerRow.fromJson(j as Map<String, dynamic>),
    ];
  }

  Future<CustomersSummary> summary() async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/customers/summary');
    return CustomersSummary.fromJson(r.data!);
  }

  /// The customer's detail as the server sends it.
  Future<Map<String, dynamic>> detail(String id) async =>
      (await _dio.get<Map<String, dynamic>>('/v1/customers/$id')).data!;

  Future<void> pay(
    String customerId, {
    required int amountCents,
    required PaymentMethod method,
    String? note,
  }) => _dio.post<Map<String, dynamic>>(
    '/v1/customers/$customerId/payments',
    data: {
      'amountCents': amountCents,
      'method': method.wire,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    },
  );
}

final customersApiProvider = Provider<CustomersApi>(
  (ref) => CustomersApi(ref.watch(dioProvider)),
);

/// A CSV cell: quoted when it holds a comma, a quote or a line break.
String csvCell(String s) =>
    s.contains(RegExp('[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
