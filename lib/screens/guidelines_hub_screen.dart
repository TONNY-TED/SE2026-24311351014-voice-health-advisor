// Guidelines hub: Malawi Standard Treatment Guidelines (6th ed, 2023).
//
// One entry point for the guidelines. The user first chooses the format:
//   * Guidelines PDF  -> landing page with "open in this app" / "another app".
//   * Guidelines Book -> the chapter-by-chapter reader built into the app.

import 'package:material_ui/material_ui.dart';

import '../constants/guidelines_constants.dart';
import 'guidelines_book_screen.dart';
import 'guidelines_landing_screen.dart';

class GuidelinesHubScreen extends StatelessWidget {
  const GuidelinesHubScreen({super.key});

  void _openPdf(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GuidelinesLandingScreen()),
    );
  }

  void _openBook(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GuidelinesBookScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Guidelines'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            GuidelinesConstants.landingTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose how you want to read the national treatment guidelines.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
          const SizedBox(height: 20),
          _ChoiceCard(
            icon: Icons.picture_as_pdf_outlined,
            title: 'Guidelines PDF',
            subtitle:
                'The official 6th edition (2023). Open it here in the app, '
                'or send it to another PDF app.',
            onTap: () => _openPdf(context),
          ),
          const SizedBox(height: 12),
          _ChoiceCard(
            icon: Icons.menu_book_outlined,
            title: 'Guidelines Book',
            subtitle:
                'Read the guidelines chapter by chapter inside the app.',
            onTap: () => _openBook(context),
          ),
          const SizedBox(height: 24),
          Text(
            'Disclaimer',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            GuidelinesConstants.disclaimer,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Large tappable card used for each format choice.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
