/// The date the policy was published, supplied at build time via
/// `--dart-define=BUILD_DATE=MM/DD/YYYY`.
///
/// The hosted site stamps its effective date with the date of the deployed
/// build, so the in-app policy follows the same rule. Passing the value on the
/// command line keeps the source canonical: no committed file changes on every
/// build and nothing to get out of sync or dirty in version control.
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
