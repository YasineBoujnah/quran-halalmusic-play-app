import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../core/theme/app_theme.dart';

/// High-resolution ambient visual backdrop themes for the Quran player.
enum QuranVideoTheme {
  haramain(
    label: 'Haramain',
    icon: Icons.mosque_rounded,
    assetPath: null,
    backgroundImageAsset: 'assets/images/quran_bg_haramain.jpg',
  ),
  galaxy(
    label: 'Galaxy',
    icon: Icons.auto_awesome_rounded,
    assetPath: 'assets/videos/galaxy.mp4',
    backgroundImageAsset: 'assets/images/quran_bg_galaxy.jpg',
  ),
  nature(
    label: 'Nature',
    icon: Icons.forest_rounded,
    assetPath: 'assets/videos/nature.mp4',
    backgroundImageAsset: 'assets/images/quran_bg_nature.jpg',
  ),
  earth(
    label: 'Earth',
    icon: Icons.public_rounded,
    assetPath: 'assets/videos/earth.mp4',
    backgroundImageAsset: 'assets/images/quran_bg_earth.jpg',
  ),
  classic(
    label: 'Reciter',
    icon: Icons.portrait_rounded,
    assetPath: null,
    backgroundImageAsset: null,
  );

  const QuranVideoTheme({
    required this.label,
    required this.icon,
    required this.assetPath,
    required this.backgroundImageAsset,
  });

  final String label;
  final IconData icon;
  final String? assetPath;
  final String? backgroundImageAsset;
}

/// GPU-friendly HD atmospheric backdrop wrapped in a RepaintBoundary with
/// screen-width downsampling and subtle Ken Burns drift.
class QuranAmbientVideoBackdrop extends StatefulWidget {
  const QuranAmbientVideoBackdrop({
    super.key,
    required this.theme,
    required this.accentColor,
    this.fallbackImageAsset,
    this.enableVideoPlayback = true,
    this.isActive = true,
  });

  final QuranVideoTheme theme;
  final Color accentColor;
  final String? fallbackImageAsset;
  final bool enableVideoPlayback;
  final bool isActive;

  @override
  State<QuranAmbientVideoBackdrop> createState() =>
      _QuranAmbientVideoBackdropState();
}

class _QuranAmbientVideoBackdropState extends State<QuranAmbientVideoBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;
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
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (widget.isActive) {
      _ambientController.repeat(reverse: true);
    }
    _initVideoForTheme();
  }

  @override
  void didUpdateWidget(covariant QuranAmbientVideoBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        _ambientController.repeat(reverse: true);
        _videoController?.play();
      } else {
        _ambientController.stop();
        _videoController?.pause();
      }
    }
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
      if (widget.isActive) {
        await controller.play();
      }
      if (mounted && _videoController == controller) {
        setState(() => _videoReady = true);
      }
    } catch (_) {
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
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _videoController;
    final photoAsset =
        widget.theme.backgroundImageAsset ?? widget.fallbackImageAsset;
    final isPortraitBlur =
        widget.theme == QuranVideoTheme.classic && photoAsset != null;
    final decodeWidth = (MediaQuery.sizeOf(context).width *
            MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(480, 1280);

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photoAsset != null)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              child: AnimatedBuilder(
                key: ValueKey<String>('${widget.theme.name}:$photoAsset'),
                animation: _ambientController,
                builder: (_, child) {
                  final scale = 1.03 + (_ambientController.value * 0.05);
                  final offsetY = (_ambientController.value - 0.5) * 10;
                  return Transform.translate(
                    offset: Offset(0, offsetY),
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
                child: isPortraitBlur
                    ? ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Image.asset(
                          photoAsset,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          cacheWidth: 360,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      )
                    : Image.asset(
                        photoAsset,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        cacheWidth: decodeWidth,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
              ),
            ),
          if (_videoReady && controller != null && controller.value.isInitialized)
            AnimatedOpacity(
              opacity: 0.88,
              duration: const Duration(milliseconds: 450),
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
          AnimatedBuilder(
            animation: _ambientController,
            builder: (_, _) => CustomPaint(
              painter: _AmbientShimmerPainter(
                progress: _ambientController.value,
                theme: widget.theme,
                accentColor: widget.accentColor,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.3, 0.62, 1.0],
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.black.withValues(alpha: 0.14),
                  Colors.black.withValues(alpha: 0.56),
                  AppTheme.background.withValues(alpha: 0.97),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmbientShimmerPainter extends CustomPainter {
  const _AmbientShimmerPainter({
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
      QuranVideoTheme.haramain => AppTheme.gold,
      QuranVideoTheme.galaxy => const Color(0xFF38BDF8),
      QuranVideoTheme.nature => const Color(0xFF22C58B),
      QuranVideoTheme.earth => const Color(0xFF0EA5E9),
      QuranVideoTheme.classic => accentColor,
    };

    final center = Offset(size.width / 2, size.height * 0.28);
    final glowPaint = Paint()
      ..color = tint.withValues(alpha: 0.08 + progress * 0.05)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42);
    canvas.drawCircle(center, size.width * 0.32, glowPaint);

    for (var i = 0; i < 18; i++) {
      final x = ((i * 73 + 19) % 101) / 101 * size.width;
      final y = ((i * 37 + 13) % 103) / 103 * (size.height * 0.60);
      final twinkle = (sin(progress * 2 * pi + i * 0.7) + 1) / 2;
      final radius = 0.7 + (i % 3) * 0.4;
      final particlePaint = Paint()
        ..color = (theme == QuranVideoTheme.haramain
                ? AppTheme.goldSoft
                : Colors.white)
            .withValues(alpha: 0.08 + twinkle * 0.26);
      canvas.drawCircle(Offset(x, y), radius, particlePaint);
    }
  }

  @override
  bool shouldRepaint(_AmbientShimmerPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.theme != theme ||
      oldDelegate.accentColor != accentColor;
}
