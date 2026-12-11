import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

/// The contract error code of a failed call, or null for network errors.
String? apiErrorCode(Object error) {
  if (error is! DioException) return null;
  final data = error.response?.data;
  return data is Map ? data['code']?.toString() : null;
}

String? apiErrorMessage(Object error) {
  if (error is! DioException) return null;
  final data = error.response?.data;
  return data is Map ? data['message']?.toString() : null;
}

/// Spanish text for errors every admin form shares.
String commonAdminError(AppLocalizations l10n, Object error) {
  switch (apiErrorCode(error)) {
    case 'VALIDATION_FAILED':
      return l10n.validationFailed;
    case 'PERMISSION_DENIED':
      return l10n.adminPermissionDenied;
    case 'NOT_FOUND':
      return l10n.adminNotFound;
    case 'CONFLICT':
      return l10n.adminConflict;
    default:
      return l10n.enrollmentNetworkError;
  }
}

class AdminErrorBanner extends StatelessWidget {
  const AdminErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    // Top-aligned, so a banner given the whole page does not fill it.
    return Align(
      alignment: Alignment.topLeft,
      heightFactor: 1,
      child: _banner(),
    );
  }

  Widget _banner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppDimensions.paddingMedium),
      padding: const EdgeInsets.all(AppDimensions.paddingSmall),
      decoration: BoxDecoration(
        color: BoColors.dangerBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFECDCA)),
      ),
      child: Text(
        message,
        key: const Key('admin-dialog-error'),
        style: const TextStyle(color: BoColors.danger),
      ),
    );
  }
}

/// Asks before a destructive step. Returns true only on an explicit confirm.
Future<bool> confirmAdminAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(message),
      ),
      actions: [
        TextButton(
          key: const Key('confirm-cancel-button'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          key: const Key('confirm-accept-button'),
          style: ElevatedButton.styleFrom(
            backgroundColor: BoColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

/// A status pill with a colored dot: Activo, Pendiente, Revocado…
class AdminStatusChip extends StatelessWidget {
  const AdminStatusChip({
    super.key,
    required this.label,
    this.tone = BoTone.neutral,
  });

  final String label;
  final BoTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: tone.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tone.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// Puts a [DataTable] in a horizontal scroll that is at least as wide as the
/// card, so a narrow table still fills it and a wide one scrolls.
class AdminTableScroll extends StatelessWidget {
  const AdminTableScroll({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.hasBoundedWidth ? constraints.maxWidth : 0,
          ),
          child: child,
        ),
      ),
    );
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

/// 25/10/2026 14:05 in the browser's local time.
String formatAdminDateTime(DateTime value) {
  final t = value.toLocal();
  return '${_two(t.day)}/${_two(t.month)}/${t.year} ${formatAdminTime(t)}';
}

String formatAdminTime(DateTime value) {
  final t = value.toLocal();
  return '${_two(t.hour)}:${_two(t.minute)}';
}
