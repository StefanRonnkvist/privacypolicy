# Privacy Policy

A Flutter app that presents the privacy policy and warranty information for
StefanRonnkvist.com. The policy is bundled with the app, works offline, and
requires no account or sign-in.

Current version: `0.1.13+26`.

## Features

- Focused, scrollable policy covering information collection, local-only data
  storage, information use and sharing, third-party services, the covered apps,
  the warranty disclaimer, and policy changes
- Single-point updates: policy text is dynamically fetched from `stefanronnkvist.com/privacy text.txt` so all apps stay current from a single point of update
- Complete offline capability with bundled fallbacks when offline or unreachable
- Every covered app listed with its `com.stefanronnkvist.*` package name
- Effective date stamped at build time and shown in the Help tab and project cards
- Help tab explaining navigation, covered apps, privacy at a glance, and how
  the effective date is kept current
- Responsive, width-constrained layout for phones and larger displays
- Animated launch screen (fade, scale, and pulse effects driven by a single
  animation controller)
- Android, iOS, web, Windows, macOS, and Linux Flutter targets

This app is a policy viewer. It does not generate privacy policies or provide
legal advice.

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
`PATH`, and passes the build date through so the policy shows today's date
during development.

## Effective date

The policy's effective date is the date of the build that contains it, matching
the hosted copy. `scripts/lib/BuildEnvironment.ps1` computes the date once and
every build script passes it as `--dart-define=BUILD_DATE=MM/dd/yyyy`; the app
reads it in `lib/privacy_kit.dart`. Builds started any other way fall back to
the current date at run time.

## App data shown in the Help tab

The Help tab's **App data** card shows the app name, developer, package name,
and build date. None of these are hard-coded in the UI: the build scripts read
the `app_info` block in `pubspec.yaml` and the Android `applicationId`, then pass
them as `--dart-define` values that `lib/privacy_kit.dart` exposes. To change what
the card shows, edit `app_info` in `pubspec.yaml` (and `applicationId` in
`android/app/build.gradle.kts` for the package name). The build date is the same
stamp the policy carries.

## App data report

At startup the app POSTs its identity to `https://stefanronnkvist.com/appdata.php`
(`PrivacyKit.reportAppData()` in `lib/privacy_kit.dart`, called once from `main()`). The request is
`application/x-www-form-urlencoded` with four fields: `developer`, `appName`,
`packageName`, and `buildDate` — the same build-stamped values the
Help card displays. The endpoint requires `developer`, `appName`, and
`packageName` and returns 400 without them.

The post is fire-and-forget: it is not awaited, a 10-second timeout applies, and
any error is swallowed so an offline device or a down server cannot delay or
break startup. On the web target the browser also enforces CORS, so the endpoint
must send `Access-Control-Allow-Origin` for a web build to report successfully;
native builds are unaffected.

## Single-point privacy policy text updates

The privacy policy text is hosted at `https://stefanronnkvist.com/privacy%20text.txt`, allowing single-point updates across all applications using `PrivacyKit`:
- The app fetches the latest policy text dynamically from `https://stefanronnkvist.com/privacy%20text.txt`.
- On Web, it supports same-origin relative fetch (`privacy%20text.txt`).
- When offline or when the server cannot be reached, it falls back to the bundled asset (`assets/privacy_text.txt`) and in-memory definitions, ensuring immediate rendering and reliable offline access.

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
can also be run directly, though they will not stamp a build date or copy
artifacts to the canonical output names:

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
application ID are all `com.stefanronnkvist.privacypolicy`, matching
`app_info.package_name` in `pubspec.yaml`. The Android launcher label is still
the template default `privacypolicy`; set a display label in
`android/app/src/main/AndroidManifest.xml` before a store submission if you want
the launcher to read "Privacy Policy".

## Documentation check

`scripts/audit-docs.ps1` compares the store listing, the Help tab, and this
README against the app source (policy sections, Help sections, store field
limits, and the version), and exits non-zero when they drift. Run it after
changing any of those files:

```powershell
powershell -File scripts/audit-docs.ps1
```

The report is written to `build/docs-audit.txt`. The same script is available
as the `Docs: Audit Store Listing, Help and README` VS Code task.

## Project layout

- `lib/main.dart` configures and starts the Material app.
- `lib/splash_screen.dart` contains the animated launch sequence and points its
  destination at `PrivacyKit.screen()`.
- `lib/privacy_kit.dart` is the whole privacy feature in one portable file: the
  build-stamped identity, the startup app-data report, the hosted CSV project
  table, the hosted privacy policy text, and the Policy and Help screens. It is designed to be copied into
  another Flutter app; the header comment lists the requirements and the
  entry points (`PrivacyKit.reportAppData()`, `PrivacyKit.fetchDocument()`, and `PrivacyKit.screen()`).
- `test/privacy_kit_test.dart` provides unit and widget tests covering document
  parsing, single-point updates, fallbacks, widget rendering, and entry points.
- `scripts/build-release.ps1` builds release targets; `scripts/bump-version.ps1`
  bumps versions; `scripts/audit-docs.ps1` checks the documentation.
- `tool/` holds the Android-only release script, the Windows run helper, and
  asset/data utilities.
- `store_listing/` contains English store metadata ready for release portals
  (`short-description.txt` and `full-description.txt`).

## Store publishing

Review the files under `store_listing/` before each submission. The short
description must stay within Google Play's 80-character limit. Add the final
support URL, privacy-policy URL, screenshots, category, and required store
declarations directly in the relevant publishing portal; those values are not
guessed in this repository.
