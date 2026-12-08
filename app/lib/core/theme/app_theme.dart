import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'appearance_settings.dart';
import 'backoffice_colors.dart';

class AppTheme {
  /// Backward compatible default espresso dark theme.
  static ThemeData get darkTheme => buildTheme(const AppearanceSettings());

  /// Default light crema theme.
  static ThemeData get lightTheme =>
      buildTheme(const AppearanceSettings(themeMode: AppThemeMode.crema));

  /// Builds a ThemeData customized by [AppearanceSettings].
  static ThemeData buildTheme(
    AppearanceSettings settings, [
    Brightness? platformBrightness,
  ]) {
    final effectiveBrightness = switch (settings.themeMode) {
      AppThemeMode.espresso => Brightness.dark,
      AppThemeMode.crema => Brightness.light,
      AppThemeMode.highContrast => Brightness.dark,
      AppThemeMode.system => platformBrightness ?? Brightness.dark,
    };

    final isDark = effectiveBrightness == Brightness.dark;
    final isHighContrast = settings.themeMode == AppThemeMode.highContrast;

    final Color background;
    final Color surface;
    final Color textPrimary;
    final Color textMuted;
    final Color border;

    if (isHighContrast) {
      background = const Color(0xFF000000);
      surface = const Color(0xFF000000);
      textPrimary = const Color(0xFFFFFFFF);
      textMuted = const Color(0xFFE0E0E0);
      border = const Color(0xFFFFFFFF);
    } else if (isDark) {
      background = AppColors.backgroundDeep;
      surface = AppColors.surfaceCard;
      textPrimary = AppColors.textPrimary;
      textMuted = AppColors.textMuted;
      border = AppColors.surfaceHighlight;
    } else {
      // Crema light theme
      background = const Color(0xFFFBF9F5);
      surface = const Color(0xFFFFFFFF);
      textPrimary = const Color(0xFF1E1B19);
      textMuted = const Color(0xFF5E554D);
      border = const Color(0xFFE6DEC5);
    }

    final primaryAccent = settings.accentColor.colorFor(
      settings.themeMode,
      isDark: isDark,
    );

    // On-primary text color chosen to maximize contrast against the primary accent
    final whiteContrast = contrastRatio(const Color(0xFFFFFFFF), primaryAccent);
    final darkContrast = contrastRatio(const Color(0xFF141211), primaryAccent);
    final onPrimary = whiteContrast >= darkContrast
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF141211);

