import 'package:flutter/material.dart';

class AppColors {
  // Primary brand
  static const Color primary = Color(0xFF2D6A4F);      // deep green
  static const Color primaryDark = Color(0xFF1F5A40);  // darker green, completed states (white text passes AA)
  static const Color primaryLight = Color(0xFF52B788); // medium green
  static const Color primaryPale = Color(0xFFD8F3DC);  // pale green

  // Accent (darkened so amber text meets WCAG AA on pale amber and white)
  static const Color accent = Color(0xFF9A3412);
  static const Color accentLight = Color(0xFFFFE8D6);  // pale amber

  // Neutrals
  static const Color background = Color(0xFFFAFAF8);   // warm off-white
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
