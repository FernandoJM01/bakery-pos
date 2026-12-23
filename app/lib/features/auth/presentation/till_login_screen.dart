import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/edition/edition.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/api/generated/models/role.dart';
import '../../staff/data/staff_sync_service.dart';
import '../../staff/presentation/staff_labels.dart';
import '../data/till_auth_service.dart';
import '../domain/session_lock_manager.dart';
import '../domain/till_auth_state.dart';
import 'till_brand_panel.dart';

class TillLoginScreen extends ConsumerStatefulWidget {
  const TillLoginScreen({super.key});

  @override
  ConsumerState<TillLoginScreen> createState() => _TillLoginScreenState();
}

class _TillLoginScreenState extends ConsumerState<TillLoginScreen> {
  List<StaffEntry> _staffList = [];
  StaffEntry? _selectedStaff;
  String _pin = '';
  bool _isLoading = false;
  String? _errorMessage;

  /// On a phone (M31) the keypad sits below the names: picking a name
  /// scrolls it into view.
  final _pinCardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    final db = ref.read(tillDatabaseProvider);
    final staff = await db.getAllStaff();
    final lockedId = ref.read(sessionLockManagerProvider).lockedStaffId;
    if (mounted) {
      setState(() {
        _staffList = staff;
        if (lockedId != null) {
          final match = staff.where((s) => s.id == lockedId);
          if (match.isNotEmpty) {
            _selectedStaff = match.first;
          }
        }
        if (staff.isNotEmpty && _selectedStaff == null) {
          _selectedStaff = staff.first;
        }
      });
    }

