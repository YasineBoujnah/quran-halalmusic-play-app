import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';

/// Performance-optimized, theme-aware artwork card with device-pixel
/// downsampling, centered framing for portraits & covers, and crisp scrim.
class ArtworkTile extends StatelessWidget {
  const ArtworkTile({
    super.key,
    required this.kind,
    required this.accentColor,
    this.secondaryColor,
    this.size = 56,
    this.borderRadius = 12,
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
    final p = AppTheme.palette(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodedPx = (size * dpr).round().clamp(64, 720);
    final darkShade =
        secondaryColor ??
        Color.lerp(accentColor, Colors.black, 0.68) ??
        p.surface;

    return RepaintBoundary(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accentColor.withValues(alpha: 0.88), darkShade],
          ),
          border: Border.all(
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.12)
                : p.glassBorder,
            width: 0.9,
          ),
          boxShadow: size >= 72
              ? [
                  BoxShadow(
                    color: p.isDark
                        ? Colors.black.withValues(alpha: 0.34)
                        : accentColor.withValues(alpha: 0.16),
                    blurRadius: size >= 110 ? 18 : 10,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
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
                alignment: Alignment.center,
                cacheWidth: decodedPx,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.06),
                      Colors.black.withValues(
                        alpha: size >= 110 ? 0.52 : 0.18,
                      ),
                    ],
                  ),
                ),
              ),
              if (arabicText != null && arabicText!.isNotEmpty && size >= 110)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: size * 0.09),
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
                          fontSize: (size * 0.12).clamp(12, 20),
                          height: 1.22,
                          shadows: const [
                            Shadow(color: Colors.black87, blurRadius: 8),
                          ],
                        ),
                      ),
                      SizedBox(height: size * 0.08),
                    ],
                  ),
                ),
              if (isPlaying)
                ColoredBox(
                  color: Colors.black.withValues(alpha: 0.42),
                  child: Center(
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      color: p.emerald,
                      size: 24,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
