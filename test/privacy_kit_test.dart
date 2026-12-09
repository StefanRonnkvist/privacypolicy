import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:privacypolicy/privacy_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PrivacyDocument parser', () {
    test('parses raw privacy text with title and descriptions correctly', () {
      const raw = '''\uFEFF<title>Privacy Policy and Warranty</title>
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

      final doc = parsePrivacyDocument(raw);
      expect(doc.title, 'Privacy Policy and Warranty');
      expect(doc.sections.length, 8);
      expect(doc.sections[0].title, 'Projects');
      expect(
        doc.sections[0].description,
        'This policy applies to each of the following projects, read from the published app',
      );
      expect(doc.sections[1].title, 'Information Collection');
      expect(doc.sections[7].title, 'Policy Changes');
    });

    test('rejects empty input instead of supplying fallback sections', () {
      expect(() => parsePrivacyDocument(''), throwsFormatException);
    });
  });

  group('project data parser', () {
    test('parses project rows from header-based CSV', () {
      final projects = parseProjectData(
        'developer,app_name,package_name,build_date\n'
        '"Stefan Ronnkvist","Privacy Policy",com.example.policy,12/08/2026\n',
      );

      expect(projects, hasLength(1));
      expect(projects.single.developer, 'Stefan Ronnkvist');
      expect(projects.single.appName, 'Privacy Policy');
      expect(projects.single.packageName, 'com.example.policy');
      expect(projects.single.buildDate, '12/08/2026');
    });

    test('returns no projects for empty or header-only data', () {
      expect(parseProjectData(''), isEmpty);
      expect(
        parseProjectData('developer,app_name,package_name,build_date\n'),
        isEmpty,
      );
    });

    test('parses BOM-prefixed and quoted commas safely', () {
      final projects = parseProjectData(
        '\uFEFFdeveloper,app_name,package_name,build_date\n'
        '"Stefan, Jr.","Policy, Viewer",com.example.policy,2026-12-08',
      );

      expect(projects.single.developer, 'Stefan, Jr.');
      expect(projects.single.appName, 'Policy, Viewer');
    });
  });

  group('remote data fetchers', () {
    test('loads and parses policy text from the website', () async {
      final client = MockClient((request) async {
        expect(
          request.url,
          Uri.parse('https://stefanronnkvist.com/privacy_text.txt'),
        );
        return http.Response(
          '<title>Test Policy</title><title>Projects</title>'
          '<description>Project information</description>',
          200,
        );
      });

      final document = await fetchPrivacyDocument(client: client);
      expect(document.title, 'Test Policy');
      expect(document.sections.single.title, 'Projects');
    });

    test('falls back to bundled policy when the website request fails', () async {
      final client = MockClient((_) async => http.Response('not found', 404));

      final document = await fetchPrivacyDocument(client: client);
      expect(document.title, 'Privacy Policy and Warranty');
      expect(document.sections, isNotEmpty);
    });

    test('loads and parses project CSV from the website', () async {
      final client = MockClient((request) async {
        expect(
          request.url,
          Uri.parse('https://stefanronnkvist.com/appdata.csv'),
        );
        return http.Response(
          'developer,app_name,package_name,build_date\n'
          'Stefan,Policy,com.example.policy,2026-12-09',
          200,
        );
      });

      final projects = await fetchProjects(client: client);
      expect(projects.single.appName, 'Policy');
    });
  });

  group('PrivacyTab widget', () {
    testWidgets('renders project cards from the project future', (
      tester,
    ) async {
      const mockDoc = PrivacyDocument(
        title: 'Mock Policy',
        sections: [
          PrivacySection(title: 'Projects', description: 'Project list'),
        ],
      );
      const project = ProjectEntry(
        developer: 'Test Developer',
        appName: 'Test App',
        packageName: 'com.example.test',
        buildDate: '12/08/2026',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PrivacyTab(
                documentFuture: Future.value(mockDoc),
                projectFuture: Future.value(const [project]),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Test App'), findsOneWidget);
      expect(find.text('Developer: Test Developer'), findsOneWidget);
      expect(find.text('Package: com.example.test'), findsOneWidget);
      expect(find.text('Build date: 12/08/2026'), findsOneWidget);
    });

    testWidgets('indicates when project data is empty', (tester) async {
      const mockDoc = PrivacyDocument(
        title: 'Mock Policy',
        sections: [PrivacySection(title: 'Projects', description: '')],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrivacyTab(
              documentFuture: Future.value(mockDoc),
              projectFuture: Future.value(const []),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Project data (appdata.csv) is missing, empty, or could not be loaded.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders document title and sections from future', (
      tester,
    ) async {
      const mockDoc = PrivacyDocument(
        title: 'Mock Privacy Policy Title',
        sections: [
          PrivacySection(
            title: 'Projects',
            description: 'Mock projects description',
          ),
          PrivacySection(
            title: 'Mock Section',
            description: 'Mock section body',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PrivacyTab(
                documentFuture: Future.value(mockDoc),
                projectFuture: Future.value(const []),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Mock Privacy Policy Title'), findsOneWidget);
      expect(find.text('Projects'), findsOneWidget);
      expect(find.text('Mock projects description'), findsOneWidget);
      expect(find.text('Mock Section'), findsOneWidget);
      expect(find.text('Mock section body'), findsOneWidget);
    });

    testWidgets('shows a load error when the document future fails', (
      tester,
    ) async {
      final documentCompleter = Completer<PrivacyDocument>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrivacyTab(
              documentFuture: documentCompleter.future,
              projectFuture: Future.value(const []),
            ),
          ),
        ),
      );
      documentCompleter.completeError(StateError('network error'));
      await tester.pumpAndSettle();

      expect(
        find.text('The privacy policy could not be loaded.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('HelpTab widget', () {
    testWidgets('shows practical help and troubleshooting', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: HelpTab())),
      );

      expect(find.text('Help'), findsOneWidget);
      expect(find.text('Using the app'), findsOneWidget);
      expect(find.text('Projects list'), findsOneWidget);
      expect(find.text('Internet access'), findsOneWidget);
      expect(find.text('About this app'), findsOneWidget);
    });
  });

  group('PrivacyKit entry points', () {
    test('PrivacyKit exposes screen, policyTab, and helpTab', () {
      expect(PrivacyKit.screen(), isA<Widget>());
      expect(PrivacyKit.policyTab(), isA<Widget>());
      expect(PrivacyKit.helpTab(), isA<Widget>());
    });

    testWidgets('screen has Policy and Help tabs', (tester) async {
      const mockDoc = PrivacyDocument(
        title: 'Mock Policy',
        sections: [PrivacySection(title: 'Projects', description: '')],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: PrivacyKit.screen(
            documentFuture: Future.value(mockDoc),
            projectFuture: Future.value(const []),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Policy'), findsOneWidget);
      expect(find.text('Help'), findsOneWidget);
      await tester.tap(find.text('Help').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Using the app'), findsOneWidget);
    });
  });
}
