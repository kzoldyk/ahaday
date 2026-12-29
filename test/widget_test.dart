import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ahaday/constants/colors.dart';
import 'package:ahaday/main.dart';
import 'package:ahaday/data/lessons.dart';
import 'package:ahaday/data/quick_bites.dart';
import 'package:ahaday/models/feed_item.dart';
import 'package:ahaday/screens/explore_screen.dart';
import 'package:ahaday/screens/feed_screen.dart';
import 'package:ahaday/screens/lesson_screen.dart';
import 'package:ahaday/screens/progress_screen.dart';
import 'package:ahaday/services/storage_service.dart';
import 'package:ahaday/widgets/ios_components.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  // Tapping bottom navigation by label; scoping to DockedTabBar keeps the
  // match unambiguous even when a tab's body repeats a similar word.
  Finder navTab(String label) => find.descendant(
        of: find.byType(DockedTabBar),
        matching: find.text(label),
      );

  testWidgets('onboarding to completion updates Today, Growth and Explore', (
    WidgetTester tester,
  ) async {
    // A tall viewport keeps onboarding options and lesson actions on screen.
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AhaDayApp(isOnboarded: false));
    await tester.pumpAndSettle();

    // Single-step setup: focus area and optional name together.
    expect(find.text('Step 1 of 2'), findsNothing);
    expect(find.text('What do you want to read?'), findsOneWidget);
    expect(find.text('What should we call you?'), findsOneWidget);
    expect(find.text("Start Today's Lesson →"), findsOneWidget);

    final firstLesson = allLessons.first;
    await tester.ensureVisible(find.text("Start Today's Lesson →"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Start Today's Lesson →"));
    await tester.pumpAndSettle();

    // The CTA opens the first lesson directly.
    expect(find.byType(LessonScreen), findsOneWidget);
    expect(find.text(firstLesson.title), findsWidgets);

    // Lesson screen: mark it done.
    expect(find.text('Mark as done'), findsOneWidget);
    await tester.ensureVisible(find.text('Mark as done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Completed ✓'), findsOneWidget);

    // Close the lesson and land on Today.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // 4-tab navigation bar is present.
    expect(navTab('Today'), findsOneWidget);
    expect(navTab('Feed'), findsOneWidget);
    expect(navTab('Explore'), findsOneWidget);
    expect(navTab('Growth'), findsOneWidget);

    // Today shows the completed pick and hero CTA.
    expect(find.text("Read today's cards"), findsOneWidget);
    expect(find.text('Urge to scroll? Take a 2-min reset'), findsOneWidget);
    expect(find.text('Review lesson'), findsOneWidget);
    expect(find.text(firstLesson.title), findsWidgets);

    // Today reflects the completion immediately.
    expect(find.text('Completed'), findsOneWidget);

    // Growth tab updated immediately: empty state gone, lesson listed.
    await tester.tap(navTab('Growth'));
    await tester.pumpAndSettle();
    expect(find.text('Your Growth'), findsOneWidget);
    expect(find.text('No lessons completed yet'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ProgressScreen),
        matching: find.text(firstLesson.title),
      ),
      findsWidgets,
    );

    // Explore tab updated immediately: the completed card shows Done.
    await tester.tap(navTab('Explore'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ExploreScreen),
        matching: find.text('Done'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Today CTA switches to Feed tab and 2-min reset opens modal', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AhaDayApp(isOnboarded: true));
    await tester.pumpAndSettle();

    // Primary CTA jumps to the Feed tab.
    await tester.tap(find.text("Read today's cards"));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(FeedScreen),
        matching: find.text('0 / 5 today'),
      ),
      findsOneWidget,
    );

    // Return to Today and launch 2-min reset modal.
    await tester.tap(navTab('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Urge to scroll? Take a 2-min reset'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 3 reset'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 3 reset'), findsNothing);
  });

  testWidgets('Explore Saved, Scripts, Myths filters and bookmark toggle', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AhaDayApp(isOnboarded: true));
    await tester.pumpAndSettle();

    await tester.tap(navTab('Explore'));
    await tester.pumpAndSettle();

    // Pillar filters show matching Quick Bites alongside full lessons.
    final healthPill = find
        .ancestor(
          of: find.text('Health'),
          matching: find.byType(PressableScale),
        )
        .first;
    await tester.tap(healthPill);
    await tester.pumpAndSettle();
    final healthBite = quickBites.firstWhere((q) => q.category == 'health');
    expect(find.text(healthBite.title), findsOneWidget);

    // Empty Saved state initially.
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing saved yet'), findsOneWidget);

    // Scripts filter lists quickBite script cards and opens detail sheet.
    await tester.tap(find.text('Scripts'));
    await tester.pumpAndSettle();
    final firstScript = quickBites.firstWhere(
      (q) => q.scriptText != null && q.scriptText!.isNotEmpty,
    );
    expect(find.text(firstScript.title), findsOneWidget);

    // Verify 44x44 bookmark button exists on the card and toggle it.
    final bookmarkBtn = find.byTooltip('Save bookmark').first;
    final btnSize = tester.getSize(bookmarkBtn);
    expect(btnSize.width, greaterThanOrEqualTo(44));
    expect(btnSize.height, greaterThanOrEqualTo(44));
    await tester.tap(bookmarkBtn);
    await tester.pumpAndSettle();

    // Saved count badge updates to 1.
    expect(find.text('Saved (1)'), findsOneWidget);

    // Myths filter shows Myth/Fact cards.
    await tester.tap(find.text('Myths'));
    await tester.pumpAndSettle();
    final firstMyth = quickBites.firstWhere(
      (q) => q.kind == FeedItemKind.mythFact,
    );
    expect(find.text(firstMyth.title), findsOneWidget);

    // Opening the myth card shows Myth/Fact reveal sheet without spoiler.
    await tester.tap(find.text(firstMyth.title));
    await tester.pumpAndSettle();
    expect(find.text('Myth'), findsOneWidget);
    expect(find.text('Fact'), findsOneWidget);
    expect(find.text('Key takeaway'), findsNothing);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Saved filter now shows the bookmarked script card.
    await tester.tap(find.text('Saved (1)'));
    await tester.pumpAndSettle();
    expect(find.text(firstScript.title), findsOneWidget);
  });

  testWidgets('LessonScreen bookmark toggle and pin action sheet persist', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final lesson = allLessons.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppPalette.light]),
        home: LessonScreen(lesson: lesson),
      ),
    );
    await tester.pumpAndSettle();

    // Bookmark toggle.
    await tester.tap(find.byTooltip('Bookmark lesson'));
    await tester.pumpAndSettle();
    expect(await StorageService.isLessonSaved(lesson.id), isTrue);
    expect(find.byTooltip('Remove bookmark'), findsOneWidget);

    // Pin action sheet opens and saves a 1-line action note.
    await tester.tap(find.byTooltip('Add action'));
    await tester.pumpAndSettle();
    expect(find.text('Add action'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Audit medicines Sunday');
    await tester.tap(find.text('Pin action'));
    await tester.pumpAndSettle();

    final pins = await StorageService.getActionPins();
    expect(pins.length, 1);
    expect(pins.first.text, 'Audit medicines Sunday');
    expect(pins.first.lessonId, lesson.id);
    expect(find.byIcon(CupertinoIcons.pin_fill), findsOneWidget);
  });

  testWidgets(
      'Growth shows 7-day dots, pillar mastery, Saved jump, and live theme switch',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await StorageService.markLessonCompleted('lesson-h01');
    await StorageService.toggleSavedLesson('lesson-m01');
    await StorageService.incrementFeedCountToday();
    await StorageService.incrementFeedCountToday();

    await tester.pumpWidget(
      const AhaDayApp(isOnboarded: true, initialThemeMode: 'light'),
    );
    await tester.pumpAndSettle();

      // Today uses the same slash notation as Growth and has a Saved shortcut.
      expect(find.text('2 / 5'), findsOneWidget);
      expect(find.text('Saved cards'), findsOneWidget);
      await tester.tap(find.text('Saved cards'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ExploreScreen),
          matching: find.text('Saved (1)'),
        ),
        findsOneWidget,
      );

    // Navigate to Growth tab.
    await tester.tap(navTab('Growth'));
    await tester.pumpAndSettle();

    // Honest 7-day row and single daily progress ring.
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('1 / 7 days'), findsOneWidget);
    expect(find.text('2 / 5'), findsOneWidget);
      expect(find.textContaining('Every big tree'), findsNothing);
      expect(find.textContaining('One small root'), findsNothing);

    // Pillar mastery counts reflect real completion (Health 1 / 12, others 0 / 12).
    expect(find.text('Pillars'), findsOneWidget);
    expect(find.text('1 / 12'), findsOneWidget);
    expect(find.text('0 / 12'), findsNWidgets(3));

    // Switch Reading Theme: Light -> Warm -> Dark.
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    Color currentScaffoldBg() {
      final ctx = tester.element(find.byType(ProgressScreen));
      return Theme.of(ctx).scaffoldBackgroundColor;
    }

    expect(currentScaffoldBg(), AppPalette.light.bg);

    await tester.tap(find.text('Warm'));
    await tester.pumpAndSettle();
    expect(currentScaffoldBg(), AppPalette.warm.bg);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(currentScaffoldBg(), AppPalette.dark.bg);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Tapping "Saved for later" jumps to Explore with Saved filter active.
    await tester.tap(find.text('Saved for later'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ExploreScreen),
        matching: find.text('Saved (1)'),
      ),
      findsOneWidget,
    );
    },
  );

  testWidgets(
    'Explore pills stay unclipped and bookmarks stay 44x44 on phone',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const AhaDayApp(isOnboarded: true));
      await tester.pumpAndSettle();
      await tester.tap(navTab('Explore'));
      await tester.pumpAndSettle();

      final moneyPill = find
          .ancestor(
            of: find.text('Money'),
            matching: find.byType(PressableScale),
          )
          .first;
      expect(moneyPill, findsOneWidget);
      final rect = tester.getRect(moneyPill);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(390));

      final bookmarkBtn = find.byTooltip('Save bookmark').first;
      expect(tester.getSize(bookmarkBtn), const Size(44, 44));
    },
  );
}
