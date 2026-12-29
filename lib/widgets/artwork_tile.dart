import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';

/// Geometric Islamic-inspired cover card backed by local editorial artwork.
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
    this.imageAsset,
    this.isPlaying = false,
  });

  final AudioKind kind;
  final Color accentColor;
  final Color? secondaryColor;
  final double size;
  final double borderRadius;
  final String? arabicText;
  final String? badgeText;
  final String? imageAsset;
  final bool isPlaying;

  String get _resolvedAsset =>
      imageAsset ??
      (kind == AudioKind.quran
          ? 'assets/images/quran_cover.jpg'
          : 'assets/images/halal_music_cover.jpg');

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
          color: Colors.white.withValues(alpha: 0.16),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            Image.asset(
              _resolvedAsset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            // Moody readability scrim over photographic cover
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.2),
                    Colors.black.withValues(alpha: size >= 100 ? 0.62 : 0.35),
                  ],
                ),
              ),
            ),
            if (arabicText != null && arabicText!.isNotEmpty && size >= 100)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: size * 0.1),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      arabicText!,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: (size * 0.125).clamp(12, 22),
                        height: 1.25,
                        shadows: const [
                          Shadow(
                            color: Colors.black87,
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: size * 0.08),
                  ],
                ),
              ),
            if (badgeText != null && size >= 110)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.58),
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
              Container(
                color: Colors.black.withValues(alpha: 0.45),
                child: const Center(
                  child: Icon(
                    Icons.equalizer_rounded,
                    color: AppTheme.emerald,
                    size: 26,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
