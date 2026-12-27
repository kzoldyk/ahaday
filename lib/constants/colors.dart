import 'package:flutter/material.dart';

class AppColors {
  // Primary brand
  static const Color primary = Color(0xFF2D6A4F); // deep green
  static const Color primaryDark =
      Color(0xFF1F5A40); // darker green, completed states (white text passes AA)
  static const Color primaryLight = Color(0xFF52B788); // medium green
  static const Color primaryPale = Color(0xFFD8F3DC); // pale green

  // Accent (darkened so amber text meets WCAG AA on pale amber and white)
  static const Color accent = Color(0xFF9A3412);
  static const Color accentLight = Color(0xFFFFE8D6); // pale amber

  // Neutrals
  static const Color background = Color(0xFFFAFAF8); // warm off-white
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE8E8E4);

  // Text
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textTertiary = Color(0xFF6B7280);

  // Categories
  static const Color health = Color(0xFFE63946);
  static const Color communication = Color(0xFF4361EE);

  // Feedback
  static const Color success = Color(0xFF2D6A4F);
  static const Color warning = Color(0xFFF4A261);
  static const Color error = Color(0xFFB91C1C);

  // Streak
  static const Color streakActive = Color(0xFFB45309);
  static const Color streakInactive = Color(0xFFE8E8E4);
}

/// Semantic color palette supporting Light, Warm Paper, and True Dark themes.
///
/// Core text and primary contrast ratios pass WCAG AA (>= 4.5:1).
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
    bg: Color(0xFFF5F7F5),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE3E8E4),
    textPrimary: Color(0xFF111613),
    textSecondary: Color(0xFF4F5B54),
    textTertiary: Color(0xFF5E6B63),
    primary: Color(0xFF1E5A40),
    onPrimary: Color(0xFFFFFFFF),
    primaryDark: Color(0xFF164430),
    primaryLight: Color(0xFF52B788),
    primaryPale: Color(0xFFD8F3DC),
    accent: Color(0xFF9A3412),
    accentLight: Color(0xFFFFEDD5),
    error: Color(0xFFB42318),
    errorBg: Color(0xFFFEE4E2),
    errorBorder: Color(0xFFFECDCA),
    successBg: Color(0xFFECFDF3),
    streakActive: Color(0xFFB45309),
  );

  static const AppPalette warm = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF4EFE6),
    surface: Color(0xFFFCF9F3),
    border: Color(0xFFE5DCCB),
    textPrimary: Color(0xFF1F1B14),
    textSecondary: Color(0xFF595044),
    textTertiary: Color(0xFF665B4D),
    primary: Color(0xFF1E5A40),
    onPrimary: Color(0xFFFFFFFF),
    primaryDark: Color(0xFF164430),
    primaryLight: Color(0xFF52B788),
    primaryPale: Color(0xFFDFECDD),
    accent: Color(0xFF9A3412),
    accentLight: Color(0xFFFCE6C9),
    error: Color(0xFFB42318),
    errorBg: Color(0xFFFCE2DE),
    errorBorder: Color(0xFFF8C9C3),
    successBg: Color(0xFFE8F3E5),
    streakActive: Color(0xFF9A3412),
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF0C0E0D),
    surface: Color(0xFF151917),
    border: Color(0xFF262C29),
    textPrimary: Color(0xFFF2F5F3),
    textSecondary: Color(0xFFA8B3AC),
    textTertiary: Color(0xFF8B9890),
    primary: Color(0xFF6EE7B7),
    onPrimary: Color(0xFF07261A),
    primaryDark: Color(0xFF34D399),
    primaryLight: Color(0xFF34D399),
    primaryPale: Color(0xFF132E1E),
    accent: Color(0xFFFDBA74),
    accentLight: Color(0xFF382112),
    error: Color(0xFFFCA5A5),
    errorBg: Color(0xFF3A1718),
    errorBorder: Color(0xFF5C2426),
    successBg: Color(0xFF132E1E),
    streakActive: Color(0xFFFDBA74),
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
