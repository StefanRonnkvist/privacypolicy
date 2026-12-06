import 'package:material_ui/material_ui.dart';
import 'package:privacypolicy/app_info.dart';
import 'package:privacypolicy/privacy_policy_build_date.dart';
import 'package:privacypolicy/projects_data.dart';

/// Displays the complete privacy policy as a centered list of sections.
class PrivacyTab extends StatelessWidget {
  const PrivacyTab({super.key});

  /// Policy content kept separately from layout so each section is rendered
  /// consistently by [_PrivacySectionRow].
  static const sections = <PrivacySection>[
    PrivacySection(
      title: 'Information Collection',
      description:
          'This website may collect information that you provide directly, '
          'such as your name, email address, and the contents of messages you '
          'send through a contact form.',
    ),
    PrivacySection(
      title: 'Data Storage',
      description:
          'All storage is local to your device. Nothing is stored remotely, '
          'and no data is uploaded to a server or any cloud service.',
    ),
    PrivacySection(
      title: 'How Information Is Used',
      description:
          'Information you provide is used to respond to inquiries, maintain '
          'the website, and improve its content and functionality.',
    ),
    PrivacySection(
      title: 'Information Sharing',
      description:
          'Personal information is not sold or rented. It may be disclosed '
          'when required by law or when necessary to protect the website and '
          'its users.',
    ),
    PrivacySection(
      title: 'Third-Party Services',
      description:
          'No third-party services are used. Because no third-party services '
          'are involved, no data is collected by or shared with third parties.',
    ),
    PrivacySection(
      title: 'Warranty Disclaimer',
      description:
          'The website and its content are provided as is, without warranties '
          'of any kind. Availability, accuracy, and fitness for a particular '
          'purpose are not guaranteed.',
    ),
    PrivacySection(
      title: 'Policy Changes',
      description:
          'This policy may be updated periodically. Any changes will be shown '
          'on this page with a revised effective date.',
    ),
  ];

  /// Builds a width-constrained policy panel from [sections].
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 780),
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAF8),
          border: Border.all(color: const Color(0xFFD7DED9)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Privacy Policy and Warranty',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontFamily: 'Georgia',
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            _PolicyMetaLine(label: 'Developer', value: appDeveloper),
            _PolicyMetaLine(label: 'App Name', value: appDisplayName),
            _PolicyMetaLine(label: 'Package Name', value: appPackageName),
            _PolicyMetaLine(
              label: 'Effective Date',
              value: privacyPolicyEffectiveDate,
            ),
            const SizedBox(height: 28),
            for (final section in sections) ...[
              _PrivacySectionRow(section: section),
              const SizedBox(height: 22),
            ],
            const _ProjectsSection(),
          ],
        ),
      ),
    );
  }
}

/// Immutable content for one titled section of the privacy policy.
class PrivacySection {
  const PrivacySection({required this.title, required this.description});

  final String title;
  final String description;
}

/// One `Label: value` line in the policy's header block.
///
/// Values come from the build-stamped app identity, so the policy header
/// always names the same build the Help tab's app-data card describes.
class _PolicyMetaLine extends StatelessWidget {
  const _PolicyMetaLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: value),
          ],
        ),
        style: const TextStyle(color: Color(0xFF5F6B63), fontSize: 13),
      ),
    );
  }
}

/// Renders a single policy heading and its explanatory text.
class _PrivacySectionRow extends StatelessWidget {
  const _PrivacySectionRow({required this.section});

  final PrivacySection section;

  /// Builds the heading and body for [section].
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: const TextStyle(
            color: Color(0xFF17211B),
            fontFamily: 'Georgia',
            fontWeight: FontWeight.w600,
            fontSize: 19,
          ),
        ),
        const SizedBox(height: 8),
        Text(section.description),
      ],
    );
  }
}

/// The Projects section: apps the policy covers, read from the hosted CSV.
///
/// The table is fetched when the widget mounts rather than baked into the
/// bundle, so the list stays current without shipping a new build. While it
/// loads, and if it fails, the section still renders its heading so the policy
/// reads continuously; the failure case offers a retry instead of an empty gap.
class _ProjectsSection extends StatefulWidget {
  const _ProjectsSection();

  @override
  State<_ProjectsSection> createState() => _ProjectsSectionState();
}

class _ProjectsSectionState extends State<_ProjectsSection> {
  late Future<List<ProjectEntry>> _projects;

  @override
  void initState() {
    super.initState();
    _projects = fetchProjects();
  }

  void _retry() {
    setState(() => _projects = fetchProjects());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Projects',
          style: TextStyle(
            color: Color(0xFF17211B),
            fontFamily: 'Georgia',
            fontWeight: FontWeight.w600,
            fontSize: 19,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'This policy applies to each of the following projects, read from the '
          'published app table.',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProjectEntry>>(
          future: _projects,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Loading projects...',
                      style: TextStyle(color: Color(0xFF5F6B63)),
                    ),
                  ],
                ),
              );
            }

            if (snapshot.hasError) {
              return _ProjectsError(onRetry: _retry);
            }

            final projects = snapshot.data ?? const <ProjectEntry>[];
            if (projects.isEmpty) {
              return const Text(
                'No projects are currently listed.',
                style: TextStyle(color: Color(0xFF5F6B63)),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final project in projects) ...[
                  _ProjectCard(project: project),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// One project's label/value card, matching the policy header's styling.
class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final ProjectEntry project;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F7F4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD7E5DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            project.appName.isEmpty ? project.packageName : project.appName,
            style: const TextStyle(
              fontFamily: 'Georgia',
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: Color(0xFF0B2B20),
            ),
          ),
          const SizedBox(height: 10),
          for (final field in project.fields)
            _PolicyMetaLine(label: field.label, value: field.value),
        ],
      ),
    );
  }
}

/// Shown when the CSV cannot be loaded, with a way to try again.
class _ProjectsError extends StatelessWidget {
  const _ProjectsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'The project list could not be loaded. Check your connection and try '
          'again.',
          style: TextStyle(color: Color(0xFF8A4B2F)),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Retry'),
        ),
      ],
    );
  }
}
