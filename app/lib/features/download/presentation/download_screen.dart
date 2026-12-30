import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/download/open_link.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../core/theme/brand_logo.dart';
import '../../../l10n/app_localizations.dart';

/// Where the free download of the till app lives on this server.
const latestApkPath = '/v1/app-update/latest/caja.apk';

/// The newest version on the server, or null before the first upload.
final latestAppProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((
  ref,
) async {
  final r = await ref
      .watch(dioProvider)
      .get<Map<String, dynamic>>('/v1/app-update/latest');
  return r.data?['latest'] as Map<String, dynamic>?;
});

/// The page anyone can open (no sign-in) to install the till app on a tablet
/// or a baker's phone: a button, a QR for another device, and the steps.
class DownloadScreen extends ConsumerWidget {
  const DownloadScreen({super.key, this.origin});

  /// The server's address; the browser's own by default.
  final String? origin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final base = origin ?? _browserOrigin();
    final latest = ref.watch(latestAppProvider);
    final version = latest.value?['versionName'] as String?;
    final none = latest.hasValue && latest.value == null;
    final failed = latest.hasError && latest.error is DioException;

    return Scaffold(
      backgroundColor: BoColors.page,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingLarge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.paddingLarge),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandLogo(size: 72),
                    const SizedBox(height: AppDimensions.paddingMedium),
                    Text(
                      l10n.dlTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      version != null
                          ? l10n.dlVersion(version)
                          : none
                          ? l10n.dlNone
                          : failed
                          ? l10n.dlError
                          : '',
                      key: const Key('download-version'),
                      style: const TextStyle(color: BoColors.muted),
                    ),
                    const SizedBox(height: AppDimensions.paddingLarge),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('download-button'),
                        icon: const Icon(Icons.download_rounded),
                        label: Text(l10n.dlButton),
                        onPressed: version == null
                            ? null
                            : () => openLink('$base$latestApkPath'),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.paddingLarge),
                    Text(l10n.dlScan, textAlign: TextAlign.center),
                    const SizedBox(height: AppDimensions.paddingSmall),
                    QrImageView(
                      key: const Key('download-qr'),
                      data: '$base/descargar',
                      size: 180,
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(height: AppDimensions.paddingLarge),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.dlStepsTitle,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.paddingSmall),
                    for (final (i, step) in [
                      l10n.dlStepTailscale,
                      l10n.dlStep1,
                      l10n.dlStep2,
                      l10n.dlStep3,
                      l10n.dlStep4,
                    ].indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 22,
                              child: Text(
                                (i + 1).toString(),
                                style: const TextStyle(
                                  color: BoColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Expanded(child: Text(step)),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppDimensions.paddingSmall),
                    Text(
                      l10n.dlKioskNote,
                      style: const TextStyle(color: BoColors.muted),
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

/// The page's own server (empty outside a browser, as in tests).
String _browserOrigin() {
  final u = Uri.base;
  return u.scheme == 'http' || u.scheme == 'https' ? u.origin : '';
}
