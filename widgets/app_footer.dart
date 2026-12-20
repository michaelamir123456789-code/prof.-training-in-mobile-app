// app_footer.dart: el footer el ta7t fel app (logo + app name + tagline). Appears on every screen.
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// stateless 3lshan howa mesh bet8ayar mawgod fi kol el screens (static)
class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

// be descibe hay build eh. w el colors w el padding.
  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;
// w 3amal container 3lshan el footer yeb2a feh background color w border
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      // SafeArea keeps the text above the phone's bottom bar.
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(AppBranding.logoIcon, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                "${AppBranding.appName}  ·  ${AppBranding.tagline}",
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
