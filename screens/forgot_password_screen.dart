// forgot_password_screen.dart - sends a password reset email.
// Step 1: the user types the email and presses "Send reset link".
// Step 2: Firebase sends the email, and the screen switches to
//         "Check your inbox" with a resend button (60 second cooldown).
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  // The email the user already typed on the login screen (can be empty).
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ""});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const int cooldownSeconds = 60;

  final formKey = GlobalKey<FormState>();
  final emailCtrl = TextEditingController();
  Timer? timer; // counts down the resend cooldown

  bool loading = false; // true while we wait for Firebase
  bool sent = false; // false = email form, true = "check your inbox"
  String sentTo = ""; // the email we sent the link to
  String? error; // null = no error
  int secondsLeft = 0; // resend cooldown

  @override
  void initState() {
    super.initState();
    emailCtrl.text = widget.initialEmail;
  }

  // Always cancel the timer and dispose the controller.
  @override
  void dispose() {
    timer?.cancel();
    emailCtrl.dispose();
    super.dispose();
  }

  // Starts (or restarts) the 60 second wait before "send again" works.
  void startCooldown() {
    timer?.cancel();
    setState(() => secondsLeft = cooldownSeconds);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => secondsLeft--);
      if (secondsLeft <= 0) t.cancel();
    });
  }

  // "Send reset link" button.
  Future<void> send() async {
    if (!formKey.currentState!.validate()) return;

    String email = emailCtrl.text.trim();
    setState(() {
      loading = true;
      error = null;
    });

    String? result = await AuthService.sendPasswordReset(email);
    if (!mounted) return;

    if (result != null) {
      setState(() {
        error = result;
        loading = false;
      });
      return;
    }

    setState(() {
      loading = false;
      sent = true;
      sentTo = email;
    });
    startCooldown();
  }

  // "Send the email again" button (only works after the cooldown).
  Future<void> resend() async {
    if (loading || secondsLeft > 0) return;

    setState(() {
      loading = true;
      error = null;
    });

    String? result = await AuthService.sendPasswordReset(sentTo);
    if (!mounted) return;

    setState(() {
      loading = false;
      error = result;
    });
    if (result == null) startCooldown();
  }

  // "Use a different email" button: go back to the form.
  void changeEmail() {
    timer?.cancel();
    setState(() {
      sent = false;
      error = null;
      secondsLeft = 0;
    });
  }

  // Error message with an icon (same look as the login screen).
  Widget errorRow(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.error, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text(error!, style: TextStyle(color: scheme.error)),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ Step 1
  Widget buildForm(ColorScheme scheme, TextTheme text) {
    return Form(
      key: formKey,
      child: Column(
        children: [
          Icon(Icons.lock_reset_rounded, size: 80, color: scheme.primary),
          const SizedBox(height: 20),
          Text("Forgot password?", style: text.headlineLarge),
          const SizedBox(height: 12),
          Text(
            "Enter your email and we will send you a link to reset your password.",
            textAlign: TextAlign.center,
            style: text.bodyMedium,
          ),
          const SizedBox(height: 28),

          TextFormField(
            controller: emailCtrl,
            autofocus: widget.initialEmail.isEmpty,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => loading ? null : send(),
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

          if (error != null) errorRow(scheme),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: loading ? null : send,
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text("Send reset link"),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Back to login"),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ Step 2
  Widget buildSent(ColorScheme scheme, TextTheme text) {
    return Column(
      children: [
        Icon(Icons.mark_email_read_outlined, size: 80, color: scheme.primary),
        const SizedBox(height: 20),
        Text("Check your inbox", style: text.headlineLarge),
        const SizedBox(height: 12),
        // Same words whether or not the account exists (privacy).
        Text(
          "If an account exists for\n$sentTo\nwe sent a link to reset your password.",
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
        const SizedBox(height: 6),
        Text("Check your spam folder if you can't find it.",
            style: text.bodySmall),

        if (error != null) errorRow(scheme),
        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Back to login"),
          ),
        ),
        const SizedBox(height: 8),
        // Disabled (null) while loading or while the cooldown is running.
        TextButton(
          onPressed: (loading || secondsLeft > 0) ? null : resend,
          child: Text(secondsLeft > 0
              ? "Send the email again in ${secondsLeft}s"
              : "Send the email again"),
        ),
        TextButton(
          onPressed: changeEmail,
          child: const Text("Use a different email"),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: sent ? buildSent(scheme, text) : buildForm(scheme, text),
          ),
        ),
      ),
    );
  }
}
