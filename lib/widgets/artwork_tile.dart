import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';

/// Geometric Islamic-inspired gradient artwork card with optional Arabic calligraphy.
class ArtworkTile extends StatelessWidget {
  const ArtworkTile({
    super.key,
    required this.kind,
    required this.accentColor,
    this.secondaryColor,
    this.size = 56,
    this.borderRadius = 10,
    this.arabicText,
    this.badgeText,
    this.isPlaying = false,
  });

  final AudioKind kind;
  final Color accentColor;
  final Color? secondaryColor;
  final double size;
  final double borderRadius;
  final String? arabicText;
  final String? badgeText;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final darkShade = secondaryColor ??
        Color.lerp(accentColor, Colors.black, 0.65) ??
        AppTheme.surface;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: 0.92),
            darkShade,
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.22),
            blurRadius: size > 100 ? 20 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Subtle geometric diamond ornament
          Positioned(
            right: -size * 0.14,
            bottom: -size * 0.14,
            child: Transform.rotate(
              angle: 0.785,
              child: Container(
                width: size * 0.55,
                height: size * 0.55,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * 0.08),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          if (arabicText != null && arabicText!.isNotEmpty && size >= 100)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.1),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    kind == AudioKind.quran
                        ? Icons.menu_book_rounded
                        : Icons.music_note_rounded,
                    color: AppTheme.goldSoft,
                    size: size * 0.22,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    arabicText!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: (size * 0.125).clamp(12, 22),
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            )
          else
            Icon(
              kind == AudioKind.quran
                  ? Icons.menu_book_rounded
                  : Icons.graphic_eq_rounded,
              color: Colors.white.withValues(alpha: 0.92),
              size: size * 0.42,
            ),
          if (badgeText != null && size >= 110)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText!,
                  style: const TextStyle(
                    color: AppTheme.goldSoft,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          if (isPlaying)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(borderRadius),
                ),
                child: const Icon(
                  Icons.equalizer_rounded,
                  color: AppTheme.emerald,
                  size: 26,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
