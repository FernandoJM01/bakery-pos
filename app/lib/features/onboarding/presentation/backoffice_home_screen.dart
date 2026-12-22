import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/onboarding/tour.dart';
import '../../../core/onboarding/tutorials_api.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../backoffice/auth/data/backoffice_auth_service.dart';
import 'web_tours.dart';

final setupStatusProvider = FutureProvider.autoDispose<SetupStatus>(
  (ref) => ref.watch(tutorialsApiProvider).setup(),
);

/// Inicio (M31): "Pon en marcha tu panadería", how the staff's training
/// goes, what's new, and the welcome tour the first time.
class BackofficeHomeScreen extends ConsumerStatefulWidget {
  const BackofficeHomeScreen({super.key});

  @override
  ConsumerState<BackofficeHomeScreen> createState() =>
      _BackofficeHomeScreenState();
}

class _BackofficeHomeScreenState extends ConsumerState<BackofficeHomeScreen> {
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) startWebTourIfDue(context, ref, Tutorials.webWelcome);
    });
  }

  Future<void> _toggle(String key, bool done) async {
    setState(() => _busy.add(key));
    try {
      await ref.read(tutorialsApiProvider).mark(key, seen: !done);
      ref.invalidate(setupStatusProvider);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.homeSaveFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    ref.listen(pendingTourProvider, (_, next) {
      if (next == Tutorials.webWelcome) {
        startWebTourIfDue(context, ref, Tutorials.webWelcome);
      }
    });
    final name =
        ref
            .watch(backofficeAuthServiceProvider)
            .currentSession
            ?.staff
            .displayName ??
        '';
    final status = ref.watch(setupStatusProvider);
    final s = status.value;

    return Scaffold(
      backgroundColor: BoColors.page,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
        children: [
          Text(
            l10n.homeWelcome(name),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: BoColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(l10n.homeIntro, style: const TextStyle(color: BoColors.muted)),
          const SizedBox(height: 18),
          KeyedSubtree(
            key: TourTargets.of('web.setup'),
            child: _Card(
              child: s == null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: status.hasError
                            ? Text(l10n.homeLoadFailed)
                            : const CircularProgressIndicator(),
                      ),
                    )
                  : _Checklist(status: s, busy: _busy, onToggle: _toggle),
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final tiles = <Widget>[
                if (s != null && s.staff > 0)
                  _Tile(
                    key: const Key('home-training'),
                    title: l10n.trainingTitle,
                    value: l10n.trainingValue(s.trained, s.staff),
                    body: l10n.trainingHint,
                  ),
                _Tile(
                  title: l10n.newsTitle,
                  value: l10n.newsUpdates,
                  body: l10n.newsUpdatesBody,
                  small: true,
                ),
                _Tile(
                  key: const Key('home-first-time'),
                  title: l10n.firstTimeTitle,
                  body: l10n.firstTimeBody,
                  soft: true,
                  action: FilledButton(
                    key: const Key('home-start-tour'),
                    onPressed: () =>
                        runWebTour(context, ref, Tutorials.webWelcome),
                    child: Text(l10n.firstTimeStart),
                  ),
                ),
              ];
              if (c.maxWidth < 760) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final t in tiles) ...[t, const SizedBox(height: 14)],
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, t) in tiles.indexed) ...[
                      if (i > 0) const SizedBox(width: 14),
                      Expanded(child: t),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist({
    required this.status,
    required this.busy,
    required this.onToggle,
  });

  final SetupStatus status;
  final Set<String> busy;
  final Future<void> Function(String key, bool done) onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final total = status.steps.length;
    final done = status.done;
    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.setupTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: BoColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    done == total ? l10n.setupAllDone : l10n.setupSubtitle,
                    style: const TextStyle(fontSize: 13, color: BoColors.muted),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.setupProgress(done, total),
                    key: const Key('setup-progress'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 180,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: total == 0 ? 0 : done / total,
                        minHeight: 8,
                        color: BoColors.accent,
                        backgroundColor: BoColors.divider,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 760 ? 2 : 1;
              final w = (c.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final step in status.steps)
                    SizedBox(
                      width: w,
                      child: _StepRow(
                        step: step,
                        busy: busy.contains('setup.${step.key}'),
                        onToggle: onToggle,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.step,
    required this.busy,
    required this.onToggle,
  });

  final SetupStep step;
  final bool busy;
  final Future<void> Function(String key, bool done) onToggle;

  static const _manual = {'printer', 'kiosk'};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (title, hint, route) = switch (step.key) {
      'business' => (
        l10n.setupBusiness,
        l10n.setupBusinessHint,
        AppRoutes.backofficeReceipt,
      ),
      'branches' => (
        l10n.setupBranches,
        step.missing > 0
            ? l10n.setupBranchesMissing(step.missing)
            : l10n.setupBranchesHint,
        AppRoutes.backofficeBranches,
      ),
      'products' => (
        l10n.setupProducts,
        l10n.setupProductsHint,
        AppRoutes.backofficeCatalog,
      ),
      'costs' => (
        l10n.setupCosts,
        step.missing > 0
            ? l10n.setupCostsMissing(step.missing)
            : l10n.setupCostsHint,
        AppRoutes.backofficeCatalog,
      ),
      'staff' => (
        l10n.setupStaff,
        l10n.setupStaffHint,
        AppRoutes.backofficeStaff,
      ),
      'device' => (
        l10n.setupDevice,
        l10n.setupDeviceHint,
        AppRoutes.backofficeDevices,
      ),
      'printer' => (l10n.setupPrinter, l10n.setupPrinterHint, null),
      'kiosk' => (l10n.setupKiosk, l10n.setupKioskHint, null),
      _ => (step.key, '', null),
    };
    final manual = _manual.contains(step.key);
    final done = step.done;

    return Container(
      key: Key('setup-step-${step.key}'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: done ? BoColors.header : BoColors.surface,
        border: Border.all(color: done ? BoColors.divider : BoColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? BoColors.success : BoColors.surface,
              border: Border.all(
                color: done ? BoColors.success : BoColors.disabled,
                width: 2,
              ),
            ),
            child: done
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: done ? BoColors.muted : BoColors.ink,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hint,
                  style: const TextStyle(fontSize: 12, color: BoColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (manual)
            TextButton(
              key: Key('setup-mark-${step.key}'),
              onPressed: busy
                  ? null
                  : () => onToggle('setup.${step.key}', done),
              child: Text(done ? l10n.setupUnmark : l10n.setupMarkDone),
            )
          else if (!done && route != null)
            TextButton(
              key: Key('setup-go-${step.key}'),
              onPressed: () => context.go(route),
              child: Text(l10n.setupGo),
            ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: BoColors.surface,
      border: Border.all(color: BoColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.title,
    this.value,
    required this.body,
    this.action,
    this.soft = false,
    this.small = false,
  });

  final String title;
  final String? value;
  final String body;
  final Widget? action;
  final bool soft;
  final bool small;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: soft ? BoColors.accentSoft : BoColors.surface,
      border: Border.all(
        color: soft ? const Color(0xFFFED7AA) : BoColors.border,
      ),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: soft ? FontWeight.w700 : FontWeight.w500,
            color: soft ? BoColors.accentInk : BoColors.muted,
          ),
        ),
        if (value != null) ...[
          const SizedBox(height: 6),
          Text(
            value!,
            style: TextStyle(
              fontSize: small ? 15 : 24,
              fontWeight: small ? FontWeight.w700 : FontWeight.w800,
              color: BoColors.ink,
            ),
          ),
        ],
        const SizedBox(height: 6),
        Text(body, style: const TextStyle(fontSize: 13, color: BoColors.body)),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}
