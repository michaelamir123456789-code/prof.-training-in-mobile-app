// option_button.dart - a button that can be "selected".
// Used for the filters (home) and for Type / Status (add screen).
import 'package:flutter/material.dart';

class OptionButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const OptionButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor:
            selected ? scheme.primary : scheme.surfaceContainerHighest,
        foregroundColor: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
      ),
      onPressed: onTap,
      child: Text(label),
    );
  }
}
