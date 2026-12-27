import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lesson.dart';

/// Lightweight local reminder pinned from a lesson or feed card.
class ActionPin {
  final String id;
  final String text;
  final bool done;
  final String? lessonId;

  const ActionPin({
    required this.id,
    required this.text,
    this.done = false,
    this.lessonId,
  });

  ActionPin copyWith({
    String? id,
    String? text,
    bool? done,
    String? lessonId,
  }) {
    return ActionPin(
      id: id ?? this.id,
      text: text ?? this.text,
      done: done ?? this.done,
      lessonId: lessonId ?? this.lessonId,
    );
  }

  factory ActionPin.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawText = json['text'];
    if (rawId is! String || rawId.isEmpty || rawText is! String || rawText.trim().isEmpty) {
      throw const FormatException('Invalid ActionPin entry');
    }
    return ActionPin(
      id: rawId,
      text: rawText.trim(),
      done: json['done'] == true,
      lessonId: json['lessonId'] is String ? json['lessonId'] as String : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'done': done,
    if (lessonId != null) 'lessonId': lessonId,
  };
}

class StorageService {
  static const String _onboardingCompletedKey = '@ahaday_onboarding_completed';
  static const String _onboardingDataKey = '@ahaday_onboarding_data';
  static const String _streakKey = '@ahaday_user_streak';
  static const String _completedLessonsKey = '@ahaday_completed_lessons';
  static const String _lastTodayLessonIdKey = '@ahaday_last_today_lesson_id';
  static const String _lastTodayDateKey = '@ahaday_last_today_date';
  static const String _savedLessonsKey = '@ahaday_saved_lessons';
  static const String _themeModeKey = '@ahaday_theme_mode';
  static const String _dailyGoalKey = '@ahaday_daily_goal';
  static const String _feedCountDateKey = '@ahaday_feed_count_date';
  static const String _feedCountTodayKey = '@ahaday_feed_count_today';
  static const String _completedDatesKey = '@ahaday_completed_dates';
  static const String _actionPinsKey = '@ahaday_action_pins';

  static const Set<String> validThemeModes = {'system', 'light', 'warm', 'dark'};
  static const Set<int> validDailyGoals = {3, 5, 10, 0};
  static const int defaultDailyGoal = 5;

  /// Bumped after each user-visible write so open tabs refresh in place.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static bool _saving = false;
  static int _pinSeq = 0;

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

  static Future<List<String>> getSavedLessonIds() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return List<String>.from(prefs.getStringList(_savedLessonsKey) ?? const []);
    } catch (_) {
      return [];
    }
  }

  static Future<bool> isLessonSaved(String lessonId) async {
    final saved = await getSavedLessonIds();
    return saved.contains(lessonId);
  }

  /// Toggles bookmark state for [lessonId] and returns whether it is now saved.
  static Future<bool> toggleSavedLesson(String lessonId) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await getSavedLessonIds();
    final bool nowSaved;
    if (saved.contains(lessonId)) {
      saved.remove(lessonId);
      nowSaved = false;
    } else {
      saved.insert(0, lessonId);
      nowSaved = true;
    }
    await prefs.setStringList(_savedLessonsKey, saved);
    revision.value++;
    return nowSaved;
  }

  static Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final mode = prefs.getString(_themeModeKey);
      if (mode != null && validThemeModes.contains(mode)) {
        return mode;
      }
    } catch (_) {}
    return 'system';
  }

  static Future<void> setThemeMode(String mode) async {
    final normalized = validThemeModes.contains(mode) ? mode : 'system';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, normalized);
    revision.value++;
  }

  static Future<int> getDailyGoal() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final goal = prefs.getInt(_dailyGoalKey);
      if (goal != null && validDailyGoals.contains(goal)) {
        return goal;
      }
    } catch (_) {}
    return defaultDailyGoal;
  }

  static Future<void> setDailyGoal(int goal) async {
    final normalized = validDailyGoals.contains(goal) ? goal : defaultDailyGoal;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_dailyGoalKey, normalized);
    revision.value++;
  }

  static Future<int> getFeedCountToday() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final storedDate = prefs.getString(_feedCountDateKey);
      if (storedDate != todayKey()) return 0;
      final count = prefs.getInt(_feedCountTodayKey) ?? 0;
      return count < 0 ? 0 : count;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> incrementFeedCountToday() async {
    final prefs = await SharedPreferences.getInstance();
    final today = todayKey();
    final current = await getFeedCountToday();
    final next = current + 1;
    await prefs.setString(_feedCountDateKey, today);
    await prefs.setInt(_feedCountTodayKey, next);
    revision.value++;
    return next;
  }

  static Future<List<String>> getCompletedDates() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return List<String>.from(
        prefs.getStringList(_completedDatesKey) ?? const [],
      );
    } catch (_) {
      return [];
    }
  }

  static Future<List<ActionPin>> getActionPins() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_actionPinsKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final pins = <ActionPin>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          try {
            pins.add(ActionPin.fromJson(entry));
          } catch (_) {
            // Skip malformed entries rather than dropping valid pins.
          }
        }
      }
      return pins;
    } catch (_) {
      return [];
    }
  }

  static Future<ActionPin> addActionPin(
    String text, {
    String? lessonId,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Action pin text cannot be empty');
    }
    final prefs = await SharedPreferences.getInstance();
    final pins = await getActionPins();
    final pin = ActionPin(
      id: '${DateTime.now().microsecondsSinceEpoch}_${_pinSeq++}',
      text: trimmed,
      done: false,
      lessonId: lessonId,
    );
    pins.insert(0, pin);
    await prefs.setString(
      _actionPinsKey,
      jsonEncode(pins.map((p) => p.toJson()).toList()),
    );
    revision.value++;
    return pin;
  }

  static Future<bool> toggleActionPin(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final pins = await getActionPins();
    final index = pins.indexWhere((p) => p.id == id);
    if (index == -1) return false;
    final updated = pins[index].copyWith(done: !pins[index].done);
    pins[index] = updated;
    await prefs.setString(
      _actionPinsKey,
      jsonEncode(pins.map((p) => p.toJson()).toList()),
    );
    revision.value++;
    return updated.done;
  }

  static Future<void> deleteActionPin(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final pins = await getActionPins();
    final before = pins.length;
    pins.removeWhere((p) => p.id == id);
    if (pins.length == before) return;
    await prefs.setString(
      _actionPinsKey,
      jsonEncode(pins.map((p) => p.toJson()).toList()),
    );
    revision.value++;
  }

  /// Clears local learning progress while keeping theme and profile preferences.
  static Future<void> resetProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_streakKey),
      prefs.remove(_completedLessonsKey),
      prefs.remove(_lastTodayLessonIdKey),
      prefs.remove(_lastTodayDateKey),
      prefs.remove(_savedLessonsKey),
      prefs.remove(_feedCountDateKey),
      prefs.remove(_feedCountTodayKey),
      prefs.remove(_completedDatesKey),
      prefs.remove(_actionPinsKey),
    ]);
    revision.value++;
  }

  // ponytail: per-lesson completion dates are not stored individually yet;
  // _completedDatesKey tracks calendar days with at least one new completion
  // for the 7-day dots. Upgrade path: store Map<String, String> of
  // lessonId -> YYYY-MM-DD when per-lesson timestamps are needed.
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

        final dates = await getCompletedDates();
        if (!dates.contains(today)) {
          dates.insert(0, today);
          await prefs.setStringList(_completedDatesKey, dates);
        }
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
