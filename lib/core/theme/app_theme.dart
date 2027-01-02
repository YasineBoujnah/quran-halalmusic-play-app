import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Semantic theme palette extension for Sakinah's obsidian-pine OLED dark glass
/// and serene alabaster-sage porcelain light themes.
@immutable
class SakinahColors extends ThemeExtension<SakinahColors> {
  const SakinahColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceHighlight,
    required this.glassFill,
    required this.glassBorder,
    required this.emerald,
    required this.emeraldSoft,
    required this.gold,
    required this.goldSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.error,
    required this.orbPrimary,
    required this.orbSecondary,
    required this.orbTertiary,
    required this.navBarFill,
    required this.onAccent,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceHighlight;
  final Color glassFill;
  final Color glassBorder;
  final Color emerald;
  final Color emeraldSoft;
  final Color gold;
  final Color goldSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color divider;
  final Color error;
  final Color orbPrimary;
  final Color orbSecondary;
  final Color orbTertiary;
  final Color navBarFill;
  final Color onAccent;
  final bool isDark;

  @override
  SakinahColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceHighlight,
    Color? glassFill,
    Color? glassBorder,
    Color? emerald,
    Color? emeraldSoft,
    Color? gold,
    Color? goldSoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? divider,
    Color? error,
    Color? orbPrimary,
    Color? orbSecondary,
    Color? orbTertiary,
    Color? navBarFill,
    Color? onAccent,
    bool? isDark,
  }) {
    return SakinahColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceHighlight: surfaceHighlight ?? this.surfaceHighlight,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      emerald: emerald ?? this.emerald,
      emeraldSoft: emeraldSoft ?? this.emeraldSoft,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      divider: divider ?? this.divider,
      error: error ?? this.error,
      orbPrimary: orbPrimary ?? this.orbPrimary,
      orbSecondary: orbSecondary ?? this.orbSecondary,
      orbTertiary: orbTertiary ?? this.orbTertiary,
      navBarFill: navBarFill ?? this.navBarFill,
      onAccent: onAccent ?? this.onAccent,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  SakinahColors lerp(ThemeExtension<SakinahColors>? other, double t) {
    if (other is! SakinahColors) return this;
    return SakinahColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceHighlight:
          Color.lerp(surfaceHighlight, other.surfaceHighlight, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      emerald: Color.lerp(emerald, other.emerald, t)!,
      emeraldSoft: Color.lerp(emeraldSoft, other.emeraldSoft, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      error: Color.lerp(error, other.error, t)!,
      orbPrimary: Color.lerp(orbPrimary, other.orbPrimary, t)!,
      orbSecondary: Color.lerp(orbSecondary, other.orbSecondary, t)!,
      orbTertiary: Color.lerp(orbTertiary, other.orbTertiary, t)!,
      navBarFill: Color.lerp(navBarFill, other.navBarFill, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// Sakinah dual-mode luxury design system:
/// obsidian-pine OLED dark glass and warm serene alabaster-sage porcelain light.
class AppTheme {
  AppTheme._();

  // Existing static dark color constants (kept for backward compatibility)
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

  /// Obsidian-pine OLED dark glass palette.
  static const SakinahColors dark = SakinahColors(
    background: Color(0xFF060B0A),
    surface: Color(0xFF0F1815),
    surfaceElevated: Color(0xFF15221E),
    surfaceHighlight: Color(0xFF1F302A),
    glassFill: Color(0x94101A17), // #101A17 @ ~0.58 alpha
    glassBorder: Color(0x1EFFFFFF),
    emerald: Color(0xFF22C58B),
    emeraldSoft: Color(0xFF34D399),
    gold: Color(0xFFE2C275),
    goldSoft: Color(0xFFF3DDA2),
    textPrimary: Color(0xFFF2F6F4),
    textSecondary: Color(0xFF97A8A0),
    textMuted: Color(0xFF62736B),
    divider: Color(0xFF1C2824),
    error: Color(0xFFF06464),
    orbPrimary: Color(0xFF1B9E70),
    orbSecondary: Color(0xFFC9A64D),
    orbTertiary: Color(0xFF0E7490),
    navBarFill: Color(0xCC0B1311),
    onAccent: Color(0xFF04130D),
    isDark: true,
  );

  /// Warm serene alabaster-sage porcelain light palette.
  static const SakinahColors light = SakinahColors(
    background: Color(0xFFF4FAF7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEBF4EF),
    surfaceHighlight: Color(0xFFDCEAE3),
    glassFill: Color(0xEBFFFFFF), // Crisp pearl-white translucent glass
    glassBorder: Color(0x180D2B22), // Delicate hairline forest border
    emerald: Color(0xFF0A875D),
    emeraldSoft: Color(0xFF10B981),
    gold: Color(0xFFA87612),
    goldSoft: Color(0xFFC89B3C),
    textPrimary: Color(0xFF0A1F18),
    textSecondary: Color(0xFF3E5950),
    textMuted: Color(0xFF6B8179),
    divider: Color(0xFFD7E5DE),
    error: Color(0xFFD64545),
    orbPrimary: Color(0xFF86EFAC),
    orbSecondary: Color(0xFFFDE68A),
    orbTertiary: Color(0xFF99F6E4),
    navBarFill: Color(0xE6FFFFFF),
    onAccent: Color(0xFFFFFFFF),
    isDark: false,
  );

  /// Resolves the active [SakinahColors] palette from [context].
  static SakinahColors palette(BuildContext context) =>
      Theme.of(context).extension<SakinahColors>() ?? dark;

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

  static const PageTransitionsTheme _pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    },
  );

  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    const p = dark;
    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      splashFactory: InkSparkle.splashFactory,
      extensions: const [dark],
      colorScheme: ColorScheme.dark(
        primary: p.emerald,
        secondary: p.gold,
        surface: p.surface,
        error: p.error,
        onPrimary: p.onAccent,
        onSecondary: const Color(0xFF141005),
        onSurface: p.textPrimary,
      ),
      pageTransitionsTheme: _pageTransitions,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: p.textPrimary,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardColor: p.surface,
      dividerColor: p.divider,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.surfaceElevated,
        contentTextStyle: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: const Color(0xFF0B110F),
        selectedItemColor: p.emerald,
        unselectedItemColor: p.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.emerald,
        inactiveTrackColor: p.surfaceHighlight,
        thumbColor: p.textPrimary,
        overlayColor: p.emerald.withValues(alpha: 0.2),
        trackHeight: 3.2,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.onAccent;
          return p.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.emerald;
          return p.surfaceHighlight;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return p.glassBorder;
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.glassBorder),
        ),
        titleTextStyle: TextStyle(
          color: p.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        contentTextStyle: TextStyle(
          color: p.textSecondary,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      textTheme: base.textTheme.copyWith(
        headlineMedium: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
        titleLarge: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 19,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(color: p.textSecondary),
      ),
    );
  }

  static ThemeData lightTheme() {
    final base = ThemeData.light(useMaterial3: true);
    const p = light;
    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      splashFactory: InkSparkle.splashFactory,
      extensions: const [light],
      colorScheme: ColorScheme.light(
        primary: p.emerald,
        secondary: p.gold,
        surface: p.surface,
        error: p.error,
        onPrimary: p.onAccent,
        onSecondary: const Color(0xFFFFFFFF),
        onSurface: p.textPrimary,
      ),
      pageTransitionsTheme: _pageTransitions,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: p.textPrimary,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardColor: p.surface,
      dividerColor: p.divider,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF142A23),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF2F7F4),
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: p.surface,
        selectedItemColor: p.emerald,
        unselectedItemColor: p.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.emerald,
        inactiveTrackColor: p.surfaceHighlight,
        thumbColor: p.emerald,
        overlayColor: p.emerald.withValues(alpha: 0.16),
        trackHeight: 3.2,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return p.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.emerald;
          return p.surfaceHighlight;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return p.glassBorder;
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.glassBorder),
        ),
        titleTextStyle: TextStyle(
          color: p.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        contentTextStyle: TextStyle(
          color: p.textSecondary,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      textTheme: base.textTheme.copyWith(
        headlineMedium: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
        titleLarge: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 19,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(color: p.textSecondary),
      ),
    );
  }
}
