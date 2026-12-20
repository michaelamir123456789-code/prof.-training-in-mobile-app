// auth_gate.dart - beshof anhy screen el hay show it(the "reactive root").
// It listens to authStateChanges():
//   nobody logged in -> LoginScreen (login / sign up)
//   logged in, not verified -> VerifyEmailScreen
//   logged in and verified -> _ProfileGate, which shows
//        no username yet -> ChooseUsernameScreen
//        has a username -> HomeScreen
// So we never need Navigator for login / logout: the screen changes by itself.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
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
// el streambuilder beshof el stream el gy mein el login w kol mara user be3mel login aw logout 
//el stream bta3 el authStateChanges hayetghayar w hay3ml rebuild bel value el gedid lel widget da automatically.
class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.authStateChanges,
      // While Firebase is still checking the saved session → show a loading spinner.
      builder: (context, snapshot) {
        // Firebase is still checking the saved session.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // benshof rl current user (it is refreshed after reload()).
        User? user = AuthService.currentUser;
// Logged in but email not verified: show VerifyEmailScreen.
// When verified: be3mel callbaclk lel setstate() 3lshan el gate y3ml rebuild automatically.
        if (snapshot.hasData && user != null) {
          if (!user.emailVerified) {
            return VerifyEmailScreen(onVerified: () => setState(() {}));
          }
// bdl ma yerag3o lel home screen, hayerag3o lel profile gate 3lshan yshof lw el user 3ndo username wala la2.
// w fi key le kol different user 3lshan lw el user 3ml logout w login b user tany, el gate y3ml rebuild automatically.
          return _ProfileGate(key: ValueKey(user.uid));
        }

        return const LoginScreen();
      },
    );
  }
}

// _ means private gate (not exported to other files)
// 3lshan te read mein el firebase w te decide lw el user 3ndo username wala hayro7 lel home screen
class _ProfileGate extends StatefulWidget {
  const _ProfileGate({super.key});

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}
// da el stream el begeb el profile beta3 el user men el firestore.
// w be set it once bdl ma ye3od yegeb kol mara el gate y3ml rebuild
class _ProfileGateState extends State<_ProfileGate> {
  // Created ONCE (not on every rebuild).
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> profileStream;

// create the profile stream (read user data) and sync the email (if the user confirmed a new email).
  @override
  void initState() {
    super.initState();
    profileStream = FirestoreService.profileStream();
    syncEmail();
  }

// If the user changed/verified their email: copy el new email lel Firestore profile beta3 el user.
// w 3amlen try w catch 3lshan lw fi error wala 7aga el app may3melsh crash w ye print el error fel console.
  Future<void> syncEmail() async {
    try {
      await FirestoreService.syncProfileEmail();
    } catch (e) {
      print("Could not sync the email: $e");
    }
  }

// A reusable spinner screen (used in 2 places). Avoids repeating code.
  Widget loadingScreen() {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

// awel 7aga bet check hal el account at3malo delete? true wala false
  @override
  Widget build(BuildContext context) {
    // deleting == true → show a spinner screen (the account is being deleted).
    // 3lshan While deleting the account, the profile is half-gone: showing it would look broken. So we show a spinner instead.
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService.deletingAccount,
      builder: (context, deleting, _) {
        if (deleting) return loadingScreen();

// Watches the profile stream. lw el profile document at8ayar (ex: the user choosing a username), it rebuilds automatically.
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: profileStream,
          builder: (context, snapshot) {
            // An error (example: the security rules are not published yet). el firestore refuses to read
            // fa yekteb message something went wrong w ye2ol eh el error w log out button 3lshan el user y3ml logout w y3ml login tany.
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

// lw el stream lesa magabsh el document (Firebase is still loading it) → show a spinner.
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
