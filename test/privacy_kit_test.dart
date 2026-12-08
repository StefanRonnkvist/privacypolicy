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

    test('falls back to default sections on empty input', () {
      final doc = parsePrivacyDocument('');
      expect(doc.title, 'Privacy Policy and Warranty');
      expect(doc.sections.length, privacyPolicySections.length);
      expect(doc.sections[0].title, 'Information Collection');
    });

    test('parses fallbackPrivacyText constant properly', () {
      final doc = parsePrivacyDocument(fallbackPrivacyText);
      expect(doc.title, 'Privacy Policy and Warranty');
      expect(doc.sections.length, 8);
      expect(doc.sections[0].title, 'Projects');
    });
  });

  group('fetchPrivacyDocument', () {
    test(
      'successfully fetches and parses remote document with mock client',
      () async {
        final client = MockClient((request) async {
          return http.Response(
            '<title>Custom Policy Title</title>\n'
            '<title>Projects</title><description>Custom projects intro</description>\n'
            '<title>Data Usage</title><description>Custom data usage description</description>',
            200,
            headers: {'content-type': 'text/plain; charset=utf-8'},
          );
        });

        final doc = await fetchPrivacyDocument(client: client);
        expect(doc.title, 'Custom Policy Title');
        expect(doc.sections.length, 2);
        expect(doc.sections[0].title, 'Projects');
        expect(doc.sections[0].description, 'Custom projects intro');
        expect(doc.sections[1].title, 'Data Usage');
        expect(doc.sections[1].description, 'Custom data usage description');
      },
    );

    test('falls back gracefully on network error', () async {
      final client = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      final doc = await fetchPrivacyDocument(client: client);
      expect(doc.title, 'Privacy Policy and Warranty');
      expect(doc.sections.isNotEmpty, isTrue);
    });

    test('fetches live privacy text from endpoint', () async {
      final client = http.Client();
      try {
        final doc = await fetchPrivacyDocument(client: client);
        expect(doc.title, 'Privacy Policy and Warranty');
        expect(doc.sections.any((s) => s.title == 'Projects'), isTrue);
        expect(
          doc.sections.any((s) => s.title == 'Information Collection'),
          isTrue,
        );
      } finally {
        client.close();
      }
    });
  });

  group('PrivacyTab widget', () {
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
  });

  group('PrivacyKit entry points', () {
    test('PrivacyKit exposes screen, policyTab, and helpTab', () {
      expect(PrivacyKit.screen(), isA<Widget>());
      expect(PrivacyKit.policyTab(), isA<Widget>());
      expect(PrivacyKit.helpTab(), isA<Widget>());
    });

    test('PrivacyKit.fetchDocument delegates correctly', () async {
      final doc = await PrivacyKit.fetchDocument();
      expect(doc.title, isNotEmpty);
      expect(doc.sections, isNotEmpty);
    });

    test('PrivacyKit.fetchProjectList delegates correctly', () async {
      final projects = await PrivacyKit.fetchProjectList();
      expect(projects, isNotEmpty);
      expect(projects.first.appName, isNotEmpty);
    });
  });
}
