import 'dart:math';
import '../models/lesson.dart';
import 'health_lessons.dart';
import 'communication_lessons.dart';

List<Lesson> _interleave(List<Lesson> a, List<Lesson> b) {
  final List<Lesson> result = [];
  final int maxLen = max(a.length, b.length);
  for (int i = 0; i < maxLen; i++) {
    if (i < a.length) result.add(a[i]);
    if (i < b.length) result.add(b[i]);
  }
  return result;
}

final List<Lesson> allLessons = _interleave(healthLessons, communicationLessons);

Lesson? getLessonById(String id) {
  try {
    return allLessons.firstWhere((l) => l.id == id);
  } catch (_) {
    return null;
  }
}
