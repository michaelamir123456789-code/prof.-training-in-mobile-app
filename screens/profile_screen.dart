// profile_screen.dart - the profile / account screen.
// Opened from the avatar button in the home app bar. Here the user can:
//   - change the username (must be unique)
//   - change the email (Firebase sends a verification link to the NEW email)
//   - reset the password (Firebase sends a reset link to the current email)
//   - log out
//   - delete the account (password required, deletes ALL the data)
//
// Username / email use a bottom sheet, delete uses a dialog. They are small
// StatefulWidgets at the bottom of this file, each with its own form.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/error_row.dart';
import '../widgets/password_field.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/username_field.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> profileStream;
  bool sendingReset = false;

  @override
  void initState() {
    super.initState();
    profileStream = FirestoreService.profileStream();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ------------------------------------------------------------ Username
  Future<void> changeUsername(String current) async {
    bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true, // so the keyboard does not hide the form
      showDragHandle: true,
      builder: (context) => _ChangeUsernameSheet(currentUsername: current),
    );
    if (saved == true && mounted) showMessage("Username updated.");
  }

  // ------------------------------------------------------------ Email
  Future<void> changeEmail(String current) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _ChangeEmailSheet(currentEmail: current),
    );
  }

  // ------------------------------------------------------------ Password
  Future<void> resetPassword(String email) async {
    bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Reset password?"),
        content: Text("We will send a link to\n$email\nto choose a new password."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Send link"),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => sendingReset = true);
    String? error = await AuthService.sendPasswordReset(email);
    if (!mounted) return;
    setState(() => sendingReset = false);

    showMessage(error ?? "Reset link sent. Check your inbox (and spam).");
  }

  // ------------------------------------------------------------ Log out
  void logOut() {
    // This screen was pushed ON TOP of AuthGate. When the user logs out,
    // AuthGate shows the login screen UNDER us, so we must close this
    // screen too (go back to the first route) or we would stay here.
    Navigator.of(context).popUntil((route) => route.isFirst);
    AuthService.signOut();
  }

  // ------------------------------------------------------------ Delete account
  Future<void> deleteAccount() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _DeleteAccountDialog(),
    );
  }

  // One row of a card (icon + title + subtitle + arrow).
  Widget tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    Widget? trailing,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: color == null ? null : TextStyle(color: color)),
      subtitle: Text(subtitle),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  Widget sectionLabel(String label, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        // Tap the logo = go back to the main screen.
        actions: const [LogoButton(size: 34, showName: false), SizedBox(width: 12)],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: profileStream,
        builder: (context, snapshot) {
          String username = "";
          if (snapshot.hasData) {
            username = (snapshot.data!.data()?["username"] as String?) ?? "";
          }
          String email = AuthService.currentUser?.email ?? "";

          // The Center + maxWidth keeps the screen nice on a wide browser.
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header: avatar + @username + email
                  const SizedBox(height: 8),
                  Center(child: UserAvatar(username: username, radius: 44)),
                  const SizedBox(height: 14),
                  Text(
                    username.isEmpty ? "No username yet" : "@$username",
                    textAlign: TextAlign.center,
                    style: text.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(email, textAlign: TextAlign.center, style: text.bodySmall),

                  // Account settings
                  sectionLabel("Account"),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        tile(
                          icon: Icons.alternate_email_rounded,
                          title: "Username",
                          subtitle: username.isEmpty ? "Not set" : "@$username",
                          trailing: const Icon(Icons.edit_outlined),
                          onTap: () => changeUsername(username),
                        ),
                        const Divider(height: 1),
                        tile(
                          icon: Icons.email_outlined,
                          title: "Email",
                          subtitle: email,
                          trailing: const Icon(Icons.edit_outlined),
                          onTap: () => changeEmail(email),
                        ),
                        const Divider(height: 1),
                        tile(
                          icon: Icons.lock_reset_rounded,
                          title: "Reset password",
                          subtitle: "We email you a link to choose a new one",
                          trailing: sendingReset
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : null,
                          onTap: sendingReset ? null : () => resetPassword(email),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Log out
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: logOut,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text("Log out"),
                    ),
                  ),

                  // Danger zone
                  sectionLabel("Danger zone", color: scheme.error),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                          color: scheme.error.withValues(alpha: 0.5)),
                    ),
                    child: tile(
                      icon: Icons.delete_forever_rounded,
                      title: "Delete account",
                      subtitle: "Permanently delete your account and all your titles",
                      color: scheme.error,
                      onTap: deleteAccount,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ================================================================ Username sheet
class _ChangeUsernameSheet extends StatefulWidget {
  final String currentUsername;
  const _ChangeUsernameSheet({required this.currentUsername});

  @override
  State<_ChangeUsernameSheet> createState() => _ChangeUsernameSheetState();
}

class _ChangeUsernameSheetState extends State<_ChangeUsernameSheet> {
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

    String name = FirestoreService.normalizeUsername(usernameCtrl.text);
    if (name == widget.currentUsername) {
      Navigator.pop(context, false); // nothing changed
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    String? result = await FirestoreService.setUsername(name);
    if (!mounted) return;

    if (result != null) {
      setState(() {
        error = result;
        loading = false;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    TextTheme text = Theme.of(context).textTheme;

    return Padding(
      // viewInsets.bottom = the height of the keyboard.
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Change username", style: text.titleLarge),
              const SizedBox(height: 6),
              Text(
                "Your old username becomes free for anyone to take.",
                style: text.bodySmall,
              ),
              const SizedBox(height: 20),
              UsernameField(
                controller: usernameCtrl,
                currentUsername: widget.currentUsername,
                autofocus: true,
                onSubmitted: (_) => loading ? null : save(),
              ),
              if (error != null) ErrorRow(message: error!),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : save,
                  child: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text("Save username"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================================================ Email sheet
class _ChangeEmailSheet extends StatefulWidget {
  final String currentEmail;
  const _ChangeEmailSheet({required this.currentEmail});

  @override
  State<_ChangeEmailSheet> createState() => _ChangeEmailSheetState();
}

class _ChangeEmailSheetState extends State<_ChangeEmailSheet> {
  final formKey = GlobalKey<FormState>();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool loading = false;
  String? error;
  String sentTo = ""; // not empty = the link was sent (step 2)

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (!formKey.currentState!.validate()) return;

    String email = emailCtrl.text.trim();
    setState(() {
      loading = true;
      error = null;
    });

    String? result = await AuthService.requestEmailChange(email, passCtrl.text);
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
      sentTo = email;
    });
  }

  // Step 1: the form.
  Widget buildForm(TextTheme text) {
    return Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Change email", style: text.titleLarge),
          const SizedBox(height: 6),
          Text(
            "We send a verification link to the new email. "
            "Your email changes after you open it.",
            style: text.bodySmall,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: emailCtrl,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: "New email",
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (value) {
              String email = (value ?? "").trim();
              if (!email.contains("@")) return "Enter a valid email";
              if (email.toLowerCase() == widget.currentEmail.toLowerCase()) {
                return "That is already your email";
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          PasswordField(
            controller: passCtrl,
            label: "Current password",
            onSubmitted: (_) => loading ? null : send(),
          ),
          if (error != null) ErrorRow(message: error!),
          const SizedBox(height: 20),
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
                  : const Text("Send verification link"),
            ),
          ),
        ],
      ),
    );
  }

  // Step 2: "check your inbox".
  Widget buildSent(ColorScheme scheme, TextTheme text) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.mark_email_read_outlined, size: 64, color: scheme.primary),
        const SizedBox(height: 16),
        Text("Check your inbox", style: text.titleLarge),
        const SizedBox(height: 8),
        Text(
          "We sent a link to\n$sentTo\nOpen it to confirm the change. "
          "After that, log in again with your new email.",
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Done"),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: sentTo.isEmpty ? buildForm(text) : buildSent(scheme, text),
      ),
    );
  }
}

// ================================================================ Delete dialog
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final formKey = GlobalKey<FormState>();
  final passCtrl = TextEditingController();
  bool loading = false;
  String? error;

  @override
  void dispose() {
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> delete() async {
    if (!formKey.currentState!.validate()) return;

    // Keep the navigator now: this dialog may be gone after the await.
    NavigatorState navigator = Navigator.of(context);
    setState(() {
      loading = true;
      error = null;
    });

    String? result = await AuthService.deleteAccount(passCtrl.text);

    if (result == null) {
      // Deleted. AuthGate shows the login screen; we close the dialog AND
      // the profile screen (everything above the first route).
      navigator.popUntil((route) => route.isFirst);
      return;
    }
    if (!mounted) return;
    setState(() {
      error = result;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: scheme.error),
          const SizedBox(width: 10),
          const Text("Delete account?"),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "This permanently deletes your account, your username and "
                "every title in your library. This cannot be undone.",
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: passCtrl,
                label: "Enter your password to confirm",
                autofocus: true,
                onSubmitted: (_) => loading ? null : delete(),
              ),
              if (error != null) ErrorRow(message: error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: loading ? null : () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: loading ? null : delete,
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text("Delete forever"),
        ),
      ],
    );
  }
}
