// auth_gate.dart - decides which screen to show (the "reactive root").
// It listens to authStateChanges():
//   nobody logged in          -> LoginScreen (login / sign up)
//   logged in, not verified   -> VerifyEmailScreen
//   logged in and verified    -> _ProfileGate, which shows
//        no username yet      -> ChooseUsernameScreen
//        has a username       -> HomeScreen
// So we never need Navigator for login / logout: the screen changes by itself.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/choose_username_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/verify_email_screen.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.authStateChanges,
      builder: (context, snapshot) {
        // Firebase is still checking the saved session.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // We read the current user (it is refreshed after reload()).
        User? user = AuthService.currentUser;

        if (snapshot.hasData && user != null) {
          if (!user.emailVerified) {
            // setState rebuilds this gate after the email is verified.
            return VerifyEmailScreen(onVerified: () => setState(() {}));
          }
          // The key makes a NEW state for every different user.
          return _ProfileGate(key: ValueKey(user.uid));
        }

        return const LoginScreen();
      },
    );
  }
}

// Watches the profile document (Users/<uid>) of the logged in user and
// shows the username screen or the home screen.
class _ProfileGate extends StatefulWidget {
  const _ProfileGate({super.key});

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  // Created ONCE (not on every rebuild).
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> profileStream;

  @override
  void initState() {
    super.initState();
    profileStream = FirestoreService.profileStream();
    syncEmail();
  }

  // If the user confirmed a new email, copy it to the Firestore profile.
  Future<void> syncEmail() async {
    try {
      await FirestoreService.syncProfileEmail();
    } catch (e) {
      print("Could not sync the email: $e");
    }
  }

  Widget loadingScreen() {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  @override
  Widget build(BuildContext context) {
    // While "Delete account" runs, show a loading circle (not a half-empty profile).
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService.deletingAccount,
      builder: (context, deleting, _) {
        if (deleting) return loadingScreen();

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: profileStream,
          builder: (context, snapshot) {
            // An error (example: the security rules are not published yet).
            if (snapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "Something went wrong.\n${snapshot.error}",
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () => AuthService.signOut(),
                          child: const Text("Log out"),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            if (!snapshot.hasData) return loadingScreen();

            String username =
                (snapshot.data!.data()?["username"] as String?) ?? "";
            if (username.isEmpty) return const ChooseUsernameScreen();

            return const HomeScreen();
          },
        );
      },
    );
  }
}
