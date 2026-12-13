// auth_service.dart - everything about Firebase Authentication.
// The screens only call these functions (no Firebase code inside the UI).
// Every function returns an error message (String) or null if it worked.
import 'package:firebase_auth/firebase_auth.dart';
import 'firestore_service.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // The logged-in user (null if nobody is logged in).
  static User? get currentUser => _auth.currentUser;

  // A Stream that emits a new value every time the user logs in or out.
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ---------------------------------------------------------- Sign up
  static Future<String?> signUp(String email, String password) async {
    try {
      // 1. Create the account in Firebase Auth.
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 2. Send the verification link to the user's inbox.
      await credential.user?.sendEmailVerification();

      // 3. Save a small profile document: Users / <uid>
      try {
        await FirestoreService.createUserProfile(credential.user!);
      } catch (e) {
        print("Could not create the profile: $e");
      }
      return null;
    } on FirebaseAuthException catch (e) {
      // Always catch FirebaseAuthException first (lecture).
      if (e.code == 'weak-password') return "The password provided is too weak.";
      if (e.code == 'email-already-in-use') {
        return "An account already exists for that email.";
      }
      if (e.code == 'invalid-email') return "The email address is not valid.";
      return friendlyError(e);
    } catch (e) {
      return "Something went wrong: $e";
    }
  }

  // ---------------------------------------------------------- Sign in
  static Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      // New Firebase versions return 'invalid-credential' for a wrong
      // email OR a wrong password (lecture note).
      if (e.code == 'invalid-credential' ||
          e.code == 'user-not-found' ||
          e.code == 'wrong-password') {
        return "Wrong email or password.";
      }
      if (e.code == 'invalid-email') return "The email address is not valid.";
      if (e.code == 'too-many-requests') {
        return "Too many attempts. Please try again later.";
      }
      return friendlyError(e);
    } catch (e) {
      return "Something went wrong: $e";
    }
  }

  // ---------------------------------------------------------- Sign out
  // After this, authStateChanges emits null and the app shows the login.
  static Future<void> signOut() async {
    await _auth.signOut();
  }

  // ---------------------------------------------------------- Email verification
  // The local user is not updated when the link is clicked, so we MUST
  // call reload() before reading emailVerified (lecture: Critical Gotcha).
  static Future<bool> checkEmailVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  // Send the verification email again.
  static Future<String?> resendVerificationEmail() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        return "Too many requests. Please wait a moment.";
      }
      return e.message ?? "Could not send the email.";
    } catch (e) {
      return "Could not send the email.";
    }
  }

  // ---------------------------------------------------------- Error messages
  // Turns the Firebase error CODE into a message the user can understand.
  // For an unknown code we show the code itself, so we can find the problem.
  static String friendlyError(FirebaseAuthException e) {
    if (e.code == 'operation-not-allowed' ||
        e.code == 'configuration-not-found') {
      return "Email/Password sign-in is not enabled in the Firebase Console "
          "(Authentication > Sign-in method).";
    }
    if (e.code == 'network-request-failed') {
      return "No internet connection. Check your network.";
    }
    if (e.code == 'too-many-requests') {
      return "Too many attempts. Please try again later.";
    }
    return "${e.message ?? 'Something went wrong.'} (${e.code})";
  }
}