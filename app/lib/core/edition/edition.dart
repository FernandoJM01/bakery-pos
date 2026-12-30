import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which kind of installation this tablet is (M27). Chosen once at first
/// start and stored on the tablet: the same app serves both.
enum Edition {
  /// Enterprise: the tablet is enrolled with a server.
  connected,

  /// Light: one tablet, no server. Data lives on the tablet.
  standalone;

  static Edition parse(String? value) =>
      value == standalone.name ? standalone : connected;
}

/// What an edition can do. Screens ask for a capability, never for the
/// edition, so the packaging can change without touching them.
class EditionCapabilities {
  const EditionCapabilities({
    required this.usesServer,
    required this.localAdmin,
    required this.production,
    required this.orders,
    required this.oven,
  });

  /// Talks to a server: sync, enrollment, online login.
  final bool usesServer;

  /// Staff, products, business details, reports and backups are managed on
  /// the tablet itself.
  final bool localAdmin;

  /// Producción and Inventario.
  final bool production;

  /// Pedidos with customers and anticipos.
  final bool orders;

  /// Horno (dishes brought by customers).
  final bool oven;

  static const connected = EditionCapabilities(
    usesServer: true,
    localAdmin: false,
    production: true,
    orders: true,
    oven: true,
  );

  // Pedidos and Horno are off in Light for now; Producción is off unless
  // the owner turns it on (M27 brief).
  static const standalone = EditionCapabilities(
    usesServer: false,
    localAdmin: true,
    production: false,
    orders: false,
    oven: false,
  );

  /// The permissions a role keeps on this tablet: those of features that
  /// are off here are dropped, so their sections and buttons disappear.
  List<String> grantable(List<String> permissions) => [
    for (final p in permissions)
      if ((production || !_productionKeys.contains(p)) &&
          (orders || !p.startsWith('orders.')) &&
          (oven || !p.startsWith('oven.')))
        p,
  ];

  // stock.waste is not here: the till's Merma (employee bread, bread that
  // came out wrong) works with Producción off too (30 Dec 2026).
  static const _productionKeys = {
    'stock.production_entry',
    'stock.count_adjust',
    'stock.transfer',
  };

  EditionCapabilities copyWith({bool? production}) => EditionCapabilities(
    usesServer: usesServer,
    localAdmin: localAdmin,
    production: production ?? this.production,
    orders: orders,
    oven: oven,
  );

  static EditionCapabilities of(Edition e) =>
      e == Edition.standalone ? standalone : connected;
}

final editionProvider = NotifierProvider<EditionNotifier, Edition>(
  EditionNotifier.new,
);

class EditionNotifier extends Notifier<Edition> {
  /// [saved] is read from the tablet by main_till.dart before the app starts.
  EditionNotifier([this.saved = Edition.connected]);

  final Edition saved;

  @override
  Edition build() => saved;

  void set(Edition e) => state = e;
}

/// Light: whether this tablet also records production (M27). Off by
/// default; the owner turns it on in Administrar › Negocio. Stored in the
/// tablet's database under [lightProductionKey].
const lightProductionKey = 'light.production';

final lightProductionProvider = NotifierProvider<LightProductionNotifier, bool>(
  LightProductionNotifier.new,
);

class LightProductionNotifier extends Notifier<bool> {
  LightProductionNotifier([this.saved = false]);
  final bool saved;

  @override
  bool build() => saved;

  void set(bool on) => state = on;
}

final capabilitiesProvider = Provider<EditionCapabilities>((ref) {
  final edition = ref.watch(editionProvider);
  if (edition == Edition.connected) return EditionCapabilities.connected;
  return EditionCapabilities.standalone.copyWith(
    production: ref.watch(lightProductionProvider),
  );
});

/// In Light no request leaves the tablet: every call ends as "no
/// connection", so the till's offline paths (PIN login, sales, cortes)
/// run as they do without internet, and the outbox is kept for a later
/// upgrade.
class StandaloneInterceptor extends Interceptor {
  StandaloneInterceptor([this.isActive = _always]);

  /// Whether this tablet is Light right now.
  final bool Function() isActive;

  static bool _always() => true;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!isActive()) {
      handler.next(options);
      return;
    }
    handler.reject(
      DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
    );
  }
}
