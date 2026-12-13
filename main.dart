// main.dart - the starting point of the app.
// Firebase must be started BEFORE runApp(), so main() is async.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'auth_gate.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';

void main() async {
  // Needed because we call a plugin before runApp() (Firebase lecture).
  WidgetsFlutterBinding.ensureInitialized();

  // Connect the app to our Firebase project.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const WatchMateApp());
}

// The root widget: sets the theme and the first screen.
class WatchMateApp extends StatelessWidget {
  const WatchMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppBranding.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark, // ONE theme for the whole app
      home: const AuthGate(), // decides: Login, Verify email or Home
    );
  }
}
