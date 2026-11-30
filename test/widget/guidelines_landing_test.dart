// Widget tests for the Guidelines landing page:
// citation + disclaimer are visible, "Open Guidelines" opens the PDF viewer
// (loading state, no native plugin needed), and the external-open failure path
// shows a friendly message.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthcare_assistant/constants/guidelines_constants.dart';
import 'package:healthcare_assistant/screens/guidelines_landing_screen.dart';
import 'package:healthcare_assistant/screens/guidelines_pdf_viewer_screen.dart';
import 'package:healthcare_assistant/services/guidelines_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service double: no file I/O and no platform plugins.
class _FakeGuidelinesService extends GuidelinesService {
  _FakeGuidelinesService({
    this.externalResult = ExternalOpenResult.opened,
    this.lastPage,
  });

  final ExternalOpenResult externalResult;
  int? lastPage;

  @override
  Future<ExternalOpenResult> openInExternalApp() async => externalResult;

  @override
  Future<int?> loadLastPage() async => lastPage;

  @override
  Future<void> saveLastPage(int page) async {
    lastPage = page;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  // The landing page is a scrolling list; use a tall viewport so every section
  // is built and can be asserted/tapped.
  void useTallSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('landing page shows the citation and disclaimer', (tester) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: GuidelinesLandingScreen(service: _FakeGuidelinesService()),
      ),
    );
    await tester.pump();

    expect(find.text(GuidelinesConstants.landingTitle), findsOneWidget);
    expect(find.text(GuidelinesConstants.fullCitation), findsOneWidget);
    expect(find.textContaining(GuidelinesConstants.shortCitation), findsOneWidget);
    expect(find.text(GuidelinesConstants.disclaimer), findsOneWidget);
    expect(find.text('Open PDF in this app'), findsOneWidget);
    expect(find.text('Open PDF in another app'), findsOneWidget);
  });

  testWidgets('Open PDF in this app opens the PDF viewer', (tester) async {
    useTallSurface(tester);
    final pending = Completer<PdfDocument>();

    await tester.pumpWidget(
      MaterialApp(
        home: GuidelinesLandingScreen(
          service: _FakeGuidelinesService(),
          opener: () => pending.future,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Open PDF in this app'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(GuidelinesPdfViewerScreen), findsOneWidget);
    expect(find.text('Opening guidelines...'), findsOneWidget);
    // Falls back to the printed page count while the document loads.
    expect(
      find.text('Page 1 of ${GuidelinesConstants.printedPageCount}'),
      findsOneWidget,
    );

    // Dispose the viewer so its tickers stop.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('offers Continue from the last viewed page', (tester) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: GuidelinesLandingScreen(
          service: _FakeGuidelinesService(lastPage: 120),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Continue from page 120'), findsOneWidget);
  });

  testWidgets('shows a message when no app can open PDFs', (tester) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: GuidelinesLandingScreen(
          service: _FakeGuidelinesService(
            externalResult: ExternalOpenResult.noApp,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Open PDF in another app'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('No app on this device can open PDF files.'),
      findsOneWidget,
    );
  });
}
