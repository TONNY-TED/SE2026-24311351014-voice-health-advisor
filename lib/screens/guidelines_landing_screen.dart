// Guidelines landing screen: Malawi Standard Treatment Guidelines (6th ed, 2023).
//
// Explains what the document is, shows the citation and safety disclaimer, then
// lets the user open the bundled PDF in-app or in another installed app.

import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';

import '../constants/guidelines_constants.dart';
import '../services/guidelines_service.dart';
import 'guidelines_pdf_viewer_screen.dart';

/// Creates the PDF document future for the viewer. Injected in tests.
typedef GuidelinesDocumentOpener = Future<PdfDocument> Function();

class GuidelinesLandingScreen extends StatefulWidget {
  const GuidelinesLandingScreen({
    super.key,
    this.opener,
    this.service,
  });

  /// Defaults to [GuidelinesService.openDocument].
  final GuidelinesDocumentOpener? opener;

  /// Defaults to [GuidelinesService.instance].
  final GuidelinesService? service;

  @override
  State<GuidelinesLandingScreen> createState() => _GuidelinesLandingScreenState();
}

class _GuidelinesLandingScreenState extends State<GuidelinesLandingScreen> {
  GuidelinesService get _service => widget.service ?? GuidelinesService.instance;

  int? _lastPage;
  bool _openingExternal = false;

  @override
  void initState() {
    super.initState();
    _service.loadLastPage().then((page) {
      if (mounted) setState(() => _lastPage = page);
    });
  }

  void _openInApp({int? page}) {
    final future = (widget.opener ?? _service.openDocument)();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GuidelinesPdfViewerScreen(
          document: future,
          initialPage: page ?? _lastPage ?? 1,
        ),
      ),
    );
  }

  Future<void> _openExternally() async {
    if (_openingExternal) return;
    setState(() => _openingExternal = true);
    final result = await _service.openInExternalApp();
    if (!mounted) return;
    setState(() => _openingExternal = false);

    final String message;
    switch (result) {
      case ExternalOpenResult.opened:
        return;
      case ExternalOpenResult.noApp:
        message = 'No app on this device can open PDF files.';
      case ExternalOpenResult.failed:
        message = 'Could not open the Guidelines in another app.';
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Guidelines PDF'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            GuidelinesConstants.landingTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            GuidelinesConstants.landingDescription,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
          const SizedBox(height: 20),
          _Section(
            title: 'Citation',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(GuidelinesConstants.fullCitation),
                const SizedBox(height: 6),
                Text(
                  'Short form: ${GuidelinesConstants.shortCitation}',
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          if (GuidelinesConstants.guidelinesPermissionNote.isNotEmpty)
            _Section(
              title: 'Permission note',
              child: Text(GuidelinesConstants.guidelinesPermissionNote),
            ),
          _Section(
            title: 'Disclaimer',
            child: Text(
              GuidelinesConstants.disclaimer,
              style: const TextStyle(height: 1.4),
            ),
          ),
          if (_lastPage != null && _lastPage! > 1) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _openInApp(page: _lastPage),
                icon: const Icon(Icons.bookmark_outline),
                label: Text('Continue from page $_lastPage'),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openInApp,
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Open PDF in this app'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openingExternal ? null : _openExternally,
              icon: _openingExternal
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.open_in_new),
              label: const Text('Open PDF in another app'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Works fully offline. The document is included with the app.',
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
