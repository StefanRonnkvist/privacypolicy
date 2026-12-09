# Privacy Policy

A Flutter app for reading the StefanRonnkvist.com privacy policy, warranty
information, and project directory. The policy and project data are fetched from
the website; no account or sign-in is required.

Current version: `0.1.19+32`.

## Features

- Policy and Help tabs with scrollable, width-constrained layouts
- Focused policy covering information collection, local-only data storage,
  information use and sharing, third-party services, warranty terms, and policy
  changes
- Project cards populated from the website's `appdata.csv`, including app,
  developer, package, and build-date details
- Policy and project data are fetched online from StefanRonnkvist.com
- Clear loading, retry, and missing/empty project-data states
- Responsive layout for phones and larger displays
- Animated launch screen (fade, scale, and pulse effects driven by a single
  animation controller)
- Android, iOS, web, Windows, macOS, and Linux Flutter targets

This app displays policy information; it does not generate privacy policies
or provide legal advice.

## Requirements

- Flutter with a Dart SDK compatible with `^3.12.2`
- Android builds need Gradle 9.3.1+ and Android Gradle Plugin 9.1.1+ (already
  configured in `android/gradle/wrapper/gradle-wrapper.properties` and
  `android/settings.gradle.kts`)
- Platform toolchains for each target you intend to build
- A configured Android signing key for Android release builds

Check the local environment and install dependencies:

```powershell
flutter doctor
flutter pub get
```

## Run and verify

```powershell
flutter run
flutter analyze
```

Choose a target explicitly when more than one device is available:

```powershell
flutter run -d windows
flutter run -d chrome
```

`tool/run_app.cmd` runs the Windows target with Flutter and Git added to
`PATH`.

## Remote content

`assets/privacy_text.txt` contains the tagged policy document. `assets/appdata.csv`
contains the project directory with `developer`, `app_name`, `package_name`, and
`build_date` columns. Both files are fetched from the website and require an internet connection. The Help tab explains navigation, offline access, and troubleshooting;
missing or empty project data is shown in Projects with a retry action.

## Release builds

The central entry point is `scripts/build-release.ps1`, which accepts
`-Target apk|appbundle|web|windows|msix|all`:

```powershell
powershell -File scripts/build-release.ps1 -Target all
powershell -File scripts/build-release.ps1 -Target apk
```

In VS Code, the `Build All Release Targets` task bumps the version first, then
runs the preclean step and builds each target in sequence. The `Google Store`
task adds `pub upgrade` steps ahead of that sequence. Individual Flutter builds
can also be run directly, though they will not copy artifacts to the canonical
output names:

```powershell
flutter build apk --release
flutter build appbundle --release
flutter build web --release
flutter build windows --release
dart run msix:create --build-windows=false
```

`tool/build_android_release.ps1` is the Android-only path. It resolves the SDK
and JDK, cleans the intermediates this project's Android build needs cleared,
and copies the APK and App Bundle to `build/app/outputs/`. Use `-SkipAab` or
`-SkipApk` to build only one of them.

Release version values are maintained in `pubspec.yaml` and bumped by
`scripts/bump-version.ps1`. The MSIX version in `msix_config` must remain a
four-part equivalent of the Flutter package version.

### App identity

The `applicationId`, iOS bundle identifier, macOS bundle identifier, and Linux
application ID are all `com.stefanronnkvist.privacypolicy`. The Android launcher label is still
set to `Privacy Policy` in `android/app/src/main/AndroidManifest.xml`. Update
that label only if you choose a different launcher name.

## Documentation check

`scripts/audit-docs.ps1` checks the policy sections, store listing limits, and
README version against the app source, and exits non-zero when they drift. Run
it after changing any of those files:

```powershell
powershell -File scripts/audit-docs.ps1
```

The report is written to `build/docs-audit.txt`. The same script is available
as the `Docs: Audit Store Listing and README` VS Code task.

## Project layout

- `lib/main.dart` starts the app; `lib/splash_screen.dart` provides the launch animation.
- `lib/privacy_kit.dart` composes Policy and Help tabs and renders the document.
- `lib/project_data.dart` parses and loads the project CSV.
- `lib/help_tab.dart` contains the user-facing help content.
- `assets/` contains the policy, project data, and app artwork.
- `test/privacy_kit_test.dart` covers policy/project parsing and widget states.
- `scripts/build-release.ps1` builds release targets; `scripts/bump-version.ps1`
  bumps versions; `scripts/audit-docs.ps1` checks the documentation.
- `tool/` holds the Android-only release script and the Windows run helper.
- `store_listing/` contains English short and full store descriptions.
- `web/` contains the web manifest, HTML entry point, and Flutter web icons.
- `scripts/` and `tool/` contain build, release, audit, and local-run helpers.

## Store publishing

Review the files under `store_listing/` before each submission. The short
description must stay within Google Play's 80-character limit. Add the final
support URL, privacy-policy URL, screenshots, category, and required store
declarations directly in the relevant publishing portal; those values are not
specified in this repository.
