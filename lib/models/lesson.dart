import 'package:flutter/cupertino.dart';

/// Shared display metadata for each lesson pillar.
///
/// Every accent color meets WCAG AA (>= 4.5:1) against its own tint in both
/// light and dark modes.
class CategoryMeta {
  final String id;
  final String label;
  final String shortLabel;
  final String emoji;
  final Color accent;
  final Color bg;
  final IconData icon;
  final Color darkAccent;
  final Color darkBg;

  const CategoryMeta(
    this.id,
    this.label,
    this.shortLabel,
    this.emoji,
    this.accent,
    this.bg, {
    required this.icon,
    required this.darkAccent,
    required this.darkBg,
  });

  Color accentFor(bool isDark) => isDark ? darkAccent : accent;
  Color bgFor(bool isDark) => isDark ? darkBg : bg;
}

const Map<String, CategoryMeta> categoryMeta = {
  'health': CategoryMeta(
    'health',
    'Health & Medicines',
    'Health',
    '❤️',
    Color(0xFF8C3B37),
    Color(0xFFF1EEE8),
    icon: CupertinoIcons.heart,
    darkAccent: Color(0xFFD6908B),
    darkBg: Color(0xFF1C1B19),
  ),
  'communication': CategoryMeta(
    'communication',
    'People & Social Skills',
    'People',
    '💬',
    Color(0xFF335175),
    Color(0xFFF1EEE8),
    icon: CupertinoIcons.chat_bubble_2,
    darkAccent: Color(0xFF93AEC9),
    darkBg: Color(0xFF1C1B19),
  ),
  'money': CategoryMeta(
    'money',
    'Money & Hidden Perks',
    'Money',
    '💰',
    Color(0xFF1E5A40),
    Color(0xFFF1EEE8),
    icon: CupertinoIcons.creditcard,
    darkAccent: Color(0xFF5BB98C),
    darkBg: Color(0xFF1C1B19),
  ),
  'life': CategoryMeta(
    'life',
    'Body, Clubs & Hacks',
    'Life',
    '🌿',
    Color(0xFF7D5427),
    Color(0xFFF1EEE8),
    icon: CupertinoIcons.sparkles,
    darkAccent: Color(0xFFCFA87E),
    darkBg: Color(0xFF1C1B19),
  ),
};

const CategoryMeta _fallbackCategoryMeta = CategoryMeta(
  'other',
  'General',
  'General',
  '📘',
  Color(0xFF4F4C46),
  Color(0xFFF1EEE8),
  icon: CupertinoIcons.book,
  darkAccent: Color(0xFFB7B4AC),
  darkBg: Color(0xFF1C1B19),
);

CategoryMeta metaFor(String category) =>
    categoryMeta[category] ?? _fallbackCategoryMeta;

class LessonSection {
  final String heading;
  final String body;

  const LessonSection({
    required this.heading,
    required this.body,
  });

  factory LessonSection.fromJson(Map<String, dynamic> json) {
    return LessonSection(
      heading: json['heading'] as String,
      body: json['body'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'heading': heading,
    'body': body,
  };
}

class Lesson {
  final String id;
  final String title;
  final String category; // key in categoryMeta, e.g. 'health' | 'communication' | 'money' | 'life'
  final List<String> tags;
  final int estimatedMinutes;
  final String hook;
  final List<LessonSection> sections;
  final String? example;
  final String? commonMistake;
  final String reflection;
  final String takeaway;
  final String source;
  final String reviewDate;
  final String publishedAt;

  const Lesson({
    required this.id,
    required this.title,
    required this.category,
    required this.tags,
    required this.estimatedMinutes,
    required this.hook,
    required this.sections,
    this.example,
    this.commonMistake,
    required this.reflection,
    required this.takeaway,
    required this.source,
    required this.reviewDate,
    required this.publishedAt,
  });
}

class UserStreak {
  final String userId;
  int currentStreak;
  int longestStreak;
  String? lastCompletedDate;

  UserStreak({
    required this.userId,
    required this.currentStreak,
    required this.longestStreak,
    this.lastCompletedDate,
  });

  factory UserStreak.fromJson(Map<String, dynamic> json) {
    return UserStreak(
      userId: json['userId'] as String? ?? 'local',
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      lastCompletedDate: json['lastCompletedDate'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'lastCompletedDate': lastCompletedDate,
  };
}

class OnboardingData {
  final String focusArea; // 'all' | 'health' | 'communication' | 'money' | 'life'
  final String? name;

  const OnboardingData({
    required this.focusArea,
    this.name,
  });

  factory OnboardingData.fromJson(Map<String, dynamic> json) {
    return OnboardingData(
      focusArea: json['focusArea'] as String? ?? 'all',
      name: json['name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'focusArea': focusArea,
    if (name != null) 'name': name,
  };
}
