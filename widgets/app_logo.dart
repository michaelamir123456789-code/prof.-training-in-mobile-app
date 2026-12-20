// app_logo.dart - the logo of the app (Branding).
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// staticless 3lshan howa mesh bet8ayar mawgod fi kol el screens (static)
class AppLogo extends StatelessWidget {
  final double size; // el size of the logo (width and height). Default = 80.
  const AppLogo({super.key, this.size = 80});

// be descibe hay build eh.(read the theme colors (primary, tertiary, onPrimary, etc.) so the logo matches the app.)
  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;

// container 3lshan el logo yeb2a feh gradient w border radius w glow.
    return Container(
      width: size, 
      height: size,
      decoration: BoxDecoration(
        // A soft gradient between 2 colors of the theme.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.tertiary],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        // A small glow under the logo.
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.35),
            blurRadius: size * 0.3,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: Icon(
        AppBranding.logoIcon,
        color: scheme.onPrimary,
        size: size * 0.55,
      ),
    );
  }
}

// A tappable logo: 3lshan lama yedos 3ala el logo yeraga3 lel home screen. 
// be fdl ye pop kol el screens el mawgoda le7ad ma yewsal lel home screen (the first screen in the stack).
class LogoButton extends StatelessWidget {
  final double size;
  final bool showName; // show the app name next to the logo?

  const LogoButton({super.key, this.size = 36, this.showName = true});

  @override
  Widget build(BuildContext context) {
    TextTheme text = Theme.of(context).textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.popUntil(context, (route) => route.isFirst),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(size: size),
            if (showName) ...[
              const SizedBox(width: 12),
              Text(AppBranding.appName, style: text.titleLarge),
            ],
          ],
        ),
      ),
    );
  }
}
