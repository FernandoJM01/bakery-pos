import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/edition/edition.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../../printing/domain/business_info.dart';
import '../../../core/storage/local_database.dart';
import '../data/standalone_setup.dart';
import '../data/light_demo_seed.dart';
import 'backup_flow.dart';
import 'local_staff_tab.dart';
import '../domain/pin_hasher.dart';

/// First start of a Light tablet (M27): the business, then the owner and
/// their PIN. No server is involved.
class StandaloneSetupScreen extends ConsumerStatefulWidget {
  const StandaloneSetupScreen({super.key});

  @override
  ConsumerState<StandaloneSetupScreen> createState() =>
      _StandaloneSetupScreenState();
}

class _StandaloneSetupScreenState extends ConsumerState<StandaloneSetupScreen> {
  final _businessForm = GlobalKey<FormState>();
  final _ownerForm = GlobalKey<FormState>();
  final _trade = TextEditingController();
  final _branch = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _footer = TextEditingController();
  final _owner = TextEditingController();
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();
  int _step = 0;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _trade,
      _branch,
      _address,
      _phone,
      _footer,
      _owner,
      _pin,
      _pin2,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  BusinessInfo get _business => BusinessInfo(
    tradeName: _trade.text.trim(),
    legalName: '',
    rfc: '',
    branchAddress: _address.text.trim(),
    branchPhone: _phone.text.trim(),
    footer: _footer.text.trim().isEmpty
        ? BusinessInfo.demo.footer
        : _footer.text.trim(),
  );

