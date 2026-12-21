// choose_username_screen.dart - asks the user to pick a username.
// AuthGate shows this screen when a logged in user has NO username yet:
//   - old accounts (created before usernames existed), or
//   - a new account whose username was taken a second before it was saved.
// After saving, the profile stream in AuthGate updates by itself and the
// home screen opens (no Navigator needed).
import 'package:material_ui/material_ui.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/error_row.dart';
import '../widgets/username_field.dart';

class ChooseUsernameScreen extends StatefulWidget {
  const ChooseUsernameScreen({super.key});

  @override
  State<ChooseUsernameScreen> createState() => _ChooseUsernameScreenState();
}

class _ChooseUsernameScreenState extends State<ChooseUsernameScreen> {
  final formKey = GlobalKey<FormState>();
  final usernameCtrl = TextEditingController();

  bool loading = false;
  String? error;

  @override
  void dispose() {
    usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() {
      loading = true;
      error = null;
    });

    String? result = await FirestoreService.setUsername(usernameCtrl.text);
    if (!mounted) return;

    setState(() {
      loading = false;
      error = result; // null = it worked, AuthGate opens the home screen
    });
  }

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formKey,
                child: Column(
                  children: [
                    Icon(Icons.alternate_email_rounded,
                        size: 80, color: scheme.primary),
                    const SizedBox(height: 20),
                    Text("Choose a username", style: text.headlineLarge),
                    const SizedBox(height: 12),
                    Text(
                      "This is your name in WatchMate. "
                      "It must be unique, and you can change it later in your profile.",
                      textAlign: TextAlign.center,
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 28),
                    UsernameField(
                      controller: usernameCtrl,
                      autofocus: true,
                      onSubmitted: (_) => loading ? null : save(),
                    ),
                    if (error != null) ErrorRow(message: error!),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: loading ? null : save,
                        child: loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text("Continue"),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => AuthService.signOut(),
                      child: const Text("Log out"),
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
