import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lesson.dart';

class StorageService {
  static const String _onboardingCompletedKey = '@ahaday_onboarding_completed';
  static const String _onboardingDataKey = '@ahaday_onboarding_data';
  static const String _streakKey = '@ahaday_user_streak';
  static const String _completedLessonsKey = '@ahaday_completed_lessons';
  static const String _lastTodayLessonIdKey = '@ahaday_last_today_lesson_id';
  static const String _lastTodayDateKey = '@ahaday_last_today_date';

  /// Bumped after each user-visible write so open tabs refresh in place.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static bool _saving = false;

  /// Formats a local date as `YYYY-MM-DD`.
  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String todayKey() => dateKey(DateTime.now());

  /// Yesterday as a calendar date, so DST changes cannot shift it.
  static String _yesterdayKey() {
    final now = DateTime.now();
    return dateKey(DateTime(now.year, now.month, now.day - 1));
  }

  static Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingCompletedKey) ?? false;
  }

  static Future<void> saveOnboarding(OnboardingData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_onboardingDataKey, jsonEncode(data.toJson()));
    await prefs.setBool(_onboardingCompletedKey, true);
    revision.value++;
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

  /// Read-only: a stale streak reports 0 in memory without rewriting storage.
  static Future<UserStreak> getUserStreak() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_streakKey);
    if (raw != null) {
      try {
        final streak =
            UserStreak.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        final today = todayKey();
        final yesterday = _yesterdayKey();
        if (streak.currentStreak > 0 &&
            streak.lastCompletedDate != null &&
            streak.lastCompletedDate != today &&
            streak.lastCompletedDate != yesterday) {
          streak.currentStreak = 0;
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

  static Future<String?> getLastTodayLessonId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastTodayLessonIdKey);
  }

  static Future<String?> getLastTodayDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastTodayDateKey);
  }

  static Future<void> setLastTodayLesson(String lessonId, String date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastTodayLessonIdKey, lessonId);
    await prefs.setString(_lastTodayDateKey, date);
  }

  // ponytail: history is stored as an ID list only, so Growth cannot show a
  // completion date per lesson. Upgrade path: store Map<String, String> of
  // lessonId -> ISO date when historical dates are actually needed.
  static Future<UserStreak> markLessonCompleted(String lessonId) async {
    if (_saving) {
      return getUserStreak();
    }
    _saving = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = todayKey();
      final yesterday = _yesterdayKey();

      final list = await getCompletedLessonIds();
      final isNewCompletion = !list.contains(lessonId);
      if (isNewCompletion) {
        final updated = List<String>.from(list)..insert(0, lessonId);
        await prefs.setStringList(_completedLessonsKey, updated);
      }

      // Re-tapping an already completed lesson must not advance or revive a
      // streak; only a genuinely new completion today can move it.
      final streak = await getUserStreak();
      if (isNewCompletion && streak.lastCompletedDate != today) {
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

      if (isNewCompletion) {
        revision.value++;
      }
      return streak;
    } finally {
      _saving = false;
    }
  }
}