  Future<void> _finish() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_ownerForm.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final business = _business;
      await ref
          .read(standaloneSetupProvider)
          .run(
            business: business,
            branchName: _branch.text,
            ownerName: _owner.text,
            pin: _pin.text,
          );
      ref.read(businessInfoProvider.notifier).set(business);
      ref.read(editionProvider.notifier).set(Edition.standalone);
      ref
        ..invalidate(enrolledBranchIdProvider)
        ..invalidate(enrolledBranchNameProvider);
      if (mounted) context.go(AppRoutes.tillLogin);
    } catch (_) {
      if (mounted) setState(() => _error = l10n.ltSetupFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Debug builds: loads the demo bakery and shows who can sign in.
  Future<void> _demo() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(lightDemoSeedProvider).run();
      ref.read(businessInfoProvider.notifier).set(demoBusiness);
      ref.read(editionProvider.notifier).set(Edition.standalone);
      ref.read(lightProductionProvider.notifier).set(true);
      ref
        ..invalidate(enrolledBranchIdProvider)
        ..invalidate(enrolledBranchNameProvider);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          key: const Key('demo-people'),
          title: Text(l10n.ltDemoTitle),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.ltDemoBody),
                const SizedBox(height: 8),
                for (final p in demoPeople)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(p.name),
                    subtitle: Text(roleLabel(l10n, p.role)),
                    trailing: Text(
                      l10n.ltDemoPin(p.pin),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              key: const Key('demo-go'),
              onPressed: () => Navigator.pop(c),
              child: Text(l10n.ltDemoGo),
            ),
          ],
        ),
      );
      if (mounted) context.go(AppRoutes.tillLogin);
    } catch (_) {
      if (mounted) setState(() => _error = l10n.ltSetupFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// A replacement tablet starts from the last backup (M27).
  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final ok = await restoreBackupFlow(context, ref);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) return;
    final info = BusinessInfo.decode(
      await ref.read(tillDatabaseProvider).getSessionValue(businessInfoKey),
    );
    if (info != null) ref.read(businessInfoProvider.notifier).set(info);
    ref.read(editionProvider.notifier).set(Edition.standalone);
    ref
      ..invalidate(enrolledBranchIdProvider)
      ..invalidate(enrolledBranchNameProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.bkRestoredSetup)));
    if (mounted) context.go(AppRoutes.tillLogin);
  }

  Widget _field(
    String key,
    TextEditingController c,
    String label, {
    String? hint,
    bool required = false,
    TextInputType? keyboard,
    int? maxLength,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppDimensions.paddingMedium),
    child: TextFormField(
      key: Key(key),
      controller: c,
      keyboardType: keyboard,
      maxLength: maxLength,
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty)
                ? AppLocalizations.of(context)!.ltRequired
                : null
          : null,
    ),
  );

  Widget _pinField(String key, TextEditingController c, String label) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppDimensions.paddingMedium),
        child: TextFormField(
          key: Key(key),
          controller: c,
          obscureText: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(labelText: label),
          validator: (v) {
            final l10n = AppLocalizations.of(context)!;
            if (!validPin(v ?? '')) return l10n.ltPinRule;
            if (c == _pin2 && v != _pin.text) return l10n.ltPinMismatch;
            return null;
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final business = Form(
      key: _businessForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field(
            'setup-trade',
            _trade,
            l10n.ltTradeName,
            hint: l10n.ltTradeNameHint,
            required: true,
            maxLength: 60,
          ),
          _field(
            'setup-branch',
            _branch,
            l10n.ltBranchName,
            hint: l10n.ltBranchNameHint,
            required: true,
            maxLength: 40,
          ),
          _field('setup-address', _address, l10n.ltAddress, maxLength: 160),
          _field(
            'setup-phone',
            _phone,
            l10n.ltPhone,
            keyboard: TextInputType.phone,
            maxLength: 20,
          ),
          _field(
            'setup-footer',
            _footer,
            l10n.ltFooter,
            hint: BusinessInfo.demo.footer,
            maxLength: 80,
          ),
        ],
      ),
    );
    final owner = Form(
      key: _ownerForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field(
            'setup-owner',
            _owner,
            l10n.ltOwnerName,
            required: true,
            maxLength: 40,
          ),
          _pinField('setup-pin', _pin, l10n.ltPin),
          _pinField('setup-pin2', _pin2, l10n.ltPinAgain),
          Text(
            l10n.ltOwnerHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      key: const Key('standalone-setup'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingLarge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              color: AppColors.surfaceCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                side: const BorderSide(color: AppColors.surfaceHighlight),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.paddingLarge),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.tablet_android_rounded,
                          color: AppColors.primaryAmber,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.ltSetupTitle,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                        Text(
                          l10n.ltStepOf(_step + 1, 2),
                          key: const Key('setup-step'),
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _step == 0 ? l10n.ltBusinessSub : l10n.ltOwnerSub,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.paddingLarge),
                    if (_step == 0) business else owner,
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _error!,
                          key: const Key('setup-error'),
                          style: const TextStyle(color: AppColors.alertRed),
                        ),
                      ),
                    // Debug builds only: a bakery to try every screen.
                    if (_step == 0 && kDebugMode)
                      TextButton.icon(
                        key: const Key('setup-demo'),
                        onPressed: _saving ? null : _demo,
                        icon: const Icon(Icons.science_outlined),
                        label: Text(l10n.ltDemoLoad),
                      ),
                    if (_step == 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextButton.icon(
                          key: const Key('setup-restore'),
                          onPressed: _saving ? null : _restore,
                          icon: const Icon(Icons.settings_backup_restore),
                          label: Text(l10n.bkRestore),
                        ),
                      ),
                    Row(
                      children: [
                        TextButton(
                          key: const Key('setup-back'),
                          onPressed: _saving
                              ? null
                              : () => _step == 0
                                    ? context.go(AppRoutes.tillEnrollment)
                                    : setState(() => _step = 0),
                          child: Text(
                            _step == 0 ? l10n.ltUseServer : l10n.ltBack,
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          height: AppDimensions.preferredTouchTarget,
                          child: FilledButton(
                            key: Key(
                              _step == 0 ? 'setup-next' : 'setup-finish',
                            ),
                            onPressed: _saving
                                ? null
                                : () {
                                    if (_step == 0) {
                                      if (_businessForm.currentState!
                                          .validate()) {
                                        setState(() => _step = 1);
                                      }
                                    } else {
                                      _finish();
                                    }
                                  },
                            child: Text(
                              _step == 0 ? l10n.ltNext : l10n.ltFinish,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
