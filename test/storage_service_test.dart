import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ahaday/data/lessons.dart';
import 'package:ahaday/data/money_lessons.dart';
import 'package:ahaday/models/lesson.dart';
import 'package:ahaday/services/storage_service.dart';
import 'package:ahaday/widgets/plant_visual.dart';

// Mirrors StorageService's private key so a test can seed or inspect the raw
// stored streak without adding a public test-only API to production code.
const String _streakKey = '@ahaday_user_streak';

String _streakJson({
  required int currentStreak,
  required int longestStreak,
  required String? lastCompletedDate,
}) {
  return jsonEncode({
    'userId': 'local',
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'lastCompletedDate': lastCompletedDate,
  });
}

String _yesterdayKey() {
  final now = DateTime.now();
  return StorageService.dateKey(DateTime(now.year, now.month, now.day - 1));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('dateKey', () {
    test('pads month and day to two digits', () {
      expect(StorageService.dateKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(StorageService.dateKey(DateTime(2026, 12, 27)), '2026-12-27');
    });

    test('todayKey matches dateKey for the current date', () {
      expect(StorageService.todayKey(), StorageService.dateKey(DateTime.now()));
    });
  });

  group('markLessonCompleted', () {
    test('first completion starts a 1-day streak and records the lesson',
        () async {
      final streak = await StorageService.markLessonCompleted('lesson-h01');
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
      expect(await StorageService.isLessonCompleted('lesson-h01'), isTrue);
    });

    test('a second new lesson the same day keeps the streak at 1', () async {
      await StorageService.markLessonCompleted('lesson-h01');
      final streak = await StorageService.markLessonCompleted('lesson-c01');
      expect(streak.currentStreak, 1);
      final completed = await StorageService.getCompletedLessonIds();
      expect(completed, containsAll(<String>['lesson-h01', 'lesson-c01']));
      expect(completed.length, 2);
    });

    test('re-marking an already completed lesson does not advance the streak',
        () async {
      await StorageService.markLessonCompleted('lesson-h01');
      final streak = await StorageService.markLessonCompleted('lesson-h01');
      expect(streak.currentStreak, 1);
      final completed = await StorageService.getCompletedLessonIds();
      expect(completed.where((id) => id == 'lesson-h01').length, 1);
    });

    test('a genuine completion yesterday continues the streak', () async {
      SharedPreferences.setMockInitialValues({
        _streakKey: _streakJson(
          currentStreak: 3,
          longestStreak: 3,
          lastCompletedDate: _yesterdayKey(),
        ),
      });

      final streak = await StorageService.markLessonCompleted('lesson-h01');
      expect(streak.currentStreak, 4);
      expect(streak.longestStreak, 4);
    });

    test('a new completion after a stale gap restarts at 1 without reviving old streaks',
        () async {
      SharedPreferences.setMockInitialValues({
        _streakKey: _streakJson(
          currentStreak: 5,
          longestStreak: 7,
          lastCompletedDate: '2020-01-01',
        ),
      });

      final streak = await StorageService.markLessonCompleted('lesson-h01');
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 7);
    });

    test('bumps the revision notifier only for new completions', () async {
      final before = StorageService.revision.value;
      await StorageService.markLessonCompleted('lesson-h01');
      final afterNew = StorageService.revision.value;
      expect(afterNew, greaterThan(before));

      await StorageService.markLessonCompleted('lesson-h01');
      expect(StorageService.revision.value, afterNew);
    });
  });

  group('getUserStreak', () {
    test('reset read is read-only and leaves stored JSON untouched', () async {
      SharedPreferences.setMockInitialValues({
        _streakKey: _streakJson(
          currentStreak: 5,
          longestStreak: 5,
          lastCompletedDate: '2020-01-01',
        ),
      });

      final streak = await StorageService.getUserStreak();
      expect(streak.currentStreak, 0);

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_streakKey);
      expect(raw, isNotNull);
      expect(raw, contains('"currentStreak":5'));
    });

    test('keeps a streak whose last completion was today', () async {
      SharedPreferences.setMockInitialValues({
        _streakKey: _streakJson(
          currentStreak: 5,
          longestStreak: 5,
          lastCompletedDate: StorageService.todayKey(),
        ),
      });

      final streak = await StorageService.getUserStreak();
      expect(streak.currentStreak, 5);
    });

    test('keeps a streak whose last completion was yesterday', () async {
      SharedPreferences.setMockInitialValues({
        _streakKey: _streakJson(
          currentStreak: 5,
          longestStreak: 5,
          lastCompletedDate: _yesterdayKey(),
        ),
      });

      final streak = await StorageService.getUserStreak();
      expect(streak.currentStreak, 5);
    });
  });

  group('last today lesson', () {
    test('stores and returns the lesson id and date', () async {
      await StorageService.setLastTodayLesson('lesson-h01', '2026-12-27');
      expect(await StorageService.getLastTodayLessonId(), 'lesson-h01');
      expect(await StorageService.getLastTodayDate(), '2026-12-27');
    });
  });

  group('pickNextLesson', () {
    test('returns the first unread lesson, skipping completed ids', () {
      final first = allLessons.first;
      final next = pickNextLesson(allLessons, <String>{first.id});
      expect(next, isNotNull);
      expect(next!.id, allLessons[1].id);
    });

    test('filters the pool by focusArea', () {
      final next = pickNextLesson(allLessons, <String>{}, 'money');
      expect(next, isNotNull);
      expect(next!.category, 'money');
      expect(next.id, moneyLessons.first.id);
    });

    test('treats legacy both and empty focus areas as all topics', () {
      expect(pickNextLesson(allLessons, <String>{}, 'both')!.category,
          isNot(isEmpty));
      expect(pickNextLesson(allLessons, <String>{}, '')!.id, allLessons.first.id);
    });

    test('falls back to the full catalog for an unknown focus area', () {
      final next = pickNextLesson(allLessons, <String>{}, 'not-a-pillar');
      expect(next, isNotNull);
      expect(next!.id, allLessons.first.id);
    });

    test('returns null for an empty lesson pool', () {
      expect(pickNextLesson(const <Lesson>[], <String>{}), isNull);
    });

    test('cycles by dateKey once every lesson is completed', () {
      final allIds = allLessons.map((lesson) => lesson.id).toSet();
      final dayZero = pickNextLesson(allLessons, allIds, 'all', '2000-01-01');
      final dayOne = pickNextLesson(allLessons, allIds, 'all', '2000-01-02');

      expect(dayZero, isNotNull);
      expect(dayOne, isNotNull);
      expect(dayZero!.id, allLessons.first.id);
      expect(dayOne!.id, allLessons[1].id);
      expect(dayOne.id, isNot(dayZero.id));
    });
  });

  group('plant progress', () {
    test('is 0.0 at streak 0 and strictly positive after it', () {
      expect(plantProgress(0), 0.0);
      expect(plantProgress(1), greaterThan(0.0));
    });

    test('never decreases as the streak grows', () {
      const streaks = <int>[0, 1, 2, 3, 4, 5, 7, 8, 14, 15, 29, 30, 60];
      var previous = 0.0;
      for (final streak in streaks) {
        final progress = plantProgress(streak);
        expect(progress, greaterThanOrEqualTo(previous),
            reason: 'progress dropped at streak $streak');
        expect(progress, inInclusiveRange(0.0, 1.0));
        previous = progress;
      }
    });

    test('getPlantStage maps streak bands correctly', () {
      expect(getPlantStage(0).name, 'Seed in Soil');
      expect(getPlantStage(1).name, 'First Sprout');
      expect(getPlantStage(3).name, 'First Sprout');
      expect(getPlantStage(4).name, 'Young Seedling');
      expect(getPlantStage(30).name, 'Blossoming Garden');
      expect(plantProgress(30), 1.0);
    });
  });

  group('saved lessons (bookmarks)', () {
    test('defaults to empty list when missing or corrupt', () async {
      expect(await StorageService.getSavedLessonIds(), isEmpty);
      expect(await StorageService.isLessonSaved('lesson-h01'), isFalse);

      SharedPreferences.setMockInitialValues({
        '@ahaday_saved_lessons': 'not-a-list',
      });
      expect(await StorageService.getSavedLessonIds(), isEmpty);
    });

    test('toggles saved state, keeps newest first, and bumps revision', () async {
      final start = StorageService.revision.value;

      expect(await StorageService.toggleSavedLesson('lesson-h01'), isTrue);
      expect(await StorageService.toggleSavedLesson('lesson-m01'), isTrue);
      expect(await StorageService.isLessonSaved('lesson-h01'), isTrue);
      expect(
        await StorageService.getSavedLessonIds(),
        <String>['lesson-m01', 'lesson-h01'],
      );
      expect(StorageService.revision.value, start + 2);

      expect(await StorageService.toggleSavedLesson('lesson-h01'), isFalse);
      expect(await StorageService.isLessonSaved('lesson-h01'), isFalse);
      expect(await StorageService.getSavedLessonIds(), <String>['lesson-m01']);
      expect(StorageService.revision.value, start + 3);
    });
  });

  group('theme mode', () {
    test('defaults to system when missing, unknown, or corrupt', () async {
      expect(await StorageService.getThemeMode(), 'system');

      SharedPreferences.setMockInitialValues({
        '@ahaday_theme_mode': 'neon-purple',
      });
      expect(await StorageService.getThemeMode(), 'system');

      SharedPreferences.setMockInitialValues({
        '@ahaday_theme_mode': 42,
      });
      expect(await StorageService.getThemeMode(), 'system');
    });

    test('persists valid theme modes and normalizes invalid input', () async {
      final start = StorageService.revision.value;
      for (final mode in <String>['light', 'warm', 'dark', 'system']) {
        await StorageService.setThemeMode(mode);
        expect(await StorageService.getThemeMode(), mode);
      }
      await StorageService.setThemeMode('invalid');
      expect(await StorageService.getThemeMode(), 'system');
      expect(StorageService.revision.value, start + 5);
    });
  });

  group('daily goal', () {
    test('defaults to 5 when missing, invalid, or corrupt', () async {
      expect(await StorageService.getDailyGoal(), 5);

      SharedPreferences.setMockInitialValues({
        '@ahaday_daily_goal': 99,
      });
      expect(await StorageService.getDailyGoal(), 5);

      SharedPreferences.setMockInitialValues({
        '@ahaday_daily_goal': 'five',
      });
      expect(await StorageService.getDailyGoal(), 5);
    });

    test('persists valid options 3, 5, 10, 0 and normalizes invalid ones',
        () async {
      final start = StorageService.revision.value;
      for (final goal in <int>[3, 5, 10, 0]) {
        await StorageService.setDailyGoal(goal);
        expect(await StorageService.getDailyGoal(), goal);
      }
      await StorageService.setDailyGoal(7);
      expect(await StorageService.getDailyGoal(), 5);
      expect(StorageService.revision.value, start + 5);
    });
  });

  group('feed count today', () {
    test('defaults to 0 when missing, negative, or corrupt', () async {
      expect(await StorageService.getFeedCountToday(), 0);

      SharedPreferences.setMockInitialValues({
        '@ahaday_feed_count_date': StorageService.todayKey(),
        '@ahaday_feed_count_today': -3,
      });
      expect(await StorageService.getFeedCountToday(), 0);

      SharedPreferences.setMockInitialValues({
        '@ahaday_feed_count_date': StorageService.todayKey(),
        '@ahaday_feed_count_today': 'bad',
      });
      expect(await StorageService.getFeedCountToday(), 0);
    });

    test('increments within today and resets on a new calendar date', () async {
      final start = StorageService.revision.value;
      expect(await StorageService.incrementFeedCountToday(), 1);
      expect(await StorageService.incrementFeedCountToday(), 2);
      expect(await StorageService.getFeedCountToday(), 2);
      expect(StorageService.revision.value, start + 2);

      SharedPreferences.setMockInitialValues({
        '@ahaday_feed_count_date': '2020-01-01',
        '@ahaday_feed_count_today': 9,
      });
      expect(await StorageService.getFeedCountToday(), 0);
      expect(await StorageService.incrementFeedCountToday(), 1);
    });
  });

  group('completed dates', () {
    test('defaults to empty list when missing or corrupt', () async {
      expect(await StorageService.getCompletedDates(), isEmpty);

      SharedPreferences.setMockInitialValues({
        '@ahaday_completed_dates': 'not-a-list',
      });
      expect(await StorageService.getCompletedDates(), isEmpty);
    });

    test('records today once when new lessons are completed', () async {
      final today = StorageService.todayKey();
      await StorageService.markLessonCompleted('lesson-h01');
      await StorageService.markLessonCompleted('lesson-c01');
      await StorageService.markLessonCompleted('lesson-h01');

      final dates = await StorageService.getCompletedDates();
      expect(dates, <String>[today]);
    });
  });

  group('action pins', () {
    test('defaults to empty and skips corrupt JSON or malformed entries',
        () async {
      expect(await StorageService.getActionPins(), isEmpty);

      SharedPreferences.setMockInitialValues({
        '@ahaday_action_pins': '{broken json',
      });
      expect(await StorageService.getActionPins(), isEmpty);

      SharedPreferences.setMockInitialValues({
        '@ahaday_action_pins': jsonEncode([
          {'id': 'bad'},
          'not-a-map',
          {
            'id': 'ok-1',
            'text': 'Check AutoPay',
            'done': true,
            'lessonId': 'lesson-m01',
          },
        ]),
      });
      final pins = await StorageService.getActionPins();
      expect(pins.length, 1);
      expect(pins.first.id, 'ok-1');
      expect(pins.first.text, 'Check AutoPay');
      expect(pins.first.done, isTrue);
      expect(pins.first.lessonId, 'lesson-m01');
    });

    test('adds, toggles, deletes pins, rejects blank text, and bumps revision',
        () async {
      await expectLater(
        StorageService.addActionPin('   '),
        throwsArgumentError,
      );

      final start = StorageService.revision.value;
      final first = await StorageService.addActionPin(
        '  Audit UPI mandates  ',
        lessonId: 'lesson-m01',
      );
      final second = await StorageService.addActionPin('Ask for fee waiver');

      expect(first.text, 'Audit UPI mandates');
      expect(first.done, isFalse);
      expect(first.lessonId, 'lesson-m01');
      expect(second.id, isNot(first.id));
      expect(
        (await StorageService.getActionPins()).map((p) => p.id).toList(),
        <String>[second.id, first.id],
      );
      expect(StorageService.revision.value, start + 2);

      expect(await StorageService.toggleActionPin(first.id), isTrue);
      expect(
        (await StorageService.getActionPins())
            .firstWhere((p) => p.id == first.id)
            .done,
        isTrue,
      );
      expect(StorageService.revision.value, start + 3);

      // Missing id is a safe no-op without bumping revision.
      expect(await StorageService.toggleActionPin('missing-id'), isFalse);
      await StorageService.deleteActionPin('missing-id');
      expect(StorageService.revision.value, start + 3);

      await StorageService.deleteActionPin(second.id);
      expect(
        (await StorageService.getActionPins()).map((p) => p.id).toList(),
        <String>[first.id],
      );
      expect(StorageService.revision.value, start + 4);
    });
  });

  group('resetProgress', () {
    test('clears progress while keeping theme, daily goal, and onboarding',
        () async {
      await StorageService.saveOnboarding(
        const OnboardingData(focusArea: 'money', name: 'Asha'),
      );
      await StorageService.setThemeMode('warm');
      await StorageService.setDailyGoal(10);
      await StorageService.markLessonCompleted('lesson-m01');
      await StorageService.toggleSavedLesson('lesson-h01');
      await StorageService.incrementFeedCountToday();
      await StorageService.addActionPin('Check UPI AutoPay');
      await StorageService.setLastTodayLesson('lesson-m01', '2026-12-27');

      final before = StorageService.revision.value;
      await StorageService.resetProgress();

      expect(StorageService.revision.value, before + 1);
      expect(await StorageService.getCompletedLessonIds(), isEmpty);
      expect(await StorageService.getCompletedDates(), isEmpty);
      expect(await StorageService.getSavedLessonIds(), isEmpty);
      expect(await StorageService.getFeedCountToday(), 0);
      expect(await StorageService.getActionPins(), isEmpty);
      expect(await StorageService.getLastTodayLessonId(), isNull);
      expect((await StorageService.getUserStreak()).currentStreak, 0);

      // Profile & reading settings preserved.
      expect(await StorageService.getThemeMode(), 'warm');
      expect(await StorageService.getDailyGoal(), 10);
      final profile = await StorageService.getOnboardingData();
      expect(profile?.name, 'Asha');
      expect(profile?.focusArea, 'money');
    });
  });
}
