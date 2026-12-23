import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/auth/data/backoffice_auth_service.dart';
import 'package:bakery_pos/features/backoffice/auth/domain/backoffice_auth_exceptions.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:bakery_pos/core/theme/brand_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BackofficeLoginScreen extends ConsumerStatefulWidget {
  const BackofficeLoginScreen({super.key});

  @override
  ConsumerState<BackofficeLoginScreen> createState() =>
      _BackofficeLoginScreenState();
}

class _BackofficeLoginScreenState extends ConsumerState<BackofficeLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showPassword = false;

  bool _isLoading = false;
  bool _remember = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final l10n = AppLocalizations.of(context)!;
    final authService = ref.read(backofficeAuthServiceProvider);

    try {
      await authService.login(
        _emailController.text,
        _passwordController.text,
        remember: _remember,
      );
    } on BackofficeAuthInvalidCredentialsException {
      if (mounted) {
        setState(() {
          _errorMessage = l10n.backofficeInvalidCredentials;
        });
      }
    } on BackofficeAuthLockedException catch (e) {
      if (mounted) {
        final time = e.lockedUntil != null
            ? '${e.lockedUntil!.toLocal().hour.toString().padLeft(2, '0')}:${e.lockedUntil!.toLocal().minute.toString().padLeft(2, '0')}'
            : '';
        setState(() {
          _errorMessage = l10n.backofficeLockedUntil(time);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = l10n.enrollmentNetworkError;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final signedOut = ref.watch(backofficeAuthServiceProvider).lastSignOut;
    final notice = _errorMessage != null
        ? null
        : switch (signedOut) {
            BackofficeSignOutReason.idle => l10n.backofficeSignedOutIdle,
            BackofficeSignOutReason.expired => l10n.backofficeSessionExpired,
            _ => null,
          };

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingLarge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.paddingLarge),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandLogo(size: 72)),
                      const SizedBox(height: AppDimensions.paddingMedium),
                      Text(
                        l10n.appTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: BoColors.accent,
                            ),
                      ),
                      const SizedBox(height: AppDimensions.paddingSmall),
                      Text(
                        l10n.backofficeLoginTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: BoColors.muted),
                      ),
                      const SizedBox(height: AppDimensions.paddingLarge),
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(
                            AppDimensions.paddingMedium,
                          ),
                          decoration: BoxDecoration(
                            color: BoColors.dangerBg,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusSmall,
                            ),
                            border: Border.all(color: BoColors.danger),
                          ),
                          child: Text(
                            _errorMessage!,
                            key: const Key('backoffice-error-text'),
                            style: const TextStyle(color: BoColors.danger),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.paddingMedium),
                      ],
                      if (notice != null) ...[
                        Container(
                          key: const Key('backoffice-signed-out-notice'),
                          padding: const EdgeInsets.all(
                            AppDimensions.paddingMedium,
                          ),
                          decoration: BoxDecoration(
                            color: BoColors.infoBg,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusSmall,
                            ),
                          ),
                          child: Text(notice, textAlign: TextAlign.center),
                        ),
                        const SizedBox(height: AppDimensions.paddingMedium),
                      ],
                      TextFormField(
                        key: const Key('backoffice-email-input'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: l10n.backofficeEmailLabel,
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return l10n.enrollmentValidationFailed;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppDimensions.paddingMedium),
                      TextFormField(
                        key: const Key('backoffice-password-input'),
                        controller: _passwordController,
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _handleLogin(),
                        decoration: InputDecoration(
                          labelText: l10n.backofficePasswordLabel,
                          prefixIcon: const Icon(Icons.lock_outline),
                          // The eye in the field (M31), in place of a box.
                          suffixIcon: IconButton(
                            key: const Key('backoffice-show-password'),
                            tooltip: _showPassword
                                ? l10n.hidePassword
                                : l10n.showPassword,
                            icon: Icon(
                              _showPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _showPassword = !_showPassword),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return l10n.enrollmentValidationFailed;
                          }
                          return null;
                        },
                      ),
                      CheckboxListTile(
                        key: const Key('backoffice-remember-me'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _remember,
                        onChanged: (v) =>
                            setState(() => _remember = v ?? false),
                        title: Text(l10n.backofficeRememberMe),
                        subtitle: Text(l10n.backofficeRememberMeHint),
                      ),
                      const SizedBox(height: AppDimensions.paddingMedium),
                      SizedBox(
                        height: AppDimensions.preferredTouchTarget,
                        child: ElevatedButton(
                          key: const Key('backoffice-login-button'),
                          onPressed: _isLoading ? null : _handleLogin,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(l10n.backofficeLoginButton),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
