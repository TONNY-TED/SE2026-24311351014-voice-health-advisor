// Widget tests for the Guidelines hub: the user is asked to choose between the
// PDF and the in-app book, and each choice opens the right screen.

import 'package:flutter_test/flutter_test.dart';
import 'package:healthcare_assistant/screens/guidelines_book_screen.dart';
import 'package:healthcare_assistant/screens/guidelines_hub_screen.dart';
import 'package:healthcare_assistant/screens/guidelines_landing_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  void useTallSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('hub offers the PDF and the book', (tester) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      const MaterialApp(home: GuidelinesHubScreen()),
    );
    await tester.pump();

    expect(find.text('Guidelines PDF'), findsOneWidget);
    expect(find.text('Guidelines Book'), findsOneWidget);
  });

  testWidgets('choosing the PDF opens the landing page', (tester) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      const MaterialApp(home: GuidelinesHubScreen()),
    );
    await tester.pump();

    await tester.tap(find.text('Guidelines PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(GuidelinesLandingScreen), findsOneWidget);
    expect(find.text('Open PDF in this app'), findsOneWidget);
    expect(find.text('Open PDF in another app'), findsOneWidget);
  });

  testWidgets('choosing the book opens the book reader', (tester) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      const MaterialApp(home: GuidelinesHubScreen()),
    );
    await tester.pump();

    await tester.tap(find.text('Guidelines Book'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(GuidelinesBookScreen), findsOneWidget);

    // Let the book's asset load settle, then dispose the screen.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
  });
}
