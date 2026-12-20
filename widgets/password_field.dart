// password_field.dart - a password box with a show / hide button.
// Used when the app asks for the password again (change email, delete account).
import 'package:flutter/material.dart';

class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted; // pressing Enter

  const PasswordField({
    super.key,
    required this.controller,
    this.label = "Password",
    this.autofocus = false,
    this.onSubmitted,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool hide = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      autofocus: widget.autofocus,
      obscureText: hide,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(hide
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined),
          onPressed: () => setState(() => hide = !hide),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return "Enter your password";
        return null;
      },
    );
  }
}
