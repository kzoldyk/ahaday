import 'package:ahaday/constants/colors.dart';
import 'package:ahaday/data/lessons.dart';
import 'package:ahaday/data/quick_bites.dart';
import 'package:ahaday/models/feed_item.dart';
import 'package:ahaday/models/lesson.dart';
import 'package:ahaday/screens/feed_screen.dart';
import 'package:ahaday/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child, {AppPalette palette = AppPalette.light}) {
  return MaterialApp(
    theme: ThemeData(extensions: [palette]),
    home: child,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FeedItem conversion', () {
    test('all 48 lessons convert cleanly to FeedItem', () {
      final items = feedItemsFromLessons(allLessons);
      expect(items.length, 48);
      for (final item in items) {
        expect(item.kind, FeedItemKind.lesson);
        expect(item.lessonId, item.id);
        expect(item.hook.trim(), isNotEmpty);
        expect(item.takeaway.trim(), isNotEmpty);
        expect(item.source.trim(), isNotEmpty);
        expect(item.bullets.length, inInclusiveRange(1, 3));
        expect(categoryMeta.containsKey(item.category), isTrue);
      }
    });
  });

  group('quickBites catalog', () {
    test('has 32 unique items with 8 per pillar and balanced kinds', () {
      expect(quickBites.length, 32);
      expect(quickBites.map((e) => e.id).toSet().length, 32);

      for (final pillar in categoryMeta.keys) {
        final count = quickBites.where((e) => e.category == pillar).length;
        expect(count, 8, reason: '$pillar should have 8 quick bites');
      }

      final bites = quickBites
          .where((e) => e.kind == FeedItemKind.quickBite)
          .length;
      final myths = quickBites
          .where((e) => e.kind == FeedItemKind.mythFact)
          .length;
      expect(bites, 16);
      expect(myths, 16);
    });

    test('every quickBite links to a valid full lesson via lessonId', () {
      for (final item in quickBites) {
        expect(
          item.lessonId,
          isNotNull,
          reason: '${item.id}: missing lessonId',
        );
        final lesson = getLessonById(item.lessonId!);
        expect(
          lesson,
          isNotNull,
          reason: '${item.id}: lessonId "${item.lessonId}" not found',
        );
      }
    });

    test('zero em dashes, non-empty sources, valid myth/fact verdicts', () {
      for (final item in quickBites) {
        final fields = <String>[
          item.title,
          item.hook,
          ...item.bullets,
          item.takeaway,
          item.source,
          if (item.scriptText != null) item.scriptText!,
          if (item.verdict != null) item.verdict!,
        ];
        for (final text in fields) {
          expect(
            text.contains('\u2014'),
            isFalse,
            reason: '${item.id}: em dash',
          );
          expect(
            text.contains('&mdash;'),
            isFalse,
            reason: '${item.id}: &mdash;',
          );
          expect(
            text.contains('--'),
            isFalse,
            reason: '${item.id}: double hyphen',
          );
        }
        expect(item.source.trim(), isNotEmpty, reason: '${item.id}: source');
        expect(item.bullets.length, lessThanOrEqualTo(3));

        if (item.kind == FeedItemKind.mythFact) {
          expect(item.isTrue, isNotNull, reason: '${item.id}: isTrue');
          expect(item.verdict, isNotNull, reason: '${item.id}: verdict');
          expect(
            item.verdict!.trim(),
            isNotEmpty,
            reason: '${item.id}: verdict',
          );
        }
      }
    });
  });

  group('buildFeedPool', () {
    test(
      'avoids back-to-back duplicate pillars when multiple pillars exist',
      () {
      final pool = buildFeedPool(
        completedIds: const {},
        focusArea: 'all',
        dateKey: '2026-12-27',
      );
      expect(pool.length, 80);
      for (int i = 1; i < pool.length; i++) {
        expect(
          pool[i].category != pool[i - 1].category,
          isTrue,
          reason: 'Adjacent duplicate pillar ${pool[i].category} at index $i',
        );
      }
      },
    );

    test('respects focusArea priority without adjacent duplicates', () {
      final pool = buildFeedPool(
        completedIds: const {},
        focusArea: 'money',
        dateKey: '2026-12-27',
      );
      expect(pool.first.category, 'money');
      for (int i = 1; i < 20; i++) {
        expect(pool[i].category != pool[i - 1].category, isTrue);
      }
    });

    test('respects categoryFilter and savedIds', () {
      final moneyOnly = buildFeedPool(
        completedIds: const {},
        focusArea: 'all',
        dateKey: '2026-12-27',
        categoryFilter: 'money',
      );
      expect(moneyOnly, isNotEmpty);
      expect(moneyOnly.every((i) => i.category == 'money'), isTrue);

      final savedOnly = buildFeedPool(
        completedIds: const {},
        focusArea: 'all',
        dateKey: '2026-12-27',
        categoryFilter: 'saved',
        savedIds: const {'qb-h01', 'qb-m02'},
      );
      expect(savedOnly.map((i) => i.id).toSet(), {'qb-h01', 'qb-m02'});
    });

    test(
      'prioritizes unread items and rotates deterministically when exhausted',
        () {
      final allIds = {
        ...quickBites.map((i) => i.id),
        ...allLessons.map((l) => l.id),
      };
      final oneUnread = allIds.difference({'qb-l01'});
      final withUnread = buildFeedPool(
        completedIds: oneUnread,
        focusArea: 'all',
        dateKey: '2026-12-27',
      );
      expect(withUnread.first.id, 'qb-l01');

      final day1 = buildFeedPool(
        completedIds: allIds,
        focusArea: 'all',
        dateKey: '2026-12-27',
      );
      final day1Again = buildFeedPool(
        completedIds: allIds,
        focusArea: 'all',
        dateKey: '2026-12-27',
      );
      final day2 = buildFeedPool(
        completedIds: allIds,
        focusArea: 'all',
        dateKey: '2026-12-28',
      );
      expect(day1.first.id, day1Again.first.id);
      expect(day1.first.id, isNot(day2.first.id));
      },
    );
    });

  group('FeedScreen widgets', () {
    testWidgets(
      'vertical PageView renders, toggles bookmark, and copies script',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      // Set focusArea to communication so the first quickBite has a script.
      await StorageService.saveOnboarding(
        const OnboardingData(focusArea: 'communication'),
      );

      await tester.pumpWidget(_wrap(const FeedScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('0 / 5 today'), findsOneWidget);
      expect(find.text('Swipe up for next'), findsOneWidget);

      // Copy Script button feedback (now in horizontal bottom action bar).
      expect(find.text('Copy'), findsOneWidget);
      await tester.tap(find.text('Copy'));
      await tester.pump();
      expect(find.text('Copied'), findsOneWidget);
      expect(copiedText, isNotNull);
      expect(copiedText, isNotEmpty);

      // Bookmark toggle saves via StorageService.
      expect(find.text('Save'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Bookmark'));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
      expect(await StorageService.getSavedLessonIds(), isNotEmpty);

        // Pin action opens the shared action sheet and persists a pin.
        await tester.tap(find.bySemanticsLabel('Add action'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField),
          'Audit UPI AutoPay on Sunday',
        );
        await tester.tap(find.text('Pin action'));
        await tester.pumpAndSettle();
        final pins = await StorageService.getActionPins();
        expect(pins.length, 1);
        expect(pins.first.text, 'Audit UPI AutoPay on Sunday');
        expect(pins.first.lessonId, isNotNull);
        expect(find.bySemanticsLabel('Action pinned'), findsOneWidget);

        // Let the 'Copied' reset timer and snack bar complete cleanly.
      await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('swiping auto-counts each card once per session', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await StorageService.saveOnboarding(
        const OnboardingData(focusArea: 'communication'),
      );
      await tester.pumpWidget(_wrap(const FeedScreen()));
      await tester.pumpAndSettle();

      expect(find.text('0 / 5 today'), findsOneWidget);
      expect(await StorageService.getFeedCountToday(), 0);

      // First swipe counts the card left behind.
      await tester.drag(find.byType(PageView), const Offset(0, -700));
      await tester.pumpAndSettle();
      expect(find.text('1 / 5 today'), findsOneWidget);
      expect(await StorageService.getFeedCountToday(), 1);

      // Swiping back does not double-count.
      await tester.drag(find.byType(PageView), const Offset(0, 700));
      await tester.pumpAndSettle();
      expect(find.text('1 / 5 today'), findsOneWidget);
      expect(await StorageService.getFeedCountToday(), 1);

      // Swiping forward over an already-counted card adds nothing.
      await tester.drag(find.byType(PageView), const Offset(0, -700));
      await tester.pumpAndSettle();
      expect(await StorageService.getFeedCountToday(), 1);

      // Swiping to the next new card counts it.
      await tester.drag(find.byType(PageView), const Offset(0, -700));
      await tester.pumpAndSettle();
      expect(find.text('2 / 5 today'), findsOneWidget);
      expect(await StorageService.getFeedCountToday(), 2);
    });

    testWidgets('swiping to the daily cap opens the checkpoint', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrap(const FeedScreen()));
      await tester.pumpAndSettle();

      for (var i = 0; i < 5; i++) {
        await tester.drag(find.byType(PageView), const Offset(0, -700));
        await tester.pumpAndSettle();
      }

      expect(await StorageService.getFeedCountToday(), 5);
      expect(find.text('You learned 5 useful things today.'), findsOneWidget);
      expect(find.text('5 cards read today.'), findsOneWidget);
    });

    testWidgets('Myth/Fact hides verdict and takeaway until tapped', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // In quickReset mode, the first card is a mythFact card.
      await tester.pumpWidget(_wrap(const FeedScreen(quickReset: true)));
      await tester.pumpAndSettle();

      expect(find.text('Myth'), findsOneWidget);
      expect(find.text('Fact'), findsOneWidget);
      expect(find.text('Correct'), findsNothing);
      expect(find.text('Not quite'), findsNothing);
      expect(find.text('Key takeaway'), findsNothing);

      await tester.tap(find.text('Myth'));
      await tester.pumpAndSettle();

      final revealed =
          find.text('Correct').evaluate().isNotEmpty ||
          find.text('Not quite').evaluate().isNotEmpty;
      expect(revealed, isTrue);
      expect(find.text('Key takeaway'), findsOneWidget);
    });

    testWidgets('session cap checkpoint card appears and +3 more extends cap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await StorageService.setDailyGoal(3);
      await StorageService.incrementFeedCountToday();
      await StorageService.incrementFeedCountToday();
      await StorageService.incrementFeedCountToday();

      await tester.pumpWidget(_wrap(const FeedScreen()));
      await tester.pumpAndSettle();

      expect(find.text('You learned 3 useful things today.'), findsOneWidget);
      expect(find.text('3 cards read today.'), findsOneWidget);
      expect(find.textContaining('doomscrolling'), findsNothing);
      expect(find.text('Done for today'), findsOneWidget);
      expect(find.text('+3 more'), findsOneWidget);

      await tester.tap(find.text('+3 more'));
      await tester.pumpAndSettle();

      expect(find.text('3 / 6 today'), findsOneWidget);
      expect(find.text('You learned 3 useful things today.'), findsNothing);
      expect(find.byType(PageView), findsOneWidget);
    });
  });
}
