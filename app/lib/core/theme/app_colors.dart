import 'package:flutter/material.dart';

import 'backoffice_colors.dart';

/// The shared palette, now the "Claro" look everywhere (8 Dec 2026). The
/// names stay so till screens keep their meaning: backgrounds are light,
/// text is dark, and [backgroundDeep] is the near-white used on the accent.
class AppColors {
  // Backgrounds
  static const Color backgroundDeep = BoColors.page;
  static const Color surfaceCard = BoColors.surface;
  static const Color surfaceHighlight = BoColors.border;
  static const Color surfaceElevated = BoColors.header;

  // Accent
  static const Color primaryAmber = BoColors.accent;
  static const Color primaryAmberHover = Color(0xFF9A3412);
  static const Color amberGlow = BoColors.accentSoft;

  // Status
  static const Color successGreen = BoColors.success;
  static const Color successGreenBg = BoColors.successBg;
  static const Color warningOrange = BoColors.warning;
  static const Color alertRed = BoColors.danger;
  static const Color alertRedBg = BoColors.dangerBg;

  // Text
  static const Color textPrimary = BoColors.ink;
  static const Color textMuted = BoColors.muted;
  static const Color textDisabled = Color(0xFFA8A29E);
}
