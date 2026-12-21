// main.dart: el main beta3 el app.
// Firebase must be started BEFORE runApp(), so main() is async.
import 'package:firebase_core/firebase_core.dart'; // 3lshan aconnect el app le Firebase.
import 'package:material_ui/material_ui.dart';
import 'auth_gate.dart';
import 'firebase_options.dart';// 3lshan arbet el app le Firebase project id beta3na (el options deh generated automatically by the Firebase CLI).
import 'theme/app_theme.dart';

void main() async {
  // 3lshan asha8al el engine beta3 Flutter before I do any async work (like Firebase.initializeApp()).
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
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system, // follow the phone / browser setting
      home: const AuthGate(), // decides: Login, Verify email or Home
    );
  }
}
