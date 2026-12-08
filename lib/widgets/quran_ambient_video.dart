import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../core/theme/app_theme.dart';

/// Ambient visual backdrop theme for the Quran player.
enum QuranVideoTheme {
  galaxy(
    label: 'Galaxy',
    icon: Icons.auto_awesome_rounded,
    assetPath: 'assets/videos/galaxy.mp4',
  ),
  nature(
    label: 'Nature',
    icon: Icons.forest_rounded,
    assetPath: 'assets/videos/nature.mp4',
  ),
  earth(
    label: 'Earth',
    icon: Icons.public_rounded,
    assetPath: 'assets/videos/earth.mp4',
  ),
  classic(
    label: 'Classic',
    icon: Icons.image_outlined,
    assetPath: null,
  );

  const QuranVideoTheme({
    required this.label,
    required this.icon,
    required this.assetPath,
  });

  final String label;
  final IconData icon;
  final String? assetPath;
}

/// Looping muted background video player for Quran contemplation (Galaxy, Nature, Earth)
/// with an animated fallback canvas so transitions and desktop/test runs stay seamless.
class QuranAmbientVideoBackdrop extends StatefulWidget {
  const QuranAmbientVideoBackdrop({
    super.key,
    required this.theme,
    required this.accentColor,
    this.enableVideoPlayback = true,
  });

  final QuranVideoTheme theme;
  final Color accentColor;
  final bool enableVideoPlayback;

  @override
  State<QuranAmbientVideoBackdrop> createState() =>
      _QuranAmbientVideoBackdropState();
}

class _QuranAmbientVideoBackdropState extends State<QuranAmbientVideoBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fallbackController;
  VideoPlayerController? _videoController;
  bool _videoReady = false;

  bool get _supportsVideoPlatform {
    if (!widget.enableVideoPlayback) return false;
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  void initState() {
    super.initState();
    _fallbackController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat(reverse: true);
    _initVideoForTheme();
  }

  @override
  void didUpdateWidget(covariant QuranAmbientVideoBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.theme != widget.theme ||
        oldWidget.enableVideoPlayback != widget.enableVideoPlayback) {
      _initVideoForTheme();
    }
  }

  Future<void> _initVideoForTheme() async {
    final prev = _videoController;
    _videoController = null;
    if (mounted && _videoReady) {
      setState(() => _videoReady = false);
    }
    try {
      await prev?.dispose();
    } catch (_) {}

    final assetPath = widget.theme.assetPath;
    if (assetPath == null || !_supportsVideoPlatform) return;

    try {
      final controller = VideoPlayerController.asset(assetPath);
      _videoController = controller;
      await controller.initialize();
      if (!mounted || _videoController != controller) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (mounted && _videoController == controller) {
        setState(() => _videoReady = true);
      }
    } catch (_) {
      // Fallback animated painter remains visible if platform video isn't available.
      if (mounted) {
        setState(() => _videoReady = false);
      }
    }
  }

  @override
  void dispose() {
    final c = _videoController;
    _videoController = null;
    c?.dispose().catchError((_) {});
    _fallbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _videoController;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Fallback animated backdrop always present behind video
        AnimatedBuilder(
          animation: _fallbackController,
          builder: (_, _) => CustomPaint(
            painter: _AmbientFallbackPainter(
              progress: _fallbackController.value,
              theme: widget.theme,
              accentColor: widget.accentColor,
            ),
          ),
        ),
        if (_videoReady && controller != null && controller.value.isInitialized)
          AnimatedOpacity(
            opacity: _videoReady ? 0.85 : 0.0,
            duration: const Duration(milliseconds: 500),
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            ),
          ),
        // Readability scrim over video so player controls stay crisp
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.42),
                Colors.black.withValues(alpha: 0.34),
                AppTheme.background.withValues(alpha: 0.92),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}

class _AmbientFallbackPainter extends CustomPainter {
  const _AmbientFallbackPainter({
    required this.progress,
    required this.theme,
    required this.accentColor,
  });

  final double progress;
  final QuranVideoTheme theme;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final tint = switch (theme) {
      QuranVideoTheme.galaxy => const Color(0xFF4F46E5),
      QuranVideoTheme.nature => const Color(0xFF10B981),
      QuranVideoTheme.earth => const Color(0xFF0284C7),
      QuranVideoTheme.classic => accentColor,
    };

    final center = Offset(size.width / 2, size.height * 0.36);
    final glowPaint = Paint()
      ..color = tint.withValues(alpha: 0.14 + progress * 0.08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42);
    canvas.drawCircle(center, size.width * 0.38, glowPaint);

    if (theme == QuranVideoTheme.earth || theme == QuranVideoTheme.classic) {
      final orbitPaint = Paint()
        ..color = AppTheme.gold.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate((progress - 0.5) * 0.25);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.9,
          height: size.width * 0.44,
        ),
        orbitPaint,
      );
      canvas.restore();
    }

    for (var i = 0; i < 48; i++) {
      final x = ((i * 73 + 19) % 101) / 101 * size.width;
      final y = ((i * 37 + 13) % 103) / 103 * size.height;
      final twinkle = (sin(progress * 2 * pi + i * 0.61) + 1) / 2;
      final radius = 0.7 + (i % 3) * 0.5;
      final particlePaint = Paint()
        ..color = (theme == QuranVideoTheme.nature
                ? AppTheme.emeraldSoft
                : Colors.white)
            .withValues(alpha: 0.16 + twinkle * 0.45);
      canvas.drawCircle(Offset(x, y), radius, particlePaint);
    }
  }

  @override
  bool shouldRepaint(_AmbientFallbackPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.theme != theme ||
      oldDelegate.accentColor != accentColor;
}
