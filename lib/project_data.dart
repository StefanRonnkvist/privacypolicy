import 'package:http/http.dart' as http;

const _projectDataUri = 'https://stefanronnkvist.com/appdata.csv';

/// One app record from the project directory published by the website.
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
}

/// Parses the header-based CSV used to populate the Projects section.
List<ProjectEntry> parseProjectData(String rawCsv) {
  final text = rawCsv.replaceFirst(RegExp(r'^\uFEFF'), '');
  final rows = <List<String>>[];
  var row = <String>[];
  var field = StringBuffer();
  var inQuotes = false;
  var atFieldStart = true;

  void finishField() {
    row.add(field.toString().trim());
    field = StringBuffer();
    atFieldStart = true;
  }

  void finishRow() {
    finishField();
    if (row.any((value) => value.isNotEmpty)) rows.add(row);
    row = <String>[];
  }

  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (inQuotes) {
      if (char == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(char);
      }
    } else if (char == '"' && atFieldStart) {
      inQuotes = true;
      atFieldStart = false;
    } else if (char == ',') {
      finishField();
    } else if (char == '\n' || char == '\r') {
      if (char == '\r' && i + 1 < text.length && text[i + 1] == '\n') {
        i++;
      }
      finishRow();
    } else if (char != '"') {
      field.write(char);
      atFieldStart = false;
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) finishRow();
  if (rows.length < 2) return const [];

  final headers = rows.first
      .map((value) => value.trim().toLowerCase())
      .toList();
  final developerIndex = headers.indexOf('developer');
  final appNameIndex = headers.indexOf('app_name');
  final packageNameIndex = headers.indexOf('package_name');
  final buildDateIndex = headers.indexOf('build_date');
  if ([
    developerIndex,
    appNameIndex,
    packageNameIndex,
    buildDateIndex,
  ].contains(-1)) {
    return const [];
  }

  String valueAt(List<String> values, int index) =>
      index < values.length ? values[index].trim() : '';

  return [
    for (final values in rows.skip(1))
      if (valueAt(values, appNameIndex).isNotEmpty)
        ProjectEntry(
          developer: valueAt(values, developerIndex),
          appName: valueAt(values, appNameIndex),
          packageName: valueAt(values, packageNameIndex),
          buildDate: valueAt(values, buildDateIndex),
        ),
  ];
}

/// Loads project records from StefanRonnkvist.com.
Future<List<ProjectEntry>> fetchProjects({http.Client? client}) async {
  final requestClient = client ?? http.Client();
  try {
    final response = await requestClient
        .get(Uri.parse(_projectDataUri))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Failed to load project data (HTTP ${response.statusCode}).',
        Uri.parse(_projectDataUri),
      );
    }
    return parseProjectData(response.body);
  } finally {
    if (client == null) requestClient.close();
  }
}
