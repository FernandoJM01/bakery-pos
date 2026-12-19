import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_dimensions.dart';
import 'appearance_settings.dart';
import 'backoffice_colors.dart';

class AppTheme {
  /// Everything uses the Claro look (decided 8 Dec 2026).
  static ThemeData get darkTheme => buildTheme(const AppearanceSettings());

  static ThemeData get lightTheme => buildTheme(const AppearanceSettings());

  /// The till's theme: Claro with the chosen accent and till-sized controls.
  /// The theme mode setting is kept for stored settings but no longer used.
  static ThemeData buildTheme(
    AppearanceSettings settings, [
    Brightness? platformBrightness,
  ]) => claro(accent: settings.accentColor.lightColor, till: true);

  /// The back office "Claro" theme (Option A): light, quiet surfaces, one
  /// terracotta accent, tables with a soft header and row dividers. The till uses
  /// the same look through [buildTheme].
  static ThemeData backoffice() => claro();

  /// The Claro theme. [till] makes controls touch-sized (56 dp) and the top
  /// bar compact.
  static ThemeData claro({Color accent = BoColors.accent, bool till = false}) {
    const radius = BorderRadius.all(Radius.circular(8));
    final accentSoft = Color.alphaBlend(
      accent.withValues(alpha: 0.10),
      Colors.white,
    );
    final onAccent =
        contrastRatio(Colors.white, accent) >=
            contrastRatio(BoColors.ink, accent)
        ? Colors.white
        : BoColors.ink;
    final touch = till ? AppDimensions.preferredTouchTarget : 44.0;
    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: accentSoft,
      onPrimaryContainer: accent,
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
    final minSize = WidgetStatePropertyAll<Size>(Size(64, touch));
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: BoColors.page,
      canvasColor: BoColors.page,
      dividerColor: BoColors.border,
      fontFamily: 'Roboto',
      visualDensity: VisualDensity.standard,
      textTheme: TextTheme(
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
      appBarTheme: AppBarTheme(
        backgroundColor: till ? BoColors.surface : BoColors.page,
        foregroundColor: BoColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: till ? 64 : 72,
        titleSpacing: till ? 16 : 32,
        shape: till
            ? const Border(bottom: BorderSide(color: BoColors.border))
            : null,
        titleTextStyle: TextStyle(
          fontSize: till ? 20 : 26,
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
      chipTheme: ChipThemeData(
        backgroundColor: BoColors.surface,
        selectedColor: BoColors.ink,
        checkmarkColor: Colors.white,
        // A selected chip is dark: its text turns white to stay readable.
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : BoColors.body,
          ),
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        side: const BorderSide(color: Color(0xFFD6D3D1)),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 6),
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
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          minimumSize: Size(64, touch),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BoColors.ink,
          backgroundColor: BoColors.surface,
          side: const BorderSide(color: Color(0xFFD6D3D1)),
          minimumSize: Size(64, touch),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: const RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          minimumSize: Size(48, touch),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 1,
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
      inputDecorationTheme: InputDecorationTheme(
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
          borderSide: BorderSide(color: accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: BoColors.danger),
        ),
        labelStyle: TextStyle(color: BoColors.muted),
        hintStyle: TextStyle(color: BoColors.muted),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: accent,
        unselectedLabelColor: BoColors.muted,
        indicatorColor: accent,
        dividerColor: BoColors.border,
        labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        // No tabAlignment here: TabAlignment.start is only valid for
        // scrollable tab bars and throws on the fixed ones (Producción,
        // Horno, Inventario). Scrollable bars set it themselves.
      ),
      dialogTheme: DialogThemeData(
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
          (s) => s.contains(WidgetState.selected) ? accent : null,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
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
