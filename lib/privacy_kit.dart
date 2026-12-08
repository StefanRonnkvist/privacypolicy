// =============================================================================
// Privacy Policy — portable module
// =============================================================================
//
// This single file holds everything the privacy policy feature needs: the
// build-stamped app identity, the startup app-data report, the hosted CSV
// project table, the hosted privacy policy text, and the Policy and Help
// screens. Drop it into another Flutter app and wire up the entry points at
// the bottom of this file.
//
// REQUIREMENTS
//   pubspec.yaml dependencies:
//     flutter:
//       sdk: flutter
//     http: ^1.6.0
//
//   Optional build-time defines (all have working defaults):
//     --dart-define=BUILD_DATE=MM/DD/YYYY
//     --dart-define=APP_NAME=My App
//     --dart-define=PACKAGE_NAME=com.example.myapp
//     --dart-define=DEVELOPER=Your Name
//     --dart-define=PRIVACY_TEXT_URL=https://...
//
// TO PORT
//   1. Copy this file into the target app's lib/ folder.
//   2. Add `http` to the target app's pubspec.yaml.
//   3. Call `PrivacyKit.reportAppData()` in main(), before runApp().
//   4. Show `PrivacyKit.screen()` as a route, or embed `PrivacyKit.policyTab()`
//      and `PrivacyKit.helpTab()` inside an existing navigation shell.
//
// NOTE ON THE UI IMPORT
//   The screens below import `package:material_ui/material_ui.dart` to match
//   this project. A stock Flutter app should change that one import to
//   `package:flutter/material.dart` — every widget used here exists in both.
// =============================================================================

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

// =============================================================================
// 1. Build date
// =============================================================================

/// The date the policy was published, supplied at build time via
/// `--dart-define=BUILD_DATE=MM/DD/YYYY`.
const privacyPolicyBuildDate = String.fromEnvironment('BUILD_DATE');

/// Formats the policy effective date as `MM/DD/YYYY`, matching the hosted site.
///
/// Returns [privacyPolicyBuildDate] when it already has that shape; otherwise
/// falls back to the current local date so a plain `flutter run` without the
/// define still shows a sensible value.
String get privacyPolicyEffectiveDate {
  if (_preferredDatePattern.hasMatch(privacyPolicyBuildDate)) {
    return privacyPolicyBuildDate;
  }
  final now = DateTime.now();
  return '${_twoDigits(now.month)}/${_twoDigits(now.day)}/${now.year}';
}

/// Zero-pads [value] to two digits for the month and day fields.
String _twoDigits(int value) => value.toString().padLeft(2, '0');

final _preferredDatePattern = RegExp(r'^\d{2}/\d{2}/\d{4}$');

// =============================================================================
// 2. App identity
// =============================================================================

/// The installed app's own identity, shown on the Help tab.
const appDisplayName = String.fromEnvironment(
  'APP_NAME',
  defaultValue: 'Privacy Policy',
);

/// The package name the app is installed under.
const appPackageName = String.fromEnvironment(
  'PACKAGE_NAME',
  defaultValue: 'com.stefanronnkvist.privacypolicy',
);

/// The developer credited in the app's own data.
const appDeveloper = String.fromEnvironment(
  'DEVELOPER',
  defaultValue: 'Stefan Ronnkvist',
);

/// The date this build was produced, shared with the policy's effective date.
String get appBuildDate => privacyPolicyEffectiveDate;

// =============================================================================
// 3. Startup report
// =============================================================================

/// Where the app reports its own identity.
const appDataEndpoint = 'https://stefanronnkvist.com/appdata.php';

