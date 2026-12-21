// verify_email_screen.dart - asks the user to verify the email address.
import 'package:material_ui/material_ui.dart';
import '../services/auth_service.dart';

class VerifyEmailScreen extends StatefulWidget {
  final VoidCallback onVerified; // called when the email is verified
  const VerifyEmailScreen({super.key, required this.onVerified});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool checking = false;
  String? message;

  // "I have verified my email" button.
  Future<void> checkVerified() async {
    setState(() {
      checking = true;
      message = null;
    });

    bool verified = await AuthService.checkEmailVerified();
    if (!mounted) return;

    if (verified) {
      widget.onVerified();
    } else {
      setState(() {
        checking = false;
        message = "Not verified yet. Open the link in your inbox, then try again.";
      });
    }
  }

  // "Send again" button.
  Future<void> resend() async {
    String? error = await AuthService.resendVerificationEmail();
    if (!mounted) return;
    setState(() {
      message = error ?? "Verification email sent again.";
    });
  }

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;
    String email = AuthService.currentUser?.email ?? "";

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.mark_email_unread_outlined,
                    size: 80, color: scheme.primary),
                const SizedBox(height: 20),
                Text("Verify your email", style: text.headlineLarge),
                const SizedBox(height: 12),
                Text(
                  "We sent a verification link to\n$email",
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
                const SizedBox(height: 6),
                Text("Check your spam folder if you can't find it.",
                    style: text.bodySmall),
                const SizedBox(height: 24),

                // Message (error or information)
                if (message != null) ...[
                  Text(message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.primary)),
                  const SizedBox(height: 16),
                ],

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: checking ? null : checkVerified,
                    child: checking
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text("I have verified my email"),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: resend,
                  child: const Text("Send the email again"),
                ),
                TextButton(
                  onPressed: () => AuthService.signOut(),
                  child: const Text("Use a different account"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
