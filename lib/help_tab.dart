import 'package:material_ui/material_ui.dart';

/// Help and troubleshooting information for the online policy viewer.
class HelpTab extends StatelessWidget {
  const HelpTab({super.key});

  static const _sections = [
    _HelpSection(
      title: 'Using the app',
      body:
          'The Policy tab contains the complete privacy policy and warranty. '
          'Scroll to read it, or select Help for answers and troubleshooting.',
      icon: Icons.menu_book_outlined,
    ),
    _HelpSection(
      title: 'Projects list',
      body:
          'The Projects section is populated from appdata.csv on '
          'StefanRonnkvist.com. Each card shows the developer, app name, '
          'package name, and build date. If the file is missing or empty, use '
          'Retry to try loading it again.',
      icon: Icons.apps_outlined,
    ),
    _HelpSection(
      title: 'Internet access',
      body:
          'The app requests policy and project data from StefanRonnkvist.com. '
          'The policy remains available from a bundled copy when offline; '
          'project data requires an internet connection. No account or sign-in '
          'is required.',
      icon: Icons.offline_bolt_outlined,
    ),
    _HelpSection(
      title: 'About this app',
      body:
          'This app displays policy information; it does not create privacy '
          'policies or provide legal advice. Refer to the Policy tab for the '
          'current terms and warranty disclaimer.',
      icon: Icons.info_outline,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 780),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAF8),
            border: Border.all(color: const Color(0xFFD7DED9)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Help',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontFamily: 'Georgia',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Quick answers about reading the policy and using this app.',
              ),
              const SizedBox(height: 20),
              for (final section in _sections) ...[
                _HelpCard(section: section),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpSection {
  const _HelpSection({
    required this.title,
    required this.body,
    required this.icon,
  });

  final String title;
  final String body;
  final IconData icon;
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.section});

  final _HelpSection section;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFFD7DED9)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(section.icon, color: const Color(0xFF176B4B)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.title,
                    style: const TextStyle(
                      color: Color(0xFF17211B),
                      fontWeight: FontWeight.w600,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(section.body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