/// Sends this build's app data to [appDataEndpoint].
///
/// The field names are the ones `appdata.php` accepts (`developer`, `appName`,
/// `packageName`, `buildDate`); it rejects the request when the first three are
/// missing. Reporting is best-effort: a failure (offline, server down, web CORS)
/// must never block the app, so errors are swallowed and reported only through
/// the returned bool.
Future<bool> postAppData({http.Client? client}) async {
  final payload = <String, String>{
    'developer': appDeveloper,
    'appName': appDisplayName,
    'packageName': appPackageName,
    'buildDate': privacyPolicyEffectiveDate,
  };

  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .post(Uri.parse(appDataEndpoint), body: payload)
        .timeout(const Duration(seconds: 10));
    return response.statusCode >= 200 && response.statusCode < 300;
  } catch (_) {
    return false;
  } finally {
    // Only close a client this function created; a caller-supplied one is
    // theirs to dispose.
    if (client == null) httpClient.close();
  }
}

// =============================================================================
// 4. Privacy policy text (hosted single-point update)
// =============================================================================

/// The hosted privacy policy text file, enabling single-point updates across
/// all applications using PrivacyKit.
const privacyTextUrl = String.fromEnvironment(
  'PRIVACY_TEXT_URL',
  defaultValue: 'https://stefanronnkvist.com/privacy%20text.txt',
);

/// Bundled fallback privacy policy text used when network fetch fails (offline,
/// network error, or browser CORS on Web).
const fallbackPrivacyText = '''<title>Privacy Policy and Warranty</title>
<title>Projects</title><description>
This policy applies to each of the following projects, read from the published app</description> 
<title>Information Collection</title><description>
This website may collect information that you provide directly, such as your name, email address, and the contents of messages you send through a contact form.</description>
<title>Data Storage</title><description>
All storage is local to your device. Nothing is stored remotely, and no data is uploaded to a server or any cloud service.</description>
<title>How Information Is Used</title><description>
Information you provide is used to respond to inquiries, maintain the website, and improve its content and functionality.</description>
<title>Information Sharing</title><description>
Personal information is not sold or rented. It may be disclosed when required by law or when necessary to protect the website and its users.</description>
<title>Third-Party Services</title><description>
No third-party services are used. Because no third-party services are involved, no data is collected by or shared with third parties.</description>
<title>Warranty Disclaimer</title><description>
The website and its content are provided as is, without warranties of any kind. Availability, accuracy, and fitness for a particular purpose are not guaranteed.</description>
<title>Policy Changes</title><description>
This policy may be updated periodically. Any changes will be shown on this page with a revised effective date.</description>
''';

/// Resolves a URL string that may contain unencoded spaces or shorthand domains.
Uri _resolveUrl(String url) {
  var resolved = url.trim();
  if (resolved.startsWith('https://stefanronnkvist/') ||
      resolved.startsWith('https://stefanronnkvist ')) {
    resolved = resolved.replaceFirst(
      'https://stefanronnkvist',
      'https://stefanronnkvist.com',
    );
  }
  return Uri.parse(resolved.replaceAll(' ', '%20'));
}

/// A parsed privacy policy document with a title and list of sections.
class PrivacyDocument {
  const PrivacyDocument({
    required this.title,
    required this.sections,
  });

  /// The document's main title, e.g. "Privacy Policy and Warranty".
  final String title;

  /// The document's sections.
  final List<PrivacySection> sections;
}

/// Parses the tagged text format from [privacyTextUrl] into a [PrivacyDocument].
PrivacyDocument parsePrivacyDocument(String rawText) {
  final text = rawText.replaceFirst(RegExp(r'^\uFEFF'), '');
  final sectionRegex = RegExp(
    r'<title>(.*?)</title>(?:\s*<description>(.*?)</description>)?',
    caseSensitive: false,
    dotAll: true,
  );
  final matches = sectionRegex.allMatches(text).toList();
  if (matches.isEmpty) {
    return const PrivacyDocument(
      title: 'Privacy Policy and Warranty',
      sections: privacyPolicySections,
    );
  }

  String docTitle = 'Privacy Policy and Warranty';
  int startIndex = 0;

  final firstTitle = matches[0].group(1)?.trim() ?? '';
  final firstDesc = matches[0].group(2)?.trim() ?? '';

  if (firstDesc.isEmpty && firstTitle.isNotEmpty) {
    docTitle = firstTitle;
    startIndex = 1;
  }

  final sections = <PrivacySection>[];
  for (var i = startIndex; i < matches.length; i++) {
    final title = matches[i].group(1)?.trim() ?? '';
    final desc = matches[i].group(2)?.trim() ?? '';
    if (title.isNotEmpty || desc.isNotEmpty) {
      sections.add(PrivacySection(title: title, description: desc));
    }
  }

  if (sections.isEmpty) {
    return PrivacyDocument(title: docTitle, sections: privacyPolicySections);
  }

  return PrivacyDocument(title: docTitle, sections: sections);
}

