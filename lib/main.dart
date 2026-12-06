import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:privacypolicy/privacy_kit.dart';
import 'package:privacypolicy/splash_screen.dart';

/// Starts the Flutter application with [MainApp] as the root widget.
void main() {
  // Report the build's app data once, without awaiting it: the splash screen
  // must not wait on the network, and a failed post must not affect startup.
  unawaited(PrivacyKit.reportAppData());

  runApp(const MainApp());
}

/// Configures the application-wide Material shell and initial screen.
class MainApp extends StatelessWidget {
  const MainApp({super.key});

  /// Builds the Material app and makes the splash screen its first route.
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),
    );
  }
}
