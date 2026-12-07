import 'package:flutter/material.dart';

/// Spotify-inspired dark luxury palette with Islamic emerald and warm gold accents.
class AppTheme {
  AppTheme._();

  static const Color background = Color(0xFF0A0F0D);
  static const Color surface = Color(0xFF121A16);
  static const Color surfaceElevated = Color(0xFF1A2520);
  static const Color surfaceHighlight = Color(0xFF23322B);

  static const Color emerald = Color(0xFF1DB954);
  static const Color emeraldSoft = Color(0xFF10B981);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldSoft = Color(0xFFE6C86E);

  static const Color textPrimary = Color(0xFFF4F7F5);
  static const Color textSecondary = Color(0xFF9EB0A6);
  static const Color textMuted = Color(0xFF6B7D73);
  static const Color divider = Color(0xFF223029);
  static const Color error = Color(0xFFEF5350);

  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: emerald,
        secondary: gold,
        surface: surface,
        error: error,
        onPrimary: Colors.black,
        onSecondary: Colors.black,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: textPrimary,
        centerTitle: false,
      ),
      cardColor: surface,
      dividerColor: divider,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: const TextStyle(color: textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF0E1512),
        selectedItemColor: emerald,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: emerald,
        inactiveTrackColor: surfaceHighlight,
        thumbColor: textPrimary,
        overlayColor: emerald.withValues(alpha: 0.2),
        trackHeight: 3.5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      textTheme: base.textTheme.copyWith(
        headlineMedium: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        titleLarge: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: const TextStyle(
          color: textSecondary,
        ),
      ),
    );
  }
}
