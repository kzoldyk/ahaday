import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ahaday/data/lessons.dart';
import 'package:ahaday/data/health_lessons.dart';
import 'package:ahaday/data/communication_lessons.dart';
import 'package:ahaday/data/money_lessons.dart';
import 'package:ahaday/data/life_lessons.dart';
import 'package:ahaday/data/quick_bites.dart';
import 'package:ahaday/models/feed_item.dart';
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

Iterable<String> _feedItemText(FeedItem item) sync* {
  yield item.title;
  yield item.hook;
  for (final bullet in item.bullets) {
    yield bullet;
  }
  yield item.takeaway;
  yield item.source;
  final scriptText = item.scriptText;
  if (scriptText != null) yield scriptText;
  final verdict = item.verdict;
  if (verdict != null) yield verdict;
}

Lesson _lessonById(String id) =>
    allLessons.firstWhere((lesson) => lesson.id == id);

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

  test('emergency lessons name 112, 108, and 104 and drop the broken 1860 line', () {
    for (final id in ['lesson-h21', 'lesson-h22', 'lesson-h25']) {
      final text = _allText(_lessonById(id)).join(' ');
      expect(text, contains('112'), reason: '$id 112');
      expect(text, contains('108'), reason: '$id 108');
      expect(text, contains('104'), reason: '$id 104');
      expect(text.contains('1860'), isFalse, reason: '$id must not cite 1860');
    }
  });

  test('rupee amounts use the INR symbol and never bare Rs', () {
    final moneyText = moneyLessons.map((l) => _allText(l).join(' ')).join('\n');
    final bitesText =
        quickBites.map((q) => _feedItemText(q).join(' ')).join('\n');
    expect(RegExp(r'\bRs\b').hasMatch(moneyText), isFalse);
    expect(RegExp(r'\bRs\b').hasMatch(bitesText), isFalse);
    expect(moneyText, contains('₹40,000'));
    expect(moneyText, contains('₹30,590'));
    expect(moneyText, contains('₹1,490'));
    expect(bitesText, contains('₹1,800'));
    expect(bitesText, contains('₹2.5 lakh'));
  });

  test('IRDAI 2024 waiting periods and credit card grace rules are current', () {
    final m08 = _allText(_lessonById('lesson-m08')).join(' ');
    expect(m08, contains('max 3 years'));
    expect(m08, contains('max 1 year'));
    expect(m08, contains('60 months'));
    expect(m08, contains('Super top-ups'));
    expect(m08, contains('consumables'));

    final m01 = _allText(_lessonById('lesson-m01')).join(' ');
    expect(m01, contains('each transaction date'));
    expect(m01, contains('up to 49 percent'));

    final m11 = _allText(_lessonById('lesson-m11')).join(' ');
    expect(m11, contains('18% GST (₹90)'));
  });

  test('EPF/EPS facts are accurate and not copy-pasted across lessons', () {
    final m06 = _allText(_lessonById('lesson-m06')).join(' ');
    expect(m06, contains('₹1,800'));
    expect(m06, contains('₹15,000 basic'));
    expect(m06, contains('₹2.5 lakh'));
    expect(m06, contains('Direct index fund'));

    final m09 = _allText(_lessonById('lesson-m09')).join(' ');
    expect(m09.contains('15-year lock-in'), isFalse);
    expect(m09.contains('EPF adds 12 percent'), isFalse);

    final moneyText = moneyLessons.map((l) => _allText(l).join(' ')).join('\n');
    expect('15-year lock-in, EEE tax treatment'.allMatches(moneyText).length, 1);
  });

  test('quick bites stay aligned with corrected money and health facts', () {
    final byId = {for (final item in quickBites) item.id: item};
    expect(byId['qb-m04']!.verdict ?? '', contains('whole outstanding'));
    expect(byId['qb-m07']!.bullets.join(' '), contains('5 continuous years'));
    expect(byId['qb-m07']!.bullets.join(' '), contains('₹2.5 lakh'));
    expect(byId['qb-m08']!.verdict ?? '', contains('Direct index funds'));
    expect(
      byId['qb-h02']!.bullets.join(' ').contains('same pathway'),
      isFalse,
    );
    for (final item in quickBites) {
      expect(item.lessonId, isNotNull, reason: '${item.id} needs lessonId');
      expect(
        getLessonById(item.lessonId!),
        isNotNull,
        reason: '${item.id}: lessonId ${item.lessonId}',
      );
    }
  });
}
