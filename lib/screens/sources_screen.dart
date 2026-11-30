// Sources Screen: lists the real authorities behind every answer.
// Each card shows what to verify there and the API when one exists.

import 'package:material_ui/material_ui.dart';

import '../constants/guidelines_constants.dart';
import '../screens/guidelines_landing_screen.dart';
import '../screens/guidelines_book_screen.dart';
import '../services/source_registry.dart';

class SourcesScreen extends StatefulWidget {
  const SourcesScreen({super.key});

  @override
  State<SourcesScreen> createState() => _SourcesScreenState();
}

class _SourcesScreenState extends State<SourcesScreen> {
  // Loaded authorities, null while reading the asset.
  List<HealthSource>? _sources;

  @override
  void initState() {
    super.initState();
    // Load the 6-authority catalog once.
    SourceRegistry.load().then((list) {
      if (mounted) setState(() => _sources = list);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Top bar with back button.
      appBar: AppBar(title: const Text('Knowledge Sources'), centerTitle: true),
      body: _sources == null
          // Spinner while the JSON asset loads.
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _sources!.length + 2,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                // First item: the Malawi Standard Treatment Guidelines book card.
                if (i == 0) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Malawi Standard Treatment Guidelines (6th ed.)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Ministry of Health, Malawi. (2023). Malawi Standard Treatment Guidelines (6th ed.), incorporating the Malawi Essential Medicines List (MEML). Lilongwe: Ministry of Health.',
                            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Source: MoH, 2023, Malawi Standard Treatment Guidelines, sixth Edition.',
                            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const GuidelinesBookScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.menu_book_outlined),
                            label: const Text('Open Guidelines Book'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // Second item: the bundled official Guidelines PDF.
                if (i == 1) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            GuidelinesConstants.landingTitle,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Publisher: ${GuidelinesConstants.publisher}\n'
                            'Year: ${GuidelinesConstants.editionYear}   '
                            'Edition: ${GuidelinesConstants.edition}',
                            style: TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            GuidelinesConstants.fullCitation,
                            style: TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Notes: ${GuidelinesConstants.sourcesNotes}',
                            style: TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const GuidelinesLandingScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: const Text('Open Guidelines PDF'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // One card per authority.
                final s = _sources![i - 2];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Authority name.
                        Text(
                          s.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Homepage URL (copy into browser to verify).
                        SelectableText(
                          s.url,
                          style: const TextStyle(color: Color(0xFF1E3A8A)),
                        ),
                        const SizedBox(height: 6),
                        Text('Use for: ${s.useFor}'),
                        const SizedBox(height: 4),
                        Text(s.how, style: const TextStyle(color: Colors.grey)),
                        // API endpoint chip when the source has one.
                        if (s.api != null) ...[
                          const SizedBox(height: 6),
                          SelectableText(
                            'API: ${s.api}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
