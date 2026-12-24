import 'dart:convert';

import 'package:bakery_pos/core/storage/secure_storage.dart';
import 'package:bakery_pos/features/auth/presentation/till_brand_panel.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:bakery_pos/core/theme/brand_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// A 1 x 1 PNG, so Image.memory decodes something real.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

Widget _panel({required List<BrandSlide> slides, bool reduceMotion = false}) {
  return ProviderScope(
    overrides: [
      brandSlidesProvider.overrideWith((ref) async => slides),
      enrolledBranchNameProvider.overrideWith((ref) async => 'Sucursal Centro'),
    ],
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(440, 800),
          disableAnimations: reduceMotion,
        ),
        child: const Scaffold(
          body: SizedBox(width: 440, height: 800, child: TillBrandPanel()),
        ),
      ),
    ),
  );
}

void main() {
  final slides = <BrandSlide>[
    (bytes: _png, name: 'Concha'),
    (bytes: _png, name: 'Cuernito'),
    (bytes: _png, name: 'Baguette'),
  ];

  testWidgets('shows the branch, the clock and the first product', (
    tester,
  ) async {
    await tester.pumpWidget(_panel(slides: slides));
    await tester.pump();
    await tester.pump();

    expect(find.text('Sucursal Centro'), findsOneWidget);
    expect(find.byKey(const Key('brand-clock')), findsOneWidget);
    expect(find.text('Recién horneado: Concha'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(3));
  });

  testWidgets('moves to the next photo every six seconds', (tester) async {
    await tester.pumpWidget(_panel(slides: slides));
    await tester.pump();
    await tester.pump();

    await tester.pump(TillBrandPanel.slideDuration);
    await tester.pump(TillBrandPanel.fadeDuration);
    expect(find.text('Recién horneado: Cuernito'), findsOneWidget);

    await tester.pump(TillBrandPanel.slideDuration);
    await tester.pump(TillBrandPanel.fadeDuration);
    expect(find.text('Recién horneado: Baguette'), findsOneWidget);
  });

  testWidgets('stays still when the device asks for less motion', (
    tester,
  ) async {
    await tester.pumpWidget(_panel(slides: slides, reduceMotion: true));
    await tester.pump();
    await tester.pump();

    await tester.pump(TillBrandPanel.slideDuration * 2);
    expect(find.text('Recién horneado: Concha'), findsOneWidget);
  });

  testWidgets('without photos it shows the warm background only', (
    tester,
  ) async {
    await tester.pumpWidget(_panel(slides: const []));
    await tester.pump();
    await tester.pump();

    expect(find.byIcon(Icons.bakery_dining_rounded), findsOneWidget);
    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.byKey(const Key('brand-caption')), findsNothing);
  });
}
