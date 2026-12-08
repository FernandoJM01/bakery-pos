import 'package:bakery_pos/core/theme/app_theme.dart';
import 'package:bakery_pos/core/theme/appearance_settings.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Claro theme contrast (WCAG)', () {
    test('primary text meets AAA on the page and on cards', () {
      for (final theme in [
        AppTheme.buildTheme(const AppearanceSettings()),
        AppTheme.backoffice(),
      ]) {
        final text = theme.colorScheme.onSurface;
        expect(
          AppTheme.contrastRatio(text, theme.scaffoldBackgroundColor),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          AppTheme.contrastRatio(text, theme.colorScheme.surface),
          greaterThanOrEqualTo(7.0),
        );
      }
    });

    test('muted text and every status color meet AA', () {
      for (final bg in [BoColors.page, BoColors.surface, BoColors.header]) {
        expect(
          AppTheme.contrastRatio(BoColors.muted, bg),
          greaterThanOrEqualTo(4.5),
        );
      }
      for (final tone in BoTone.values) {
        expect(
          AppTheme.contrastRatio(tone.text, tone.background),
          greaterThanOrEqualTo(4.5),
          reason: tone.name,
        );
      }
    });

    test('the till is always light, whatever mode was saved before', () {
      for (final mode in AppThemeMode.values) {
        final theme = AppTheme.buildTheme(AppearanceSettings(themeMode: mode));
        expect(theme.brightness, Brightness.light);
      }
    });

    test('every accent meets AA for button text and as text on white', () {
      for (final accent in AppAccentColor.values) {
        final theme = AppTheme.buildTheme(
          AppearanceSettings(accentColor: accent),
        );
        final primary = theme.colorScheme.primary;
        expect(
          AppTheme.contrastRatio(theme.colorScheme.onPrimary, primary),
          greaterThanOrEqualTo(4.5),
          reason: accent.name,
        );
        expect(
          AppTheme.contrastRatio(primary, Colors.white),
          greaterThanOrEqualTo(4.5),
          reason: accent.name,
        );
      }
    });
  });
}
