import 'package:material_ui/material_ui.dart';

/// Explains the app's purpose and how to read the included policy.
class HelpTab extends StatelessWidget {
  const HelpTab({super.key});

  static const _sections = <({IconData icon, String title, String body})>[
    (
      icon: Icons.menu_book_outlined,
      title: 'What this app contains',
      body:
          'This app presents the privacy policy and warranty information for '
          'StefanRonnkvist.com in a focused, readable format.',
    ),
    (
      icon: Icons.touch_app_outlined,
      title: 'Reading the policy',
      body:
          'Choose Policy in the navigation bar to read the document. Scroll to '
          'review every section: information collection, data storage, how '
          'information is used and shared, third-party services, the apps the '
          'policy covers, the warranty disclaimer, and policy changes.',
    ),
    (
      icon: Icons.apps_outlined,
      title: 'Apps covered',
      body:
          'The policy applies to each app it lists. Every app is shown with its '
          'package name, which is derived from the first web address of that '
          'project.',
    ),
    (
      icon: Icons.shield_outlined,
      title: 'Privacy at a glance',
      body:
          'All storage stays on your device, and nothing is uploaded to a server '
          'or cloud service. No third-party services are used, so there is no '
          'analytics, advertising, or usage tracking.',
    ),
    (
      icon: Icons.update_outlined,
      title: 'Effective date',
      body:
          'The date at the top of the Policy tab is stamped when this version of '
          'the app is built, matching the copy published at '
          'privacy.stefanronnkvist.com. A newer app build may carry a revised '
          'date and revised policy text.',
    ),
    (
      icon: Icons.lock_outline,
      title: 'Access',
      body:
          'No account or sign-in is required. The policy and help text are '
          'bundled with the installed app and work offline.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'About this app',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontFamily: 'Georgia',
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'A quick guide to the policy viewer and the document it shows.',
              style: TextStyle(color: Color(0xFF5F6B63)),
            ),
            const SizedBox(height: 28),
            for (final section in _sections) ...[
              _HelpSection(
                icon: section.icon,
                title: section.title,
                body: section.body,
              ),
              const Divider(height: 32),
            ],
          ],
        ),
      ),
    );
  }
}

class _HelpSection extends StatelessWidget {
  const _HelpSection({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF167A5A), size: 24),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(body),
            ],
          ),
        ),
      ],
    );
  }
}
