import 'package:bakery_pos/features/download/presentation/download_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../admin_test_harness.dart';

void main() {
  testWidgets('shows the newest version, the button, a QR and the steps', (
    tester,
  ) async {
    await pumpAdminScreen(
      tester,
      const DownloadScreen(origin: 'https://pos.example'),
    );
    expect(find.text('Versión 1.1.7'), findsOneWidget);
    final button = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('download-button')),
    );
    expect(button.onPressed, isNotNull);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Cómo instalarla'), findsOneWidget);
  });
}