    final colorScheme = ColorScheme(
      brightness: effectiveBrightness,
      primary: primaryAccent,
      onPrimary: onPrimary,
      secondary: primaryAccent,
      onSecondary: onPrimary,
      surface: surface,
      onSurface: textPrimary,
      error: AppColors.alertRed,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: effectiveBrightness,
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          side: BorderSide(
            color: isHighContrast ? border : border,
            width: isHighContrast ? 2.0 : 1.0,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        selectedIconTheme: IconThemeData(color: primaryAccent),
        unselectedIconTheme: IconThemeData(color: textMuted),
        selectedLabelTextStyle: TextStyle(
          color: primaryAccent,
          fontWeight: FontWeight.bold,
        ),
        unselectedLabelTextStyle: TextStyle(color: textMuted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryAccent,
          foregroundColor: onPrimary,
          minimumSize: const Size(
            AppDimensions.preferredTouchTarget,
            AppDimensions.preferredTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.paddingLarge,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            side: isHighContrast
                ? const BorderSide(color: Colors.white, width: 2)
                : BorderSide.none,
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryAccent,
          side: BorderSide(color: primaryAccent, width: isHighContrast ? 2 : 1),
          minimumSize: const Size(
            AppDimensions.preferredTouchTarget,
            AppDimensions.preferredTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.paddingLarge,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryAccent,
          foregroundColor: onPrimary,
          minimumSize: const Size(
            AppDimensions.preferredTouchTarget,
            AppDimensions.preferredTouchTarget,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            side: isHighContrast
                ? const BorderSide(color: Colors.white, width: 2)
                : BorderSide.none,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isHighContrast ? Colors.black : surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.paddingMedium,
          vertical: AppDimensions.paddingMedium,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          borderSide: BorderSide(
            color: isHighContrast ? Colors.white : border,
            width: isHighContrast ? 2 : 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          borderSide: BorderSide(
            color: isHighContrast ? Colors.white : border,
            width: isHighContrast ? 2 : 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          borderSide: BorderSide(color: primaryAccent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          borderSide: const BorderSide(color: AppColors.alertRed),
        ),
        labelStyle: TextStyle(color: textMuted),
        hintStyle: TextStyle(color: textMuted.withValues(alpha: 0.6)),
      ),
    );
  }

  /// The back office "Claro" theme (Option A): light, quiet surfaces, one
  /// terracotta accent, tables with a soft header and row dividers. The till
  /// keeps its own appearance settings.
  static ThemeData backoffice() {
    const radius = BorderRadius.all(Radius.circular(8));
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: BoColors.accent,
      onPrimary: Colors.white,
      primaryContainer: BoColors.accentSoft,
      onPrimaryContainer: BoColors.accent,
      secondary: BoColors.ink,
      onSecondary: Colors.white,
      secondaryContainer: BoColors.neutralBg,
      onSecondaryContainer: BoColors.ink,
      surface: BoColors.surface,
      onSurface: BoColors.ink,
      onSurfaceVariant: BoColors.muted,
      surfaceContainerLowest: BoColors.surface,
      surfaceContainerLow: BoColors.header,
      surfaceContainer: BoColors.header,
      surfaceContainerHigh: BoColors.neutralBg,
      surfaceContainerHighest: BoColors.neutralBg,
      outline: Color(0xFFD6D3D1),
      outlineVariant: BoColors.border,
      error: BoColors.danger,
      onError: Colors.white,
      errorContainer: BoColors.dangerBg,
      onErrorContainer: BoColors.danger,
    );
    final buttonShape = WidgetStatePropertyAll<OutlinedBorder>(
      const RoundedRectangleBorder(borderRadius: radius),
    );
    const buttonPadding = WidgetStatePropertyAll<EdgeInsetsGeometry>(
      EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
    const buttonText = WidgetStatePropertyAll<TextStyle>(
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    );
    const minSize = WidgetStatePropertyAll<Size>(Size(64, 44));
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: BoColors.page,
      canvasColor: BoColors.page,
      dividerColor: BoColors.border,
      fontFamily: 'Roboto',
      visualDensity: VisualDensity.standard,
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(fontSize: 14),
        bodySmall: TextStyle(fontSize: 12, color: BoColors.muted),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: BoColors.muted,
        ),
      ).apply(bodyColor: BoColors.ink, displayColor: BoColors.ink),
      appBarTheme: const AppBarTheme(
        backgroundColor: BoColors.page,
        foregroundColor: BoColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 72,
        titleSpacing: 32,
        titleTextStyle: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: BoColors.ink,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: const CardThemeData(
        color: BoColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.symmetric(vertical: 6),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: BoColors.border),
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: const WidgetStatePropertyAll(BoColors.header),
        headingRowHeight: 44,
        headingTextStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: BoColors.muted,
        ),
        dataRowMinHeight: 52,
        dataRowMaxHeight: 64,
        dataTextStyle: const TextStyle(fontSize: 14, color: BoColors.ink),
        dataRowColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.hovered) ? BoColors.header : null,
        ),
        horizontalMargin: 16,
        columnSpacing: 32,
        dividerThickness: 1,
      ),
      dividerTheme: const DividerThemeData(
        color: BoColors.divider,
        thickness: 1,
        space: 1,
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: BoColors.surface,
        selectedColor: BoColors.ink,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: BoColors.body,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        side: BorderSide(color: Color(0xFFD6D3D1)),
        shape: StadiumBorder(),
        padding: EdgeInsets.symmetric(horizontal: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          padding: buttonPadding,
          textStyle: buttonText,
          minimumSize: minSize,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BoColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: const RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BoColors.ink,
          backgroundColor: BoColors.surface,
          side: const BorderSide(color: Color(0xFFD6D3D1)),
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: const RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: BoColors.accent,
          minimumSize: const Size(48, 44),
          shape: const RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: BoColors.accent,
        foregroundColor: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: BoColors.surface,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: Color(0xFFD6D3D1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: Color(0xFFD6D3D1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: BoColors.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: BoColors.danger),
        ),
        labelStyle: TextStyle(color: BoColors.muted),
        hintStyle: TextStyle(color: BoColors.muted),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: BoColors.accent,
        unselectedLabelColor: BoColors.muted,
        indicatorColor: BoColors.accent,
        dividerColor: BoColors.border,
        labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        tabAlignment: TabAlignment.start,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: BoColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: BoColors.ink,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BoColors.ink,
        contentTextStyle: TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: BoColors.muted,
        subtitleTextStyle: TextStyle(fontSize: 13, color: BoColors.muted),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: BoColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? BoColors.accent : null,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: BoColors.accent,
      ),
    );
  }

  /// Calculates WCAG 2.1 relative luminance for a color.
  static double relativeLuminance(Color color) {
    double channel(double value) {
      return value <= 0.03928
          ? value / 12.92
          : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(color.r) +
        0.7152 * channel(color.g) +
        0.0722 * channel(color.b);
  }

  /// Calculates WCAG 2.1 contrast ratio between two colors (range 1:1 to 21:1).
  static double contrastRatio(Color c1, Color c2) {
    final l1 = relativeLuminance(c1);
    final l2 = relativeLuminance(c2);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }
}
