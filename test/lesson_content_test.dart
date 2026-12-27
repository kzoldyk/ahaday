import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ahaday/data/lessons.dart';
import 'package:ahaday/data/health_lessons.dart';
import 'package:ahaday/data/communication_lessons.dart';
import 'package:ahaday/data/money_lessons.dart';
import 'package:ahaday/data/life_lessons.dart';
import 'package:ahaday/models/lesson.dart';

const Map<String, List<Lesson>> _pillars = {
  'health': healthLessons,
  'communication': communicationLessons,
  'money': moneyLessons,
  'life': lifeLessons,
};

Iterable<String> _allText(Lesson lesson) sync* {
  yield lesson.title;
  yield lesson.hook;
  for (final section in lesson.sections) {
    yield section.heading;
    yield section.body;
  }
  final example = lesson.example;
  if (example != null) yield example;
  final mistake = lesson.commonMistake;
  if (mistake != null) yield mistake;
  yield lesson.reflection;
  yield lesson.takeaway;
  yield lesson.source;
}

int _wordCount(Lesson lesson) {
  final parts = <String>[
    lesson.title,
    lesson.hook,
    for (final section in lesson.sections) ...[
      section.heading,
      section.body,
    ],
    if (lesson.example != null) lesson.example!,
    if (lesson.commonMistake != null) lesson.commonMistake!,
    lesson.reflection,
    lesson.takeaway,
  ];
  return parts
      .join(' ')
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .length;
}

void main() {
  test('catalog has exactly 48 lessons with 12 in each pillar', () {
    expect(allLessons.length, 48);
    for (final entry in _pillars.entries) {
      expect(
        entry.value.length,
        12,
        reason: '${entry.key} should have exactly 12 lessons',
      );
    }
  });

  test('every lesson id is unique', () {
    final ids = allLessons.map((lesson) => lesson.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('allLessons contains every pillar lesson exactly once', () {
    final pillarIds = [
      for (final lessons in _pillars.values) ...lessons.map((l) => l.id),
    ];
    expect(pillarIds.length, 48);
    expect(allLessons.map((l) => l.id).toSet(), pillarIds.toSet());
    expect(allLessons.length, pillarIds.length);
  });

  test('every lesson carries valid, non-empty required fields', () {
    for (final lesson in allLessons) {
      expect(lesson.id.trim().isNotEmpty, isTrue, reason: '${lesson.id} id');
      expect(lesson.title.trim().isNotEmpty, isTrue, reason: '${lesson.id} title');
      expect(lesson.hook.trim().isNotEmpty, isTrue, reason: '${lesson.id} hook');
      expect(lesson.takeaway.trim().isNotEmpty, isTrue, reason: '${lesson.id} takeaway');
      expect(lesson.reflection.trim().isNotEmpty, isTrue, reason: '${lesson.id} reflection');
      expect(lesson.source.trim().isNotEmpty, isTrue, reason: '${lesson.id} source');
      expect(lesson.reviewDate.trim().isNotEmpty, isTrue, reason: '${lesson.id} reviewDate');
      expect(lesson.publishedAt.trim().isNotEmpty, isTrue, reason: '${lesson.id} publishedAt');
      expect(lesson.tags, isNotEmpty, reason: '${lesson.id} tags');
      expect(lesson.sections, isNotEmpty, reason: '${lesson.id} sections');
      expect(lesson.estimatedMinutes, greaterThanOrEqualTo(1), reason: '${lesson.id} minutes');
      expect(
        categoryMeta.containsKey(lesson.category),
        isTrue,
        reason: '${lesson.id} has unknown category ${lesson.category}',
      );
      for (final section in lesson.sections) {
        expect(section.heading.trim().isNotEmpty, isTrue, reason: '${lesson.id} heading');
        expect(section.body.trim().isNotEmpty, isTrue, reason: '${lesson.id} body');
      }
    }
  });

  test('no em dash, HTML em dash, or double hyphen in any lesson copy', () {
    for (final lesson in allLessons) {
      for (final text in _allText(lesson)) {
        expect(text.contains('\u2014'), isFalse, reason: '${lesson.id}: em dash');
        expect(text.contains('&mdash;'), isFalse, reason: '${lesson.id}: &mdash;');
        expect(text.contains('--'), isFalse, reason: '${lesson.id}: double hyphen');
      }
    }
  });

  test('no raw markdown in any lesson copy', () {
    for (final lesson in allLessons) {
      for (final text in _allText(lesson)) {
        expect(text.contains('**'), isFalse, reason: '${lesson.id}: bold markers');
        expect(text.contains('`'), isFalse, reason: '${lesson.id}: backticks');
        for (final line in text.split('\n')) {
          expect(
            line.startsWith('# '),
            isFalse,
            reason: '${lesson.id}: markdown heading',
          );
        }
      }
    }
  });

  test('word counts stay in 200-320 and estimatedMinutes is honest', () {
    for (final lesson in allLessons) {
      final words = _wordCount(lesson);
      expect(
        words,
        inInclusiveRange(200, 320),
        reason: '${lesson.id} has $words words',
      );
      final minMinutes = max(1, words ~/ 200);
      final maxMinutes = max(1, (words + 199) ~/ 200);
      expect(
        lesson.estimatedMinutes,
        inInclusiveRange(minMinutes, maxMinutes),
        reason: '${lesson.id}: words=$words est=${lesson.estimatedMinutes}',
      );
    }
  });
}
