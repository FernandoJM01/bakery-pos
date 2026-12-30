import 'package:flutter/material.dart';

/// Back office "Claro" look (Option A, chosen by Fernando on 8 Dec 2026).
/// Every text color passes 4.5:1 on white and on [page].
class BoColors {
  static const Color page = Color(0xFFF7F7F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF1C1917);
  static const Color body = Color(0xFF44403C);
  static const Color muted = Color(0xFF57534E);
  static const Color border = Color(0xFFE7E5E4);
  static const Color divider = Color(0xFFF0EFED);
  static const Color header = Color(0xFFFAFAF9);
  static const Color hover = Color(0xFFF5F5F4);

  static const Color accent = Color(0xFFC2410C);
  static const Color accentSoft = Color(0xFFFFF1E8);

  /// Text on accentSoft (selected ranges, quick ranges).
  static const Color accentInk = Color(0xFF9A3412);

  /// Days outside the allowed range; not readable text.
  static const Color disabled = Color(0xFFA8A29E);

  static const Color success = Color(0xFF067647);
  static const Color successBg = Color(0xFFECFDF3);
  static const Color successDot = Color(0xFF17B26A);
  static const Color warning = Color(0xFFB54708);
  static const Color warningBg = Color(0xFFFFFAEB);
  static const Color warningDot = Color(0xFFF79009);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerBg = Color(0xFFFEF3F2);
  static const Color dangerDot = Color(0xFFF04438);
  // "Info" (open shifts, roles, notes) in terracotta, not blue: the Claro
  // palette has no blue (Fernando, Dec 2026).
  static const Color info = Color(0xFF9A3412);
  static const Color infoBg = Color(0xFFFFF1E8);
  static const Color infoDot = Color(0xFFC2410C);
  static const Color neutral = Color(0xFF44403C);
  static const Color neutralBg = Color(0xFFF5F5F4);
  static const Color neutralDot = Color(0xFFA8A29E);
}

/// How a status reads at a glance.
enum BoTone {
  success(BoColors.success, BoColors.successBg, BoColors.successDot),
  warning(BoColors.warning, BoColors.warningBg, BoColors.warningDot),
  danger(BoColors.danger, BoColors.dangerBg, BoColors.dangerDot),
  info(BoColors.info, BoColors.infoBg, BoColors.infoDot),
  neutral(BoColors.neutral, BoColors.neutralBg, BoColors.neutralDot);

  const BoTone(this.text, this.background, this.dot);

  final Color text;
  final Color background;
  final Color dot;
}
