import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ahaday/main.dart';
import 'package:ahaday/data/lessons.dart';
import 'package:ahaday/screens/explore_screen.dart';
import 'package:ahaday/screens/progress_screen.dart';
import 'package:ahaday/widgets/ios_components.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  // Tapping bottom navigation by label; scoping to FrostedPillNavBar keeps the
  // match unambiguous even when a tab's body repeats a similar word.
  Finder navTab(String label) => find.descendant(
        of: find.byType(FrostedPillNavBar),
        matching: find.text(label),
      );

  testWidgets('onboarding to completion updates Today, Growth and Explore',
      (WidgetTester tester) async {
    // A tall viewport keeps onboarding options and lesson actions on screen.
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AhaDayApp(isOnboarded: false));
    await tester.pumpAndSettle();

    // Step 1: pick a focus area (default "All topics").
    expect(find.text('STEP 1 OF 2'), findsOneWidget);
    expect(find.text('What do you want to scroll?'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue →'));
    await tester.pumpAndSettle();

    // Step 2: optional name, then finish.
    expect(find.text('STEP 2 OF 2'), findsOneWidget);
    expect(find.text('What should we call you?'), findsOneWidget);

    await tester.ensureVisible(find.text("Start Today's Lesson →"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Start Today's Lesson →"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Home tab shows today's lesson with a Start action.
    final firstLesson = allLessons.first;
    expect(find.text('Start →'), findsOneWidget);
    expect(find.text(firstLesson.title), findsWidgets);

    // Open the lesson from the Today card.
    await tester.ensureVisible(find.text('Start →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start →'));
    await tester.pumpAndSettle();

    // Lesson screen: mark it done.
    expect(find.text('Mark as done ✓'), findsOneWidget);
    await tester.ensureVisible(find.text('Mark as done ✓'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as done ✓'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Completed ✓'), findsOneWidget);

    // Close the lesson and land back on Today.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Today reflects the completion immediately.
    expect(find.text('✓ Completed'), findsOneWidget);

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
        matching: find.text('✓ Done'),
      ),
      findsOneWidget,
    );
  });
}