/// Downloads and parses [privacyTextUrl].
///
/// Falls back to local asset data or embedded policy text if the network
/// request fails (such as when the device is offline or when the browser
/// enforces CORS restrictions on the web target).
Future<PrivacyDocument> fetchPrivacyDocument({http.Client? client}) async {
  final text = await _fetchTextResource(
    primaryUri: _resolveUrl(privacyTextUrl),
    relativeWebPath: 'privacy%20text.txt',
    assetPath: 'assets/privacy_text.txt',
    inMemoryFallback: fallbackPrivacyText,
    client: client,
  );
  return parsePrivacyDocument(text);
}

/// Fetches a text resource from a remote URL with web relative, bundled asset,
/// and in-memory fallbacks.
Future<String> _fetchTextResource({
  required Uri primaryUri,
  required String relativeWebPath,
  required String assetPath,
  required String inMemoryFallback,
  http.Client? client,
}) async {
  // 1. Attempt live network fetch first.
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .get(primaryUri)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
      final text = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (text.trim().isNotEmpty) return text;
    }
  } catch (_) {
    // Network fetch failed (offline, timeout, or Web CORS). Proceed to fallbacks.
  } finally {
    if (client == null) httpClient.close();
  }

  // 2. On Web, try same-origin relative fetch.
  if (kIsWeb) {
    final webClient = client ?? http.Client();
    try {
      final relativeUri = Uri.base.resolve(relativeWebPath);
      final response = await webClient
          .get(relativeUri)
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final text = utf8.decode(response.bodyBytes, allowMalformed: true);
        if (text.trim().isNotEmpty) return text;
      }
    } catch (_) {
      // Relative fetch failed or not on web server; proceed to asset fallback.
    } finally {
      if (client == null) webClient.close();
    }
  }

  // 3. Attempt to load from bundled assets.
  try {
    final assetData = await rootBundle
        .loadString(assetPath)
        .timeout(const Duration(seconds: 2));
    if (assetData.trim().isNotEmpty) return assetData;
  } catch (_) {
    // Asset missing, unreadable, or timed out; proceed to embedded fallback.
  }

  // 4. In-memory embedded fallback guarantees offline display on every platform.
  return inMemoryFallback;
}

// =============================================================================
// 5. Project table (hosted CSV)
// =============================================================================

/// The hosted table of apps this policy covers, published as CSV.
const projectsCsvUrl = 'https://stefanronnkvist.com/appdata.csv';

/// Bundled fallback project data used when network fetch fails (offline,
/// network error, or browser CORS on Web).
const fallbackProjectsCsv = '''developer,app_name,package_name,build_date
"Stefan Ronnkvist",stefan_homepage,com.stefanronnkvist.stefanronnkvist,12/08/2026
"Stefan Ronnkvist","Privacy Policy",com.stefanronnkvist.privacypolicy,12/08/2026
"Stefan Ronnkvist",grammarstudy,com.stefanronnkvist.paid.grammarstudy,12/08/2026
"Stefan Ronnkvist","Math Simple",com.stefanronnkvist.paid.mathsimple,12/08/2026
"Stefan Ronnkvist",numberpick,com.stefanronnkvist.paid.numberpick,12/08/2026
"Stefan Ronnkvist",airlineinvestor,com.stefanronnkvist.paid.airlineinvestor,12/08/2026
"Stefan Ronnkvist",playpoker,com.stefanronnkvist.paid.playpoker,12/08/2026
"Stefan Ronnkvist","Square Number",com.stefanronnkvist.paid.squarenumber,12/08/2026
"Stefan Ronnkvist",shufflemaster,com.stefanronnkvist.paid.shufflemaster,12/08/2026
"Stefan Ronnkvist",maintenancemanager,com.stefanronnkvist.maintenancemanager,12/08/2026
"Stefan Ronnkvist",imageresize,com.stefanronnkvist.imageresizer,12/08/2026
''';

