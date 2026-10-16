import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lesson.dart';

class StorageService {
  static const String _onboardingCompletedKey = '@ahaday_onboarding_completed';
  static const String _onboardingDataKey = '@ahaday_onboarding_data';
  static const String _streakKey = '@ahaday_user_streak';
  static const String _completedLessonsKey = '@ahaday_completed_lessons';

  static String _getTodayString() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static String _getYesterdayString() {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return '${yesterday.year.toString().padLeft(4, '0')}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
  }

  static Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingCompletedKey) ?? false;
  }

  static Future<void> saveOnboarding(OnboardingData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_onboardingDataKey, jsonEncode(data.toJson()));
    await prefs.setBool(_onboardingCompletedKey, true);
  }

  static Future<OnboardingData?> getOnboardingData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_onboardingDataKey);
    if (raw != null) {
      try {
        return OnboardingData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    return null;
  }

  static Future<UserStreak> getUserStreak() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_streakKey);
    if (raw != null) {
      try {
        final streak = UserStreak.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        final today = _getTodayString();
        final yesterday = _getYesterdayString();

        if (streak.lastCompletedDate != null &&
            streak.lastCompletedDate != today &&
            streak.lastCompletedDate != yesterday) {
          streak.currentStreak = 0;
          await prefs.setString(_streakKey, jsonEncode(streak.toJson()));
        }
        return streak;
      } catch (_) {}
    }
    return UserStreak(userId: 'local', currentStreak: 0, longestStreak: 0);
  }

  static Future<List<String>> getCompletedLessonIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_completedLessonsKey);
    return list ?? [];
  }

  static Future<bool> isLessonCompleted(String lessonId) async {
    final list = await getCompletedLessonIds();
    return list.contains(lessonId);
  }

  static Future<UserStreak> markLessonCompleted(String lessonId) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _getTodayString();
    final yesterday = _getYesterdayString();

    // 1. Save completed lesson
    final list = await getCompletedLessonIds();
    if (!list.contains(lessonId)) {
      list.insert(0, lessonId);
      await prefs.setStringList(_completedLessonsKey, list);
    }

    // 2. Update streak
    final streak = await getUserStreak();
    if (streak.lastCompletedDate != today) {
      if (streak.lastCompletedDate == yesterday) {
        streak.currentStreak += 1;
      } else {
        streak.currentStreak = 1;
      }
      if (streak.currentStreak > streak.longestStreak) {
        streak.longestStreak = streak.currentStreak;
      }
      streak.lastCompletedDate = today;
      await prefs.setString(_streakKey, jsonEncode(streak.toJson()));
    }

    return streak;
  }
}
