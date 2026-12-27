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
}
