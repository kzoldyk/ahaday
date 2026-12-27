import 'package:flutter/material.dart';

class AppColors {
  // Primary ink
  static const Color primary = Color(0xFF161614);
  static const Color primaryDark = Color(0xFF0D0D0C);
  static const Color primaryLight = Color(0xFF1E5A40);
  static const Color primaryPale = Color(0xFFEFECE6);

  // Quiet deep emerald accent (completion check, streak dot, tiny progress arcs)
  static const Color accent = Color(0xFF1E5A40);
  static const Color accentLight = Color(0xFFEDF4F0);

  // Neutrals
  static const Color background = Color(0xFFFAF8F4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE6E2DA);

  // Text
  static const Color textPrimary = Color(0xFF161614);
  static const Color textSecondary = Color(0xFF5C5952);
  static const Color textTertiary = Color(0xFF706D66);

  // Muted categories
  static const Color health = Color(0xFF8C3B37);
  static const Color communication = Color(0xFF335175);

  // Feedback
  static const Color success = Color(0xFF1E5A40);
  static const Color warning = Color(0xFF8A5E2B);
  static const Color error = Color(0xFF9E2A2B);

  // Streak
  static const Color streakActive = Color(0xFF1E5A40);
  static const Color streakInactive = Color(0xFFE6E2DA);
}

/// Editorial & Refined color palette supporting Light, Warm Paper, and Dark.
///
/// Core text and interactive contrast ratios pass WCAG AA (>= 4.5:1).
/// [primary] is ink (charcoal on paper, off-white on obsidian).
/// [accent] is reserved strictly for completion checks, streak dots, and
/// progress arcs.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color primary;
  final Color onPrimary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primaryPale;
  final Color accent;
  final Color accentLight;
  final Color error;
  final Color errorBg;
  final Color errorBorder;
  final Color successBg;
  final Color streakActive;

  const AppPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.onPrimary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primaryPale,
    required this.accent,
    required this.accentLight,
    required this.error,
    required this.errorBg,
    required this.errorBorder,
    required this.successBg,
    required this.streakActive,
  });

  bool get isDark => brightness == Brightness.dark;

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFFAF8F4),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE6E2DA),
    textPrimary: Color(0xFF161614),
    textSecondary: Color(0xFF5C5952),
    textTertiary: Color(0xFF706D66),
    primary: Color(0xFF161614),
    onPrimary: Color(0xFFFAF8F4),
    primaryDark: Color(0xFF0D0D0C),
    primaryLight: Color(0xFF4F4C46),
    primaryPale: Color(0xFFEFECE6),
    accent: Color(0xFF1E5A40),
    accentLight: Color(0xFFEDF4F0),
    error: Color(0xFF9E2A2B),
    errorBg: Color(0xFFF9ECEB),
    errorBorder: Color(0xFFE9C9C7),
    successBg: Color(0xFFEDF4F0),
    streakActive: Color(0xFF1E5A40),
  );

  static const AppPalette warm = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF3EDE2),
    surface: Color(0xFFFBF8F1),
    border: Color(0xFFE0D7C8),
    textPrimary: Color(0xFF1D1A15),
    textSecondary: Color(0xFF5A5349),
    textTertiary: Color(0xFF635C52),
    primary: Color(0xFF1D1A15),
    onPrimary: Color(0xFFFBF8F1),
    primaryDark: Color(0xFF12100C),
    primaryLight: Color(0xFF524B42),
    primaryPale: Color(0xFFE8E0D2),
    accent: Color(0xFF1E5A40),
    accentLight: Color(0xFFE4EDE6),
    error: Color(0xFF9E2A2B),
    errorBg: Color(0xFFF6E6E3),
    errorBorder: Color(0xFFE4C4BF),
    successBg: Color(0xFFE4EDE6),
    streakActive: Color(0xFF1E5A40),
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF0D0D0C),
    surface: Color(0xFF161614),
    border: Color(0xFF262522),
    textPrimary: Color(0xFFF2F0EC),
    textSecondary: Color(0xFF9E9B93),
    // #85827A hits 4.72:1 on #161614 surface (AA compliant).
    textTertiary: Color(0xFF85827A),
    primary: Color(0xFFF2F0EC),
    onPrimary: Color(0xFF0D0D0C),
    primaryDark: Color(0xFFDCD9D2),
    primaryLight: Color(0xFFB7B4AC),
    primaryPale: Color(0xFF1F1E1C),
    accent: Color(0xFF5BB98C),
    accentLight: Color(0xFF14211B),
    error: Color(0xFFF2A2A0),
    errorBg: Color(0xFF2A1515),
    errorBorder: Color(0xFF472323),
    successBg: Color(0xFF14211B),
    streakActive: Color(0xFF5BB98C),
  );

  @override
  AppPalette copyWith({
    Brightness? brightness,
    Color? bg,
    Color? surface,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? primary,
    Color? onPrimary,
    Color? primaryDark,
    Color? primaryLight,
    Color? primaryPale,
    Color? accent,
    Color? accentLight,
    Color? error,
    Color? errorBg,
    Color? errorBorder,
    Color? successBg,
    Color? streakActive,
  }) {
    return AppPalette(
      brightness: brightness ?? this.brightness,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryDark: primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
      primaryPale: primaryPale ?? this.primaryPale,
      accent: accent ?? this.accent,
      accentLight: accentLight ?? this.accentLight,
      error: error ?? this.error,
      errorBg: errorBg ?? this.errorBg,
      errorBorder: errorBorder ?? this.errorBorder,
      successBg: successBg ?? this.successBg,
      streakActive: streakActive ?? this.streakActive,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      primaryPale: Color.lerp(primaryPale, other.primaryPale, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentLight: Color.lerp(accentLight, other.accentLight, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorBg: Color.lerp(errorBg, other.errorBg, t)!,
      errorBorder: Color.lerp(errorBorder, other.errorBorder, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      streakActive: Color.lerp(streakActive, other.streakActive, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
