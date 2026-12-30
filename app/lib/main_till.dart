import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';

import 'app.dart';
import 'core/api/api_client_provider.dart';
import 'core/demo/web_demo.dart';
import 'core/edition/edition.dart';
import 'core/router/app_router.dart';
import 'core/storage/local_database.dart';
import 'core/storage/secure_storage.dart';
import 'core/theme/appearance_settings.dart';
import 'core/update/app_updater.dart';
import 'features/standalone/data/standalone_setup.dart';
import 'features/standalone/presentation/standalone_setup_screen.dart';
import 'features/auth/data/till_auth_service.dart';
import 'features/auth/data/till_revocation_handler.dart';
import 'features/auth/domain/session_lock_manager.dart';
import 'features/auth/presentation/till_home_screen.dart';
import 'features/auth/presentation/till_login_screen.dart';
import 'features/auth/presentation/user_activity_detector.dart';
import 'features/printing/domain/business_info.dart';
import 'features/settings/data/till_appearance_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppVersion.load();
  final storage = SecureStorageService(
    const FlutterSecureStorage(aOptions: AndroidOptions()),
  );
  // Browser demo: fake data only, fresh on every visit.
  if (kIsWeb && useFakeApi) await prepareWebDemo(storage);
  final savedServerUrl = await storage.getServerUrl();
  final edition = Edition.parse(await storage.getEdition());

  runApp(
    _TillRestartable(
      overrides: (restart) => [
        editionProvider.overrideWith(() => EditionNotifier(edition)),
        serverBaseUrlProvider.overrideWith(
          () => ServerBaseUrlNotifier(savedServerUrl),
        ),
        // The server no longer knows this tablet: wipe it, then start the
        // app over with fresh providers. Services built before the wipe
        // hold the closed database and the old session; kept around, they
        // accepted the PIN on the server and still bounced back to it.
        deviceRevocationHandlerProvider.overrideWith(
          (ref) => () async {
            try {
              await executeTillDeviceRevocationWipeFromRef(ref);
            } finally {
              restart();
            }
          },
        ),
        appearanceSettingsSaveCallbackProvider.overrideWith((ref) {
          final repo = ref.read(tillAppearanceRepositoryProvider);
          return (settings) => repo.saveSettings(settings);
        }),
      ],
    ),
  );
}

/// The till app inside a [ProviderScope] that [restart] replaces whole.
class _TillRestartable extends StatefulWidget {
  const _TillRestartable({required this.overrides});

  final List<Override> Function(void Function() restart) overrides;

  @override
  State<_TillRestartable> createState() => _TillRestartableState();
}

class _TillRestartableState extends State<_TillRestartable> {
  var _generation = 0;

  void _restart() {
    if (mounted) setState(() => _generation++);
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    key: ValueKey(_generation),
    overrides: widget.overrides(_restart),
    child: const TillAppRoot(),
  );
}

class TillAppRoot extends ConsumerStatefulWidget {
  const TillAppRoot({super.key});

  @override
  ConsumerState<TillAppRoot> createState() => _TillAppRootState();
}

class _TillAppRootState extends ConsumerState<TillAppRoot> {
  @override
  void initState() {
    super.initState();
    final lockManager = ref.read(sessionLockManagerProvider);
    lockManager.readCurrentRoute = () {
      final context = rootNavigatorKey.currentContext;
      if (context == null) return null;
      return GoRouter.of(context).routerDelegate.currentConfiguration.uri
          .toString();
    };
    _loadAppearance();
    _loadBusiness();
    // App updates (M30): on their own clock, signed in or not.
    if (ref.read(capabilitiesProvider).usesServer && AppVersion.code > 0) {
      _updates = AppUpdateScheduler(() => ref.read(appUpdaterProvider).run())
        ..start();
    }
  }

  AppUpdateScheduler? _updates;

  @override
  void dispose() {
    _updates?.stop();
    super.dispose();
  }

  /// The ticket's business details (M27), kept on the till.
  Future<void> _loadBusiness() async {
    try {
      final raw = await ref
          .read(tillDatabaseProvider)
          .getSessionValue(businessInfoKey);
      final info = BusinessInfo.decode(raw);
      if (info != null) ref.read(businessInfoProvider.notifier).set(info);
      final production = await ref
          .read(tillDatabaseProvider)
          .getSessionValue(lightProductionKey);
      ref.read(lightProductionProvider.notifier).set(production == 'true');
      // A Light tablet set up before a role gained a permission (e.g.
      // cashiers' Merma, 30 Dec 2026) gets the current roles at start.
      final caps = ref.read(capabilitiesProvider);
      if (!caps.usesServer && raw != null) {
        await applyLightRoles(ref.read(tillDatabaseProvider), caps);
        await ref.read(tillSessionProvider.notifier).reloadLocalPermissions();
      }
    } catch (_) {}
  }

  Future<void> _loadAppearance() async {
    try {
      final repo = ref.read(tillAppearanceRepositoryProvider);
      final loaded = await repo.loadSettings();
      if (loaded != null) {
        ref.read(appearanceSettingsProvider.notifier).updateSettings(loaded);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final authService = ref.watch(tillAuthServiceProvider);
    final lockManager = ref.watch(sessionLockManagerProvider);
    return BakeryPosApp(
      mode: AppMode.till,
      refreshListenable: Listenable.merge([authService, lockManager]),
      hasSession: () => lockManager.hasActiveSession,
      getPermissions: () => authService.currentSession?.permissions ?? const [],
      getCapabilities: () => ref.read(capabilitiesProvider),
      tillSetupBuilder: (context) => const StandaloneSetupScreen(),
      tillLoginBuilder: (context) => const TillLoginScreen(),
      tillShellBuilder: (context, state, child) => TillHomeScreen(child: child),
      tillSectionBuilder: (context, route) =>
          TillSectionPlaceholder.forRoute(route),
      appWrapper: (context, child) =>
          UserActivityDetector(child: child ?? const SizedBox.shrink()),
    );
  }
}