/// One row of [projectsCsvUrl]: an app the policy applies to.
class ProjectEntry {
  const ProjectEntry({
    required this.developer,
    required this.appName,
    required this.packageName,
    required this.buildDate,
  });

  final String developer;
  final String appName;
  final String packageName;
  final String buildDate;

  /// The `label: value` pairs shown in a project card, in display order.
  List<({String label, String value})> get fields => [
    (label: 'Developer', value: developer),
    (label: 'App Name', value: appName),
    (label: 'Package Name', value: packageName),
    (label: 'Build Date', value: buildDate),
  ];
}

/// Downloads and parses [projectsCsvUrl].
///
/// Falls back to local asset data or embedded project definitions if the network
/// request fails (such as when the device is offline or when the browser
/// enforces CORS restrictions on the web target).
Future<List<ProjectEntry>> fetchProjects({http.Client? client}) async {
  final text = await _fetchTextResource(
    primaryUri: Uri.parse(projectsCsvUrl),
    relativeWebPath: 'appdata.csv',
    assetPath: 'assets/appdata.csv',
    inMemoryFallback: fallbackProjectsCsv,
    client: client,
  );
  return parseProjectsCsvString(text);
}

/// Parses CSV [text] into [ProjectEntry] rows.
///
/// Columns are located by header name (`developer`, `app_name`, `package_name`,
/// `build_date`) so a reordered export still works. Unknown columns are ignored.
List<ProjectEntry> parseProjectsCsvString(String text) {
  final rows = parseCsv(
    text,
  ).where((row) => row.any((c) => c.trim().isNotEmpty));
  if (rows.isEmpty) return const [];

  final header = rows.first.map((c) => c.trim().toLowerCase()).toList();
  int column(String name, int fallback) {
    final index = header.indexOf(name);
    return index >= 0 ? index : fallback;
  }

  final developerAt = column('developer', 0);
  final appNameAt = column('app_name', 1);
  final packageAt = column('package_name', 2);
  final buildDateAt = column('build_date', 3);

  String cell(List<String> row, int index) =>
      index < row.length ? row[index].trim() : '';

  return [
    for (final row in rows.skip(1))
      ProjectEntry(
        developer: cell(row, developerAt),
        appName: cell(row, appNameAt),
        packageName: cell(row, packageAt),
        buildDate: cell(row, buildDateAt),
      ),
  ];
}

/// Parses CSV [bytes] into [ProjectEntry] rows.
List<ProjectEntry> parseProjectsCsv(List<int> bytes) {
  final text = utf8.decode(bytes, allowMalformed: true);
  return parseProjectsCsvString(text);
}

/// Splits [csv] into rows of fields, honouring quoted fields.
///
/// A quoted field may contain commas, newlines, and `""` for a literal quote,
/// which is how the hosted export escapes a value.
List<List<String>> parseCsv(String csv) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < csv.length; i++) {
    final char = csv[i];

    if (inQuotes) {
      if (char == '"') {
        // A doubled quote inside a quoted field is one literal quote.
        if (i + 1 < csv.length && csv[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(char);
      }
      continue;
    }

    switch (char) {
      case '"':
        inQuotes = true;
      case ',':
        row.add(field.toString());
        field.clear();
      case '\r':
        // Ignore; the following \n ends the row.
        break;
      case '\n':
        row.add(field.toString());
        field.clear();
        rows.add(row);
        row = <String>[];
      default:
        field.write(char);
    }
  }

  // Flush the final field/row when the file does not end with a newline.
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }

  return rows;
}

