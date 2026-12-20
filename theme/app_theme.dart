// app_theme.dart - the colors, the branding and the Theme of the whole app.
// Instead of styling every widget by hand, we define everything ONCE here
// (Theming lecture), so every screen looks the same.
import 'package:flutter/material.dart';

// ---------------------------------------------------------------- COLORS
// Rule from the lecture: choose ONE main color (the seed) and let Flutter
// build the rest of the colors from it. We only add the colors that have a
// special meaning in our app (the 3 statuses and the stars).
class AppColors {
  // The ONE main color of the app (brand color).
  static const Color seed = Colors.deepPurple;

  // Status colors
  static const Color watchlist = Colors.amber;
  static const Color watching = Colors.lightBlue;
  static const Color watched = Colors.green;

  // Rating stars
  static const Color star = Colors.amber;

  // A very dark background (darker than the cards, so the cards stand out).
  static const Color background = Color(0xFF110F17);

  // Returns the color that matches a status.
  static Color statusColor(String status) {
    if (status == "Watched") return watched;
    if (status == "Watching") return watching;
    return watchlist;
  }
}

// ---------------------------------------------------------------- BRANDING
// The identity of our app: name + slogan + logo icon.
class AppBranding {
  static const String appName = "WatchMate";
  static const String tagline = "Track everything you watch";
  static const IconData logoIcon = Icons.movie_filter_rounded;
}

// ---------------------------------------------------------------- THEME
// ThemeData controls the visual style of the app (colors, text, buttons...).
class AppTheme {
  static ThemeData get dark {
    // 1. COLORS: Flutter creates a full color scheme from one seed color
    //    (primary, secondary, surface, error ...).
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,

      // 2. TYPOGRAPHY: the text styles of the app.
      //    headlineLarge = app title, titleLarge = screen title,
      //    titleMedium = section title, bodyMedium = normal text,
      //    bodySmall = caption.
      textTheme: TextTheme(
        headlineLarge: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
        headlineMedium: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        titleLarge: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        bodyMedium: const TextStyle(fontSize: 16),
        bodySmall: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
      ),

      // 3. COMPONENTS
      // App bar
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),

      // Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      // Text buttons (Cancel, Forgot password ...)
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      // Cards
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),

      // Text fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),

      // Dialogs (example: "Delete this title?")
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),

      // Message shown at the bottom of the screen
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
