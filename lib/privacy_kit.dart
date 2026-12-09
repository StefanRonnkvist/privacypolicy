// Displays the privacy policy fetched from StefanRonnkvist.com.

import 'package:material_ui/material_ui.dart';
import 'package:privacypolicy/help_tab.dart';
import 'package:privacypolicy/privacy_document.dart';
import 'package:privacypolicy/project_data.dart';

export 'package:privacypolicy/privacy_document.dart'
    show
        PrivacyDocument,
        PrivacySection,
        fetchPrivacyDocument,
        parsePrivacyDocument;
export 'package:privacypolicy/project_data.dart'
    show ProjectEntry, fetchProjects, parseProjectData;
export 'package:privacypolicy/help_tab.dart' show HelpTab;

class PrivacyTab extends StatefulWidget {
  const PrivacyTab({super.key, this.documentFuture, this.projectFuture});

  /// Optional document override used by widget tests.
  final Future<PrivacyDocument>? documentFuture;

  /// Optional project data override used by widget tests.
  final Future<List<ProjectEntry>>? projectFuture;

  @override
  State<PrivacyTab> createState() => _PrivacyTabState();
}

class _PrivacyTabState extends State<PrivacyTab> {
  late Future<PrivacyDocument> _documentFuture;
  late Future<List<ProjectEntry>> _projectFuture;

  @override
  void initState() {
    super.initState();
    _documentFuture = widget.documentFuture ?? fetchPrivacyDocument();
    _projectFuture = widget.projectFuture ?? fetchProjects();
  }

  @override
  void didUpdateWidget(PrivacyTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.documentFuture != oldWidget.documentFuture) {
      _documentFuture = widget.documentFuture ?? fetchPrivacyDocument();
    }
    if (widget.projectFuture != oldWidget.projectFuture) {
      _projectFuture = widget.projectFuture ?? fetchProjects();
    }
  }

  void _retry() {
    setState(() => _documentFuture = fetchPrivacyDocument());
  }

  void _retryProjects() {
    setState(() => _projectFuture = fetchProjects());
  }

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 780),
            padding: const EdgeInsets.all(36),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAF8),
              border: Border.all(color: const Color(0xFFD7DED9)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: FutureBuilder<PrivacyDocument>(
              future: _documentFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return _LoadError(onRetry: _retry);
                }

                final document = snapshot.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontFamily: 'Georgia',
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                    ),
                    const SizedBox(height: 28),
                    for (final section in document.sections) ...[
                      _PrivacySectionRow(
                        section: section,
                        projectsFuture:
                            section.title.toLowerCase() == 'projects'
                            ? _projectFuture
                            : null,
                        onProjectsRetry: _retryProjects,
                      ),
                      const SizedBox(height: 22),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PrivacySectionRow extends StatelessWidget {
  const _PrivacySectionRow({
    required this.section,
    this.projectsFuture,
    this.onProjectsRetry,
  });

  final PrivacySection section;
  final Future<List<ProjectEntry>>? projectsFuture;
  final VoidCallback? onProjectsRetry;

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
        if (section.description.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(section.description),
        ],
        if (projectsFuture != null) ...[
          const SizedBox(height: 14),
          FutureBuilder<List<ProjectEntry>>(
            future: projectsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final projects = snapshot.data;
              if (snapshot.hasError || projects == null || projects.isEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Project data (appdata.csv) is missing, empty, or could not be loaded.',
                      style: TextStyle(color: Color(0xFF8A4B2F)),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: onProjectsRetry,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Retry'),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  for (final project in projects) ...[
                    _ProjectCard(project: project),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final ProjectEntry project;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              project.appName,
              style: const TextStyle(
                color: Color(0xFF17211B),
                fontWeight: FontWeight.w600,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 8),
            Text('Developer: ${project.developer}'),
            Text('Package: ${project.packageName}'),
            Text('Build date: ${project.buildDate}'),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'The privacy policy could not be loaded.',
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

/// Entry point for the app's privacy policy display.
abstract final class PrivacyKit {
  static Widget screen({
    Future<PrivacyDocument>? documentFuture,
    Future<List<ProjectEntry>>? projectFuture,
  }) => _PrivacyHomeScreen(
    documentFuture: documentFuture,
    projectFuture: projectFuture,
  );

  static Widget policyTab() => const PrivacyTab();

  static Widget helpTab() => const HelpTab();
}

class _PrivacyHomeScreen extends StatelessWidget {
  const _PrivacyHomeScreen({this.documentFuture, this.projectFuture});

  final Future<PrivacyDocument>? documentFuture;
  final Future<List<ProjectEntry>>? projectFuture;

  static const _ink = Color(0xFF07110E);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Privacy Policy'),
          backgroundColor: const Color(0xFFF8FAF8),
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.policy_outlined), text: 'Policy'),
              Tab(icon: Icon(Icons.help_outline), text: 'Help'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              PrivacyTab(
                documentFuture: documentFuture,
                projectFuture: projectFuture,
              ),
              const HelpTab(),
            ],
          ),
        ),
      ),
    );
  }
}
