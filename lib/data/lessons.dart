import 'dart:math';
import '../models/lesson.dart';
import 'health_lessons.dart';
import 'communication_lessons.dart';
import 'money_lessons.dart';
import 'life_lessons.dart';

List<Lesson> _interleaveAll(List<List<Lesson>> pillars) {
  final int maxLen =
      pillars.isEmpty ? 0 : pillars.map((p) => p.length).reduce(max);
  final List<Lesson> result = [];
  for (int i = 0; i < maxLen; i++) {
    for (final pillar in pillars) {
      if (i < pillar.length) result.add(pillar[i]);
    }
  }
  return result;
}

final List<Lesson> allLessons = _interleaveAll([
  healthLessons,
  communicationLessons,
  moneyLessons,
  lifeLessons,
]);

Lesson? getLessonById(String id) {
  try {
    return allLessons.firstWhere((l) => l.id == id);
  } catch (_) {
    return null;
  }
}

/// Picks the next lesson the user should see.
///
/// [focusArea] matches a key in [categoryMeta]; `all` and the legacy `both`
/// value fall back to the full catalog. Returns the first unread lesson in
/// [lessons]. Once everything in the pool has been read, it cycles by
/// [dateKey] so the feed never gets stuck on the same lesson or dead-ends.
Lesson? pickNextLesson(
  List<Lesson> lessons,
  Set<String> completedIds, [
  String focusArea = 'all',
  String dateKey = '',
]) {
  if (lessons.isEmpty) return null;

  final wildcard =
      focusArea.isEmpty || focusArea == 'all' || focusArea == 'both';
  final scoped = wildcard
      ? lessons
      : lessons.where((lesson) => lesson.category == focusArea).toList();
  final pool = scoped.isEmpty ? lessons : scoped;

  for (final lesson in pool) {
    if (!completedIds.contains(lesson.id)) return lesson;
  }

  final offset = _dayNumber(dateKey);
  final index = ((offset % pool.length) + pool.length) % pool.length;
  return pool[index];
}

int _dayNumber(String dateKey) {
  final parts = dateKey.split('-');
  if (parts.length == 3) {
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year != null && month != null && day != null) {
      return DateTime.utc(year, month, day)
          .difference(DateTime.utc(2000, 1, 1))
          .inDays;
    }
  }
  return 0;
}