// =============================================================================
// 6. Policy content
// =============================================================================

/// Immutable content for one titled section of the privacy policy.
class PrivacySection {
  const PrivacySection({required this.title, required this.description});

  final String title;
  final String description;
}

/// The policy body, in display order.
const privacyPolicySections = <PrivacySection>[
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

// =============================================================================
// 7. Help content
// =============================================================================

/// The Help tab's guidance sections.
const privacyHelpSections = <({IconData icon, String title, String body})>[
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
    icon: Icons.sync_outlined,
    title: 'Single-point updates',
    body:
        'Policy text is dynamically synchronized from a central source '
        '(stefanronnkvist.com/privacy text.txt). When updates are published, '
        'all apps display the latest text automatically without needing a new release.',
  ),
  (
    icon: Icons.update_outlined,
    title: 'Effective date',
    body:
        'The policy effective date is stamped when this version of the app is '
        'built, matching the copy published at privacy.stefanronnkvist.com. '
        'A newer app build may carry a revised date and revised policy text.',
  ),
  (
    icon: Icons.lock_outline,
    title: 'Access',
    body:
        'No account or sign-in is required. The policy and help text are '
        'bundled with the installed app and work offline.',
  ),
];

// =============================================================================
// 8. Policy tab
// =============================================================================

/// Returns true if [title] names the projects section.
bool _isProjectsSection(String title) {
  final lower = title.toLowerCase().trim();
  return lower == 'projects' ||
      lower == 'covered projects' ||
      lower == 'apps covered' ||
      lower == 'project list';
}

/// Displays the complete privacy policy, fetched from [privacyTextUrl] to allow
/// single-point updates across all apps, with offline fallback.
class PrivacyTab extends StatefulWidget {
  const PrivacyTab({super.key, this.documentFuture});

  final Future<PrivacyDocument>? documentFuture;

  @override
  State<PrivacyTab> createState() => _PrivacyTabState();
}

class _PrivacyTabState extends State<PrivacyTab> {
  late Future<PrivacyDocument> _documentFuture;

  @override
  void initState() {
    super.initState();
    _documentFuture = widget.documentFuture ?? fetchPrivacyDocument();
  }

  @override
  void didUpdateWidget(PrivacyTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.documentFuture != oldWidget.documentFuture &&
        widget.documentFuture != null) {
      _documentFuture = widget.documentFuture!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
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
            initialData: parsePrivacyDocument(fallbackPrivacyText),
            builder: (context, snapshot) {
              final doc =
                  snapshot.data ?? parsePrivacyDocument(fallbackPrivacyText);
              final sections = doc.sections;
              final hasProjectsSection = sections.any(
                (s) => _isProjectsSection(s.title),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doc.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontFamily: 'Georgia',
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 28),
                  for (final section in sections) ...[
                    if (_isProjectsSection(section.title)) ...[
                      _ProjectsSection(
                        title: section.title,
                        description: section.description,
                      ),
                      const SizedBox(height: 22),
                    ] else ...[
                      _PrivacySectionRow(section: section),
                      const SizedBox(height: 22),
                    ],
                  ],
                  if (!hasProjectsSection) ...[
                    const _ProjectsSection(),
                    const SizedBox(height: 22),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// One `Label: value` line in the project cards.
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
      ],
    );
  }
}

// =============================================================================
// 9. Projects section
// =============================================================================

