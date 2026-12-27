import 'dart:math';
import '../models/feed_item.dart';
import '../models/lesson.dart';
import 'health_lessons.dart';
import 'communication_lessons.dart';
import 'money_lessons.dart';
import 'life_lessons.dart';
import 'quick_bites.dart';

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

/// Builds the ordered card pool for the vertical Feed.
///
/// Interleaves Quick Bites, Myth/Fact checks, and Lesson cards, prioritizes
/// unread items, respects [focusArea] and [categoryFilter], avoids back-to-back
/// cards from the same pillar when multiple pillars are available, and rotates
/// deterministically by [dateKey] once all items have been read.
List<FeedItem> buildFeedPool({
  required Set<String> completedIds,
  required String focusArea,
  required String dateKey,
  String categoryFilter = 'all',
  Set<String> savedIds = const {},
}) {
  final catalog = <FeedItem>[
    ...quickBites,
    ...feedItemsFromLessons(allLessons),
  ];

  final Iterable<FeedItem> filtered;
  if (categoryFilter == 'saved') {
    filtered = catalog.where(
      (item) =>
          savedIds.contains(item.id) ||
          (item.lessonId != null && savedIds.contains(item.lessonId)),
    );
  } else if (categoryFilter != 'all' &&
      categoryFilter != 'both' &&
      categoryFilter.isNotEmpty) {
    filtered = catalog.where((item) => item.category == categoryFilter);
  } else {
    filtered = catalog;
  }

  final items = filtered.toList();
  if (items.isEmpty) return const [];

  final wildcardFocus =
      focusArea.isEmpty || focusArea == 'all' || focusArea == 'both';
  final preferred =
      (!wildcardFocus && (categoryFilter == 'all' || categoryFilter == 'both' || categoryFilter.isEmpty))
          ? focusArea
          : null;

  final unread = _interleaveByKind(
    items.where((item) => !completedIds.contains(item.id)).toList(),
  );
  var read = _interleaveByKind(
    items.where((item) => completedIds.contains(item.id)).toList(),
  );

  // Rotate deterministically by dateKey when the pool is exhausted so the
  // feed stays fresh without dead-ending.
  if (unread.isEmpty && read.length > 1) {
    final offset = ((_dayNumber(dateKey) % read.length) + read.length) %
        read.length;
    read = [...read.sublist(offset), ...read.sublist(0, offset)];
  }

  final result = <FeedItem>[];
  final arrangedUnread = _spreadPillars(unread, preferredCategory: preferred);
  result.addAll(arrangedUnread);

  final lastUnreadCategory =
      arrangedUnread.isEmpty ? null : arrangedUnread.last.category;
  result.addAll(
    _spreadPillars(
      read,
      preferredCategory: preferred,
      initialLastCategory: lastUnreadCategory,
    ),
  );
  return result;
}

List<FeedItem> _interleaveByKind(List<FeedItem> items) {
  final bites = _roundRobinByCategory(
    items.where((i) => i.kind == FeedItemKind.quickBite).toList(),
  );
  final myths = _roundRobinByCategory(
    items.where((i) => i.kind == FeedItemKind.mythFact).toList(),
  );
  final lessons = _roundRobinByCategory(
    items.where((i) => i.kind == FeedItemKind.lesson).toList(),
  );

  final groups = [bites, myths, lessons];
  final maxLen = groups.map((g) => g.length).reduce(max);
  final out = <FeedItem>[];
  for (int i = 0; i < maxLen; i++) {
    for (final group in groups) {
      if (i < group.length) out.add(group[i]);
    }
  }
  return out;
}

List<FeedItem> _roundRobinByCategory(List<FeedItem> items) {
  if (items.length <= 1) return items;
  final buckets = <String, List<FeedItem>>{};
  for (final item in items) {
    buckets.putIfAbsent(item.category, () => <FeedItem>[]).add(item);
  }
  final groups = buckets.values.toList();
  final maxLen = groups.map((g) => g.length).reduce(max);
  final out = <FeedItem>[];
  for (int i = 0; i < maxLen; i++) {
    for (final group in groups) {
      if (i < group.length) out.add(group[i]);
    }
  }
  return out;
}

List<FeedItem> _spreadPillars(
  List<FeedItem> items, {
  String? preferredCategory,
  String? initialLastCategory,
}) {
  final remaining = List<FeedItem>.from(items);
  final out = <FeedItem>[];
  var lastCategory = initialLastCategory;

  while (remaining.isNotEmpty) {
    int chosenIndex = -1;

    // 1. Prefer focusArea when it won't repeat the previous pillar.
    if (preferredCategory != null && lastCategory != preferredCategory) {
      chosenIndex =
          remaining.indexWhere((item) => item.category == preferredCategory);
    }

    // 2. Otherwise pick the first item from a different pillar.
    if (chosenIndex == -1 && lastCategory != null) {
      chosenIndex =
          remaining.indexWhere((item) => item.category != lastCategory);
    }

    // 3. Fallback when only one pillar remains (or at the very start).
    if (chosenIndex == -1) {
      chosenIndex = 0;
    }

    final picked = remaining.removeAt(chosenIndex);
    out.add(picked);
    lastCategory = picked.category;
  }

  return out;
}
