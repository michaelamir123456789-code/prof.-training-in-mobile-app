// error_row.dart - a red error message with an icon
// (same look as the error on the login screen).
import 'package:flutter/material.dart';


class ErrorRow extends StatelessWidget {
// betal3a el message error w eh el required fields ely mawgoda fel form.
  final String message;
  const ErrorRow({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.error, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text(message, style: TextStyle(color: scheme.error)),
          ),
        ],
      ),
    );
  }
}
