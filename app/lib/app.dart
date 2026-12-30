import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/edition/edition.dart';
import 'core/router/app_router.dart';
import 'core/storage/secure_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance_settings.dart';
import 'l10n/app_localizations.dart';

/// Which surface the app runs as.
enum AppMode { till, backoffice }

/// Root widget shared by the till and back office entry points.
class BakeryPosApp extends ConsumerStatefulWidget {
  const BakeryPosApp({
    super.key,
    required this.mode,
    this.refreshListenable,
    this.hasSession,
    this.getPermissions,
    this.getCapabilities,
    this.tillSetupBuilder,
    this.tillLoginBuilder,
    this.tillHomeBuilder,
    this.tillShellBuilder,
    this.tillSectionBuilder,
    this.backofficeLoginBuilder,
    this.backofficeShellBuilder,
    this.backofficeSectionBuilder,
    this.appWrapper,
  });

  final AppMode mode;
  final Listenable? refreshListenable;
  final bool Function()? hasSession;
  final List<String> Function()? getPermissions;
  final EditionCapabilities Function()? getCapabilities;

  /// The Light/Enterprise setup screen; only the till passes it, so the
  /// back office (web) never loads the on-device database.
  final WidgetBuilder? tillSetupBuilder;
  final WidgetBuilder? tillLoginBuilder;
  final WidgetBuilder? tillHomeBuilder;
  final TillShellBuilder? tillShellBuilder;
  final TillSectionBuilder? tillSectionBuilder;
  final WidgetBuilder? backofficeLoginBuilder;
  final BackofficeShellBuilder? backofficeShellBuilder;
  final BackofficeSectionBuilder? backofficeSectionBuilder;
  final TransitionBuilder? appWrapper;

  @override
  ConsumerState<BakeryPosApp> createState() => _BakeryPosAppState();
}

class _BakeryPosAppState extends ConsumerState<BakeryPosApp> {
  // Created once so navigation state survives rebuilds of the root widget.
  late final GoRouter _router = createAppRouter(
    widget.mode,
    secureStorage: ref.read(secureStorageProvider),
    refreshListenable: widget.refreshListenable,
    hasSession: widget.hasSession,
    getPermissions: widget.getPermissions,
    getCapabilities: widget.getCapabilities,
    tillSetupBuilder: widget.tillSetupBuilder,
    tillLoginBuilder: widget.tillLoginBuilder,
    tillHomeBuilder: widget.tillHomeBuilder,
    tillShellBuilder: widget.tillShellBuilder,
    tillSectionBuilder: widget.tillSectionBuilder,
    backofficeLoginBuilder: widget.backofficeLoginBuilder,
    backofficeShellBuilder: widget.backofficeShellBuilder,
    backofficeSectionBuilder: widget.backofficeSectionBuilder,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appearanceSettingsProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: widget.mode == AppMode.backoffice
          ? AppTheme.backoffice()
          : AppTheme.buildTheme(settings, Brightness.light),
      darkTheme: AppTheme.buildTheme(settings, Brightness.dark),
      routerConfig: _router,
      locale: const Locale('es', 'MX'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final scaledChild = MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(settings.textScale.factor)),
          child: child ?? const SizedBox.shrink(),
        );
        // On a phone, windows leave a thinner margin so forms keep their
        // width (the back office's phone layout).
        if (widget.mode == AppMode.backoffice &&
            MediaQuery.sizeOf(context).width < 600) {
          final theme = Theme.of(context);
          final phoneChild = Theme(
            data: theme.copyWith(
              dialogTheme: theme.dialogTheme.copyWith(
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 24,
                ),
              ),
            ),
            child: scaledChild,
          );
          return widget.appWrapper?.call(context, phoneChild) ?? phoneChild;
        }
        return widget.appWrapper?.call(context, scaledChild) ?? scaledChild;
      },
    );
  }
}
