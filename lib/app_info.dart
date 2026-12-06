import 'package:privacypolicy/privacy_policy_build_date.dart';

/// The installed app's own identity, shown on the Help tab.
///
/// The values are stamped in at build time by the scripts in `scripts/`, which
/// read them from the project's configuration: the display name and developer
/// from `app_info` in `pubspec.yaml`, the package name from the Android
/// `applicationId`, and the build date from the same stamp the policy carries.
/// The defaults below keep a plain `flutter run` accurate without any defines.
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
