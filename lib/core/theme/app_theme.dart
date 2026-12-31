import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Sakinah OLED dark luxury design system:
/// deep obsidian-pine surfaces, luminous jade emerald, and warm champagne gold.
class AppTheme {
  AppTheme._();

  // OLED-optimized surfaces (near-true black without scroll smear)
  static const Color background = Color(0xFF070B0A);
  static const Color surface = Color(0xFF101715);
  static const Color surfaceElevated = Color(0xFF16201D);
  static const Color surfaceHighlight = Color(0xFF202E29);

  // Luminous jade emerald + warm champagne gold accents
  static const Color emerald = Color(0xFF22C58B);
  static const Color emeraldSoft = Color(0xFF34D399);
  static const Color gold = Color(0xFFE2C275);
  static const Color goldSoft = Color(0xFFF3DDA2);

  // High-contrast readable ink hierarchy (avoids harsh pure white glare)
  static const Color textPrimary = Color(0xFFF2F6F4);
  static const Color textSecondary = Color(0xFF97A8A0);
  static const Color textMuted = Color(0xFF62736B);
  static const Color divider = Color(0xFF1C2824);
  static const Color error = Color(0xFFF06464);

  /// Standard smooth transition curve & durations across Sakinah.
  static const Curve smoothCurve = Curves.easeOutCubic;
  static const Duration fastMotion = Duration(milliseconds: 180);
  static const Duration mediumMotion = Duration(milliseconds: 280);

  /// Creates a silky fade + gentle slide page route.
  static PageRoute<T> smoothRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: mediumMotion,
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.045),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Creates a fluid vertical slide-up route for full-screen modals like the player.
  static PageRoute<T> modalRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      opaque: false,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutQuart,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.75, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: background,
      splashFactory: InkSparkle.splashFactory,
      colorScheme: const ColorScheme.dark(
        primary: emerald,
        secondary: gold,
        surface: surface,
        error: error,
        onPrimary: Color(0xFF04130D),
        onSecondary: Color(0xFF141005),
        onSurface: textPrimary,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: textPrimary,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardColor: surface,
      dividerColor: divider,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF0B110F),
        selectedItemColor: emerald,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: emerald,
        inactiveTrackColor: surfaceHighlight,
        thumbColor: textPrimary,
        overlayColor: emerald.withValues(alpha: 0.2),
        trackHeight: 3.2,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      textTheme: base.textTheme.copyWith(
        headlineMedium: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
        titleLarge: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 19,
          letterSpacing: -0.3,
        ),
        titleMedium: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: const TextStyle(color: textSecondary),
      ),
    );
  }
}
