import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

const _privacyDocumentUri =
    'https://stefanronnkvist.com/privacy_text.txt';

/// One titled section of the privacy policy.
class PrivacySection {
  const PrivacySection({required this.title, required this.description});

  final String title;
  final String description;
}

/// A parsed privacy policy document with a title and list of sections.
class PrivacyDocument {
  const PrivacyDocument({required this.title, required this.sections});

  final String title;
  final List<PrivacySection> sections;
}

/// Parses the tagged policy text returned by the website.
PrivacyDocument parsePrivacyDocument(String rawText) {
  final text = rawText.replaceFirst(RegExp(r'^\uFEFF'), '');
  final matches = RegExp(
    r'<title>(.*?)</title>(?:\s*<description>(.*?)</description>)?',
    caseSensitive: false,
    dotAll: true,
  ).allMatches(text).toList();

  if (matches.isEmpty) {
    throw const FormatException('Privacy policy data is invalid or empty.');
  }

  var title = 'Privacy Policy and Warranty';
  var startIndex = 0;
  final firstTitle = matches.first.group(1)?.trim() ?? '';
  final firstDescription = matches.first.group(2)?.trim() ?? '';
  if (firstDescription.isEmpty && firstTitle.isNotEmpty) {
    title = firstTitle;
    startIndex = 1;
  }

  final sections = <PrivacySection>[];
  for (var i = startIndex; i < matches.length; i++) {
    final sectionTitle = matches[i].group(1)?.trim() ?? '';
    final description = matches[i].group(2)?.trim() ?? '';
    if (sectionTitle.isNotEmpty || description.isNotEmpty) {
      sections.add(
        PrivacySection(title: sectionTitle, description: description),
      );
    }
  }

  if (sections.isEmpty) {
    throw const FormatException('Privacy policy data is invalid or empty.');
  }
  return PrivacyDocument(title: title, sections: sections);
}

/// Loads the policy from StefanRonnkvist.com, falling back to the bundled copy.
Future<PrivacyDocument> fetchPrivacyDocument({http.Client? client}) async {
  final requestClient = client ?? http.Client();
  try {
    try {
      final response = await requestClient
          .get(Uri.parse(_privacyDocumentUri))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw http.ClientException(
          'Failed to load privacy policy (HTTP ${response.statusCode}).',
          Uri.parse(_privacyDocumentUri),
        );
      }
      return parsePrivacyDocument(response.body);
    } catch (_) {
      final bundledText = await rootBundle.loadString(
        'assets/privacy_text.txt',
      );
      return parsePrivacyDocument(bundledText);
    }
  } finally {
    if (client == null) requestClient.close();
  }
}
