import 'package:flutter_test/flutter_test.dart';
import 'package:ahaday/main.dart';

void main() {
  testWidgets('AhaDayApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AhaDayApp(isOnboarded: false));
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    expect(find.text('What do you want to learn first?'), findsOneWidget);
  });
}
