import 'dart:convert';

import 'package:http/http.dart' as http;

/// The hosted table of apps this policy covers, published as CSV.
const projectsCsvUrl = 'https://stefanronnkvist.com/appdata.csv';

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
/// Throws on a non-200 response, a timeout, or a body without the expected
/// columns, so the caller can show one clear failure message instead of a
/// half-populated table.
Future<List<ProjectEntry>> fetchProjects({http.Client? client}) async {
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .get(Uri.parse(projectsCsvUrl))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('appdata.csv returned HTTP ${response.statusCode}');
    }

    // The endpoint declares text/csv; decode as UTF-8 regardless of what the
    // header claims so non-ASCII developer names survive.
    return parseProjectsCsv(response.bodyBytes);
  } finally {
    if (client == null) httpClient.close();
  }
}

/// Parses CSV [bytes] into [ProjectEntry] rows.
///
/// Columns are located by header name (`developer`, `app_name`, `package_name`,
/// `build_date`) so a reordered export still works. Unknown columns are ignored
/// and a row missing every known column is skipped.
List<ProjectEntry> parseProjectsCsv(List<int> bytes) {
  final text = utf8.decode(bytes, allowMalformed: true);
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
