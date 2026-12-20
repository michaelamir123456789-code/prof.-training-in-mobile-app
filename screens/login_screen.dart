// auth_screen.dart - Login / Sign up screen (now connected to Firebase).
// Lectures: StatefulWidget, setState, TextEditingController,
// Form + TextFormField, validation, error + success messages,
// show / hide password, async / await.
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_footer.dart';
import '../widgets/app_logo.dart';
import '../widgets/username_field.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>(); // needed to validate the form
  final usernameCtrl = TextEditingController(); // sign up only
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  bool isLogin = true; // true = Log in, false = Sign up
  bool hidePassword = true;
  bool loading = false; // true while we wait for Firebase
  String? error; // null = no error

  // Always dispose the controllers.
  @override
  void dispose() {
    usernameCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  // Runs when the user presses the main button.
  // async because talking to Firebase takes time (we use await).
  Future<void> submit() async {
    // 1. Validation: stop if a field is wrong.
    if (!formKey.currentState!.validate()) return;

    String email = emailCtrl.text.trim(); // always trim() the email
    String pass = passCtrl.text;

    // Keep the messenger now: this screen may be replaced by AuthGate
    // as soon as the login works.
    ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    setState(() {
      loading = true;
      error = null;
    });

    // 2. Ask Firebase (through our service).
    String? result = isLogin
        ? await AuthService.signIn(email, pass)
        : await AuthService.signUp(email, pass, usernameCtrl.text);

    // 3. Error message
    if (result != null) {
      if (!mounted) return;
      setState(() {
        error = result;
        loading = false;
      });
      return;
    }

    // 4. Success message. AuthGate opens the next screen by itself.
    // A user with an unverified email lands on the Verify Email screen, so
    // "Welcome back" would be wrong: we only say it when the email is verified.
    bool verified = AuthService.currentUser?.emailVerified ?? false;
    if (!isLogin) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Account created! Check your email to verify it."),
        ),
      );
    } else if (verified) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Welcome back!")),
      );
    }
  }

  // Opens the forgot password screen. We send the email the user already
  // typed, so they do not have to type it again.
  void openForgotPassword() {
    setState(() => error = null);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ForgotPasswordScreen(initialEmail: emailCtrl.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Use the colors and text styles of the theme.
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      bottomNavigationBar: const AppFooter(),
      // A soft gradient background: purple at the top, dark at the bottom.
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.45),
              AppColors.background,
            ],
          ),
        ),
        child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  // Branding: logo + app name + slogan
                  const AppLogo(size: 90),
                  const SizedBox(height: 20),
                  Text(AppBranding.appName, style: text.headlineLarge),
                  const SizedBox(height: 6),
                  Text(AppBranding.tagline, style: text.bodySmall),
                  const SizedBox(height: 32),

                  // The form inside a Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            isLogin ? "Welcome back" : "Create account",
                            style: text.titleLarge,
                          ),
                          const SizedBox(height: 20),

                          // Username (sign up only) with the live "is it free?" check
                          if (!isLogin) ...[
                            UsernameField(controller: usernameCtrl),
                            const SizedBox(height: 16),
                          ],

                          // Email
                          TextFormField(
                            controller: emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: "Email",
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (value) {
                              if (value == null || !value.contains("@")) {
                                return "Enter a valid email";
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Password (with show / hide button)
                          TextFormField(
                            controller: passCtrl,
                            obscureText: hidePassword,
                            decoration: InputDecoration(
                              labelText: "Password",
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(hidePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined),
                                onPressed: () {
                                  setState(() {
                                    hidePassword = !hidePassword;
                                  });
                                },
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.length < 6) {
                                return "At least 6 characters";
                              }
                              return null;
                            },
                          ),

                          // "Forgot password?" (only in login mode)
                          if (isLogin)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: loading ? null : openForgotPassword,
                                child: const Text("Forgot password?"),
                              ),
                            ),

                          // Error message (only if there is one)
                          if (error != null) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.error_outline,
                                    color: scheme.error, size: 18),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    error!,
                                    style: TextStyle(color: scheme.error),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 24),

                          // Login / Sign up button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              // null = the button is disabled while loading
                              onPressed: loading ? null : submit,
                              child: loading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : Text(isLogin ? "Log in" : "Sign up"),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Switch between Log in and Sign up
                  TextButton(
                    onPressed: () {
                      setState(() {
                        isLogin = !isLogin;
                        error = null;
                      });
                    },
                    child: Text(isLogin
                        ? "Don't have an account? Sign up"
                        : "Already have an account? Log in"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
