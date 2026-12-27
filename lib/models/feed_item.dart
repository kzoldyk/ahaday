import 'lesson.dart';

enum FeedItemKind {
  lesson,
  quickBite,
  mythFact,
}

/// Unified card model for the vertical anti-doomscroll feed.
///
/// Lessons are adapted on demand via [feedItemsFromLessons] so full lesson
/// copy stays in a single place.
class FeedItem {
  final String id;
  final FeedItemKind kind;
  final String category; // key in categoryMeta
  final String title;
  final String hook;
  final List<String> bullets; // max 3 punchy lines
  final String takeaway;
  final String source;
  final String? lessonId;
  final String? scriptText;
  final bool? isTrue;
  final String? verdict;

  const FeedItem({
    required this.id,
    required this.kind,
    required this.category,
    required this.title,
    required this.hook,
    required this.bullets,
    required this.takeaway,
    required this.source,
    this.lessonId,
    this.scriptText,
    this.isTrue,
    this.verdict,
  });

  int get estimatedSeconds {
    if (kind == FeedItemKind.lesson) return 90;
    if (kind == FeedItemKind.mythFact) return 15;
    if (scriptText != null && scriptText!.isNotEmpty) return 25;
    return 20;
  }
}

/// Converts full [Lesson] records into feed cards without duplicating text.
List<FeedItem> feedItemsFromLessons(List<Lesson> lessons) {
  return lessons.map(_feedItemFromLesson).toList(growable: false);
}

FeedItem _feedItemFromLesson(Lesson lesson) {
  return FeedItem(
    id: lesson.id,
    kind: FeedItemKind.lesson,
    category: lesson.category,
    title: lesson.title,
    hook: lesson.hook,
    bullets: _extractBullets(lesson),
    takeaway: lesson.takeaway,
    source: lesson.source,
    lessonId: lesson.id,
  );
}

List<String> _extractBullets(Lesson lesson) {
  final bullets = <String>[];

  for (final section in lesson.sections) {
    for (final rawLine in section.body.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final cleaned = _stripLinePrefix(line);
      if (cleaned.length < 18 || cleaned.length > 140) continue;
      if (bullets.contains(cleaned)) continue;

      bullets.add(cleaned);
      if (bullets.length == 3) return bullets;
    }
  }

  // Fallback for lessons whose lines are all very short or very long.
  if (bullets.length < 3) {
    for (final section in lesson.sections) {
      for (final rawLine in section.body.split('\n')) {
        final cleaned = _stripLinePrefix(rawLine.trim());
        if (cleaned.isEmpty || bullets.contains(cleaned)) continue;
        bullets.add(_trimToSentence(cleaned, 120));
        if (bullets.length == 3) return bullets;
      }
    }
  }

  return bullets;
}

String _stripLinePrefix(String line) {
  if (line.startsWith('• ') ||
      line.startsWith('✓ ') ||
      line.startsWith('✕ ')) {
    return line.substring(2).trim();
  }
  final numbered = RegExp(r'^\d+\.\s+(.*)$').firstMatch(line);
  if (numbered != null) {
    return numbered.group(1)!.trim();
  }
  return line;
}

String _trimToSentence(String text, int maxChars) {
  if (text.length <= maxChars) return text;
  final cut = text.substring(0, maxChars);
  final lastSpace = cut.lastIndexOf(' ');
  final shortened = lastSpace > 40 ? cut.substring(0, lastSpace) : cut;
  return '${shortened.trimRight()}...';
}