/// The Projects section: apps the policy covers, read from the hosted CSV.
///
/// The table is fetched when the widget mounts rather than baked into the
/// bundle, so the list stays current without shipping a new build. While it
/// loads, and if it fails, the section still renders its heading so the policy
/// reads continuously; the failure case offers a retry instead of an empty gap.
class _ProjectsSection extends StatefulWidget {
  const _ProjectsSection({
    this.title = 'Projects',
    this.description =
        'This policy applies to each of the following projects, read from the published app table.',
  });

  final String title;
  final String description;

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
        Text(
          widget.title,
          style: const TextStyle(
            color: Color(0xFF17211B),
            fontFamily: 'Georgia',
            fontWeight: FontWeight.w600,
            fontSize: 19,
          ),
        ),
        if (widget.description.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(widget.description),
        ],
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

// =============================================================================
// 10. Help tab
// =============================================================================

/// Explains the app's purpose and how to read the included policy.
class HelpTab extends StatelessWidget {
  const HelpTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: Center(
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
              const SizedBox(height: 20),
              const _AppDataCard(),
              const SizedBox(height: 28),
              for (final section in privacyHelpSections) ...[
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
      ),
    );
  }
}

/// The app's own identity, showing key build parameters.
class _AppDataCard extends StatelessWidget {
  const _AppDataCard();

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
          const Text(
            appDisplayName,
            style: TextStyle(
              fontFamily: 'Georgia',
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: Color(0xFF0B2B20),
            ),
          ),
          const SizedBox(height: 10),
          const _AppDataRow(label: 'Developer', value: appDeveloper),
          const _AppDataRow(label: 'Package Name', value: appPackageName),
          _AppDataRow(label: 'Build Date', value: appBuildDate),
        ],
      ),
    );
  }
}

/// One label/value pair inside the app-data card.
class _AppDataRow extends StatelessWidget {
  const _AppDataRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF5F6B63),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                color: Color(0xFF0B2B20),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders a single help section with an icon, title, and body.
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

// =============================================================================
// 11. Entry points
// =============================================================================

/// The entry points a host app needs to wire this module up.
///
/// Keeping them in one place means a port only has to look at this class
/// instead of tracing imports across several files.
abstract final class PrivacyKit {
  /// Posts this build's app data. Call from `main()` before `runApp`; the
  /// returned future is intentionally not awaited so startup never waits on it.
  static Future<bool> reportAppData() => postAppData();

  /// Fetches the privacy policy document from [privacyTextUrl] (with fallbacks).
  static Future<PrivacyDocument> fetchDocument({http.Client? client}) =>
      fetchPrivacyDocument(client: client);

  /// Downloads and parses the covered projects list from [projectsCsvUrl].
  static Future<List<ProjectEntry>> fetchProjectList({http.Client? client}) =>
      fetchProjects(client: client);

  /// The Policy and Help screens as a self-contained two-tab scaffold.
  static Widget screen() => const _PrivacyHomeScreen();

  /// The policy document alone, for embedding in an existing navigation shell.
  static Widget policyTab() => const PrivacyTab();

  /// The help content alone, for embedding in an existing navigation shell.
  static Widget helpTab() => const HelpTab();
}

/// Two-tab scaffold used by [PrivacyKit.screen].
class _PrivacyHomeScreen extends StatefulWidget {
  const _PrivacyHomeScreen();

  @override
  State<_PrivacyHomeScreen> createState() => _PrivacyHomeScreenState();
}

class _PrivacyHomeScreenState extends State<_PrivacyHomeScreen> {
  int _selectedIndex = 0;

  static const _ink = Color(0xFF07110E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedIndex == 0 ? 'Privacy Policy' : 'Help'),
        backgroundColor: const Color(0xFFF8FAF8),
        foregroundColor: _ink,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: const [
            SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: PrivacyTab(),
            ),
            SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: HelpTab(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.policy_outlined),
            selectedIcon: Icon(Icons.policy),
            label: 'Policy',
          ),
          NavigationDestination(
            icon: Icon(Icons.help_outline),
            selectedIcon: Icon(Icons.help),
            label: 'Help',
          ),
        ],
      ),
    );
  }
}
