import 'package:http/http.dart' as http;
import 'package:privacypolicy/app_info.dart';
import 'package:privacypolicy/privacy_policy_build_date.dart';

/// Where the app reports its own identity.
const appDataEndpoint = 'https://stefanronnkvist.com/appdata.php';

/// Sends this build's app data to [appDataEndpoint].
///
/// The four values are the same build-stamped identity the Policy and Help tabs
/// display, so the server records exactly what this build shows. The field names
/// are the ones `appdata.php` accepts (`developer`, `appName`, `packageName`,
/// `buildDate`); it rejects the request when the first three are missing.
///
/// Reporting is best-effort: a failure (offline, server down, web CORS) must
/// never block the app, so errors are swallowed and reported only through the
/// returned bool.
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
