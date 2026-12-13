// auth_gate.dart - decides which screen to show (the "reactive root").
// It listens to authStateChanges():
//   nobody logged in          -> LoginScreen (login / sign up)
//   logged in, not verified   -> VerifyEmailScreen
//   logged in and verified    -> HomeScreen
// So we never need Navigator for login / logout: the screen changes by itself.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/verify_email_screen.dart';
import 'services/auth_service.dart';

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
          return const HomeScreen();
        }

        return const LoginScreen();
      },
    );
  }
}
