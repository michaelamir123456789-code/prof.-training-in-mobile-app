// auth_service.dart - everything about Firebase Authentication.
// The screens only call these functions (no Firebase code inside the UI).
// Every function returns an error message (String) or null if it worked.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'firestore_service.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // The logged-in user (null if nobody is logged in).
  static User? get currentUser => _auth.currentUser;

  // A Stream that emits a new value every time the user logs in or out.
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // true while "Delete account" is running. AuthGate listens to it and shows
  // a loading circle, so the user never sees a half-deleted profile.
  static final ValueNotifier<bool> deletingAccount = ValueNotifier<bool>(false);

  // ---------------------------------------------------------- Sign up
  static Future<String?> signUp(
      String email, String password, String username) async {
    try {
      // 0. Check the username BEFORE creating anything.
      String name = FirestoreService.normalizeUsername(username);
      String? formatError = FirestoreService.usernameFormatError(name);
      if (formatError != null) return formatError;
      if (!await FirestoreService.isUsernameAvailable(name)) {
        return "That username is already taken.";
      }

      // 1. Create the account in Firebase Auth.
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 2. Send the verification link to the user's inbox.
      await credential.user?.sendEmailVerification();

      // 3. Save a small profile document: Users / <uid>, then the username.
      //    If somebody took the username in the last second, AuthGate will
      //    ask the user to choose another one (ChooseUsernameScreen).
      try {
        await FirestoreService.createUserProfile(credential.user!);
        String? usernameError = await FirestoreService.setUsername(name);
        if (usernameError != null) print("Username not saved: $usernameError");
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
    } on FirebaseException catch (e) {
      // From the username check (Firestore), example: rules not published.
      return "Could not check the username: ${e.message ?? e.code}";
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

  // ---------------------------------------------------------- Password reset
  // Firebase sends the reset email by itself (no backend needed). The user
  // opens the link, chooses a new password, then logs in again in the app.
  // Customize the email in: Firebase Console > Authentication > Templates.
  static Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-email') return "The email address is not valid.";
      // Do NOT reveal that no account exists for this email (privacy).
      // The screen shows the same "if an account exists..." message.
      if (e.code == 'user-not-found') return null;
      if (e.code == 'too-many-requests') {
        return "Too many requests. Please wait a moment and try again.";
      }
      return friendlyError(e);
    } catch (e) {
      return "Something went wrong: $e";
    }
  }

  // ---------------------------------------------------------- Security check
  // Changing the email and deleting the account are sensitive, so Firebase
  // wants a RECENT login. We ask for the password again (re-authentication).
  static Future<String?> reauthenticate(String password) async {
    User? user = _auth.currentUser;
    if (user == null || user.email == null) return "You are not logged in.";
    try {
      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return "Wrong password.";
      }
      return friendlyError(e);
    } catch (e) {
      return "Something went wrong: $e";
    }
  }

  // ---------------------------------------------------------- Change email
  // Firebase does NOT change the email right away. It sends a link to the
  // NEW address, and the email changes only after the user opens it.
  // (Edit the message in: Firebase Console > Authentication > Templates.)
  static Future<String?> requestEmailChange(
      String newEmail, String password) async {
    User? user = _auth.currentUser;
    if (user == null) return "You are not logged in.";

    String? reauthError = await reauthenticate(password);
    if (reauthError != null) return reauthError;

    try {
      await user.verifyBeforeUpdateEmail(newEmail);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        return "An account already exists for that email.";
      }
      if (e.code == 'invalid-email') return "The email address is not valid.";
      return friendlyError(e);
    } catch (e) {
      return "Something went wrong: $e";
    }
  }

  // ---------------------------------------------------------- Delete account
  // 1. ask the password again  2. delete the data in Firestore (while we
  // are still logged in)  3. delete the account in Firebase Auth.
  // After step 3 authStateChanges emits null and AuthGate shows the login.
  static Future<String?> deleteAccount(String password) async {
    User? user = _auth.currentUser;
    if (user == null) return "You are not logged in.";

    String? reauthError = await reauthenticate(password);
    if (reauthError != null) return reauthError;

    deletingAccount.value = true;
    try {
      await FirestoreService.deleteUserData();
      await user.delete();
      return null;
    } on FirebaseAuthException catch (e) {
      return friendlyError(e);
    } catch (e) {
      return "Could not delete the account: $e";
    } finally {
      deletingAccount.value = false;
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
