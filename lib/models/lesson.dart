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
    Color(0xFFB42318),
    Color(0xFFFEE4E2),
    icon: CupertinoIcons.heart_fill,
    darkAccent: Color(0xFFFCA5A5),
    darkBg: Color(0xFF3A1718),
  ),
  'communication': CategoryMeta(
    'communication',
    'People & Social Skills',
    'People',
    '💬',
    Color(0xFF1D4ED8),
    Color(0xFFDBEAFE),
    icon: CupertinoIcons.chat_bubble_2_fill,
    darkAccent: Color(0xFF93C5FD),
    darkBg: Color(0xFF152542),
  ),
  'money': CategoryMeta(
    'money',
    'Money & Hidden Perks',
    'Money',
    '💰',
    Color(0xFF166534),
    Color(0xFFDCFCE7),
    icon: CupertinoIcons.creditcard_fill,
    darkAccent: Color(0xFF86EFAC),
    darkBg: Color(0xFF132E1E),
  ),
  'life': CategoryMeta(
    'life',
    'Body, Clubs & Hacks',
    'Life',
    '🌿',
    Color(0xFF9A3412),
    Color(0xFFFFEDD5),
    icon: CupertinoIcons.sparkles,
    darkAccent: Color(0xFFFDBA74),
    darkBg: Color(0xFF382112),
  ),
};

const CategoryMeta _fallbackCategoryMeta = CategoryMeta(
  'other',
  'General',
  'General',
  '📘',
  Color(0xFF374151),
  Color(0xFFF3F4F6),
  icon: CupertinoIcons.book_fill,
  darkAccent: Color(0xFFD1D5DB),
  darkBg: Color(0xFF1F2937),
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
