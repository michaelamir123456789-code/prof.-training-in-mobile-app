// username_field.dart - the username text box with a LIVE check.
// While the user types, we wait 500 ms (debounce) and then ask Firestore
// "is this username free?". The result shows as an icon + a small text.
//
// The real protection against two people taking the same name is the
// transaction in FirestoreService.setUsername. This check is only to tell
// the user early.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

enum UsernameStatus { empty, invalid, checking, available, taken, same, error }

class UsernameField extends StatefulWidget {
  final TextEditingController controller;
  // The username the user has now ("" if none). Typing it again is not an error.
  final String currentUsername;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted; // pressing Enter

  const UsernameField({
    super.key,
    required this.controller,
    this.currentUsername = "",
    this.autofocus = false,
    this.onSubmitted,
  });

  @override
  State<UsernameField> createState() => _UsernameFieldState();
}

class _UsernameFieldState extends State<UsernameField> {
  UsernameStatus status = UsernameStatus.empty;
  Timer? debounce;
  String lastText = "";
  int checkId = 0; // lets us ignore the answer of an OLD check

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(onTextChanged);
  }

  @override
  void dispose() {
    debounce?.cancel();
    widget.controller.removeListener(onTextChanged);
    super.dispose();
  }

  void setStatus(UsernameStatus value) {
    if (!mounted || status == value) return;
    setState(() => status = value);
  }

  void onTextChanged() {
    String name = FirestoreService.normalizeUsername(widget.controller.text);
    // The controller also notifies when only the cursor moves. Ignore that.
    if (name == lastText) return;
    lastText = name;

    debounce?.cancel();
    int id = ++checkId;

    if (name.isEmpty) return setStatus(UsernameStatus.empty);
    if (FirestoreService.usernameFormatError(name) != null) {
      return setStatus(UsernameStatus.invalid);
    }
    if (name == widget.currentUsername) return setStatus(UsernameStatus.same);

    setStatus(UsernameStatus.checking);
    debounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        bool free = await FirestoreService.isUsernameAvailable(name);
        if (id != checkId) return; // the user typed something else meanwhile
        setStatus(free ? UsernameStatus.available : UsernameStatus.taken);
      } catch (e) {
        if (id != checkId) return;
        setStatus(UsernameStatus.error);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;

    // Icon at the end of the box.
    Widget? suffix;
    if (status == UsernameStatus.checking) {
      suffix = const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    } else if (status == UsernameStatus.available) {
      suffix = const Icon(Icons.check_circle_rounded, color: AppColors.watched);
    } else if (status == UsernameStatus.taken) {
      suffix = Icon(Icons.cancel_rounded, color: scheme.error);
    }

    // Small text under the box.
    String helper = "${FirestoreService.usernameMin}-"
        "${FirestoreService.usernameMax} characters: letters, numbers and _";
    Color? helperColor;
    if (status == UsernameStatus.available) {
      helper = "Nice, this username is free";
      helperColor = AppColors.watched;
    } else if (status == UsernameStatus.same) {
      helper = "This is your current username";
    } else if (status == UsernameStatus.error) {
      helper = "Could not check right now. We check again when you save.";
    }

    return TextFormField(
      controller: widget.controller,
      autofocus: widget.autofocus,
      keyboardType: TextInputType.text,
      autocorrect: false,
      enableSuggestions: false,
      onFieldSubmitted: widget.onSubmitted,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_]')),
        LengthLimitingTextInputFormatter(FirestoreService.usernameMax),
        _LowerCaseFormatter(),
      ],
      decoration: InputDecoration(
        labelText: "Username",
        prefixIcon: const Icon(Icons.alternate_email_rounded),
        suffixIcon: suffix,
        helperText: helper,
        helperStyle: helperColor == null ? null : TextStyle(color: helperColor),
        errorText:
            status == UsernameStatus.taken ? "That username is already taken" : null,
      ),
      validator: (value) {
        String? formatError = FirestoreService.usernameFormatError(value ?? "");
        if (formatError != null) return formatError;
        if (status == UsernameStatus.taken) return "That username is already taken";
        return null;
      },
    );
  }
}

// Turns everything the user types into lowercase.
class _LowerCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toLowerCase());
  }
}