    // Attempt background sync if online
    try {
      final syncService = ref.read(staffSyncServiceProvider);
      await syncService.syncStaffBundle();
      final updatedStaff = await db.getAllStaff();
      if (mounted) {
        setState(() {
          _staffList = updatedStaff;
          if (_selectedStaff != null) {
            final match = updatedStaff.where((s) => s.id == _selectedStaff!.id);
            if (match.isNotEmpty) {
              _selectedStaff = match.first;
            } else if (updatedStaff.isNotEmpty) {
              _selectedStaff = updatedStaff.first;
            }
          } else if (updatedStaff.isNotEmpty) {
            _selectedStaff = updatedStaff.first;
          }
        });
      }
    } catch (_) {
      // Offline: keep existing local staff
    }
  }

  void _onDigitPressed(String digit) {
    if (_pin.length >= 6) return;
    setState(() {
      _pin += digit;
      _errorMessage = null;
    });
  }

  void _onBackspacePressed() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorMessage = null;
    });
  }

  Future<void> _onConfirmPressed() async {
    if (_selectedStaff == null || _pin.length < 4 || _pin.length > 6) return;

    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Never spin for ever: past this the cashier sees an error and can
      // try again.
      await ref
          .read(tillSessionProvider.notifier)
          .login(staff: _selectedStaff!, pin: _pin)
          .timeout(const Duration(seconds: 20));
      if (mounted) {
        final destination = ref
            .read(sessionLockManagerProvider)
            .onLoginSuccess(staff: _selectedStaff!);
        if (kDebugMode) debugPrint('[login] screen: going to $destination');
        context.go(destination);
      }
    } on TillAuthInvalidPinException {
      if (mounted) {
        setState(() {
          _errorMessage = l10n.loginInvalidPin;
          _pin = '';
        });
      }
    } on TillAuthNotAllowedException {
      if (mounted) {
        setState(() {
          _errorMessage = l10n.loginStaffNotAllowed;
          _pin = '';
        });
      }
    } on TillAuthLockoutException catch (e) {
      if (mounted) {
        final local = e.lockedUntil.toLocal();
        final hh = local.hour.toString().padLeft(2, '0');
        final mm = local.minute.toString().padLeft(2, '0');
        final timeStr = '$hh:$mm';
        setState(() {
          _errorMessage = l10n.loginLockedUntil(timeStr);
          _pin = '';
        });
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[login] screen: failed ${e.runtimeType}');
      if (mounted) {
        setState(() {
          _errorMessage = l10n.enrollmentNetworkError;
          _pin = '';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getInitials(String name) {
    final clean = name.replaceAll(RegExp(r'\([^)]*\)'), '').trim();
    final parts = clean
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '??';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.backgroundDeep,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // The photo panel needs a landscape tablet; phones get the form.
          final wide = constraints.maxWidth >= 1000;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                const SizedBox(
                  key: Key('login-brand-panel'),
                  width: _brandPanelWidth,
                  child: TillBrandPanel(),
                ),
              Expanded(
                child: SafeArea(
                  left: !wide,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Light (M27) is always offline: no banner.
                      if (ref.watch(tillSessionProvider)?.isOffline == true &&
                          ref.watch(capabilitiesProvider).usesServer)
                        _OfflineBanner(text: l10n.loginOfflineSession),
                      Expanded(
                        child: _staffList.isEmpty
                            ? _NoStaff(onRetry: _loadStaff)
                            : _buildForm(context, l10n, wide),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, AppLocalizations l10n, bool wide) {
    final theme = Theme.of(context);
    final pinBlock = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // One line, as in the approved layout: "PIN de Cajera".
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 5,
          children: [
            Text(
              l10n.loginPinFor,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            Text(
              _selectedStaff?.displayName ?? l10n.loginSelectStaff,
              key: const Key('login-selected-name'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _PinDots(length: _pin.length),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Container(
            key: const Key('login-error-banner'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.alertRedBg,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              border: Border.all(color: AppColors.alertRed),
            ),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: AppColors.alertRed),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    );
    final keypad = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: _Keypad(
        onDigit: _onDigitPressed,
        onBackspace: _onBackspacePressed,
        onConfirm: _onConfirmPressed,
        isConfirmEnabled: _pin.length >= 4 && _pin.length <= 6,
        isLoading: _isLoading,
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(wide ? 40 : AppDimensions.paddingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.loginWhoIsServing,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.loginTapNameHint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('login-sync-button'),
                tooltip: l10n.loginRefreshStaff,
                icon: const Icon(Icons.sync_rounded),
                onPressed: _loadStaff,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final (i, staff) in _staffList.indexed)
                _StaffCard(
                  key: Key('staff-tile-${staff.id}'),
                  name: staff.displayName,
                  role: _roleText(staff.role, l10n),
                  initials: _getInitials(staff.displayName),
                  color: _avatarColors[i % _avatarColors.length],
                  isSelected: _selectedStaff?.id == staff.id,
                  onTap: () {
                    setState(() {
                      _selectedStaff = staff;
                      _pin = '';
                      _errorMessage = null;
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final card = _pinCardKey.currentContext;
                      if (card == null || !card.mounted) return;
                      Scrollable.ensureVisible(
                        card,
                        alignment: 1,
                        duration: const Duration(milliseconds: 250),
                        alignmentPolicy:
                            ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
                      );
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 24),
          // A compact card: the PIN line and dots above the keypad.
          Center(
            child: Container(
              key: _pinCardKey,
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.surfaceHighlight),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [pinBlock, const SizedBox(height: 22), keypad],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _brandPanelWidth = 440.0;

/// Avatar colors for the name cards; dark enough for white initials.
const _avatarColors = [
  Color(0xFFC2410C),
  Color(0xFF0F766E),
  Color(0xFF6D28D9),
  Color(0xFFB45309),
  Color(0xFF1D4ED8),
  Color(0xFFBE185D),
];

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('login-offline-session-banner'),
      padding: const EdgeInsets.symmetric(
        vertical: 8,
        horizontal: AppDimensions.paddingMedium,
      ),
      color: AppColors.amberGlow,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: AppColors.primaryAmberHover,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.primaryAmberHover,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoStaff extends StatelessWidget {
  const _NoStaff({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.person_off_rounded,
            size: 64,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppDimensions.paddingMedium),
          Text(
            l10n.loginNoStaff,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppDimensions.paddingMedium),
          ElevatedButton.icon(
            key: const Key('login-retry-sync-button'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.commonRetry),
          ),
        ],
      ),
    );
  }
}

/// Typed digits fill in; four places always show, up to six as typed.
class _PinDots extends StatelessWidget {
  const _PinDots({required this.length});

  final int length;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final places = length > 4 ? length : 4;
    return SizedBox(
      key: const Key('pin-dots-container'),
      height: 24,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < places; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(horizontal: 7),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: i < length ? accent : AppColors.surfaceHighlight,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

/// A person who can sign in: a large card with initials, as in design A.
class _StaffCard extends StatelessWidget {
  const _StaffCard({
    super.key,
    required this.name,
    required this.role,
    required this.initials,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String name;

  /// The role under the name (M28): who manages, who sells, who bakes.
  final String role;
  final String initials;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final radius = BorderRadius.circular(16);
    return SizedBox(
      width: 150,
      height: 138,
      child: Material(
        color: isSelected ? AppColors.amberGlow : AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isSelected ? accent : AppColors.surfaceHighlight,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: color,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    height: 1.2,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                if (role.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    role,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      height: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keys are 100 x 64 dp: larger than the 56 dp minimum for a busy counter.
const _keyWidth = 100.0;
const _keyHeight = 64.0;

/// The soft fill of every key; no border, as in the approved layout.
const _keyFill = Color(0xFFF2F0EC);

ButtonStyle _keyStyle({Color background = _keyFill}) =>
    ElevatedButton.styleFrom(
      elevation: 0,
      backgroundColor: background,
      disabledBackgroundColor: _keyFill,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      padding: EdgeInsets.zero,
    );

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    required this.onConfirm,
    required this.isConfirmEnabled,
    required this.isLoading,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onConfirm;
  final bool isConfirmEnabled;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final accent = Theme.of(context).colorScheme.primary;

    Widget key(Widget button) =>
        SizedBox(width: _keyWidth, height: _keyHeight, child: button);

    Widget digit(String d) => key(
      ElevatedButton(
        key: Key('keypad-$d'),
        style: _keyStyle(),
        onPressed: () => onDigit(d),
        child: Text(
          d,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );

    final ready = isConfirmEnabled && !isLoading;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _KeypadRow(children: [digit('1'), digit('2'), digit('3')]),
        const SizedBox(height: 12),
        _KeypadRow(children: [digit('4'), digit('5'), digit('6')]),
        const SizedBox(height: 12),
        _KeypadRow(children: [digit('7'), digit('8'), digit('9')]),
        const SizedBox(height: 12),
        _KeypadRow(
          children: [
            key(
              ElevatedButton(
                key: const Key('keypad-backspace'),
                style: _keyStyle(),
                onPressed: onBackspace,
                child: const Icon(
                  Icons.backspace_outlined,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            digit('0'),
            key(
              Tooltip(
                message: l10n.commonConfirm,
                child: ElevatedButton(
                  key: const Key('keypad-confirm'),
                  // Turns orange once the PIN is long enough.
                  style: _keyStyle(
                    background: isConfirmEnabled
                        ? AppColors.amberGlow
                        : _keyFill,
                  ),
                  onPressed: ready ? onConfirm : null,
                  child: isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: accent,
                          ),
                        )
                      : Icon(
                          Icons.check_rounded,
                          size: 28,
                          semanticLabel: l10n.commonConfirm,
                          color: isConfirmEnabled
                              ? accent
                              : AppColors.textDisabled,
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One keypad row. Buttons keep their full 72 x 56 dp size whenever the row
/// has room (the 10-inch till always does) and scale down evenly on narrower
/// layouts instead of overflowing.
class _KeypadRow extends StatelessWidget {
  const _KeypadRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final child in children)
          Flexible(
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
      ],
    );
  }
}

/// The role as the staff screens name it; a role this app doesn't know
/// shows as it came.
String _roleText(String role, AppLocalizations l10n) {
  final r = Role.fromJson(role);
  return r == Role.$unknown ? role : roleLabel(r, l10n);
}
