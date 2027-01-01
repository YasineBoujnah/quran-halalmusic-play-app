import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../services/settings_service.dart';

/// Soft luminous ambient backdrop with a smooth base gradient and 3 gently
/// drifting radial bokeh orbs (emerald, gold, teal). Uses pure radial gradients
/// inside a [RepaintBoundary] for silky 60fps performance without heavy blur.
class GlassBackdrop extends StatefulWidget {
  const GlassBackdrop({
    super.key,
    required this.child,
    this.animate = true,
    this.enabled = true,
  });

  final Widget child;
  final bool animate;
  final bool enabled;

  @override
  State<GlassBackdrop> createState() => _GlassBackdropState();
}

class _GlassBackdropState extends State<GlassBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant GlassBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate ||
        oldWidget.enabled != widget.enabled) {
      _syncAnimationState();
    }
  }

  bool get _shouldAnimate {
    if (!widget.animate || !widget.enabled) return false;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) return false;
    // Prevent continuous ambient drift from hanging pumpAndSettle() in widget tests.
    final bindingType = WidgetsBinding.instance.runtimeType.toString();
    if (bindingType.contains('TestWidgetsFlutterBinding')) return false;
    return true;
  }

  void _syncAnimationState() {
    if (_shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return ColoredBox(
      color: p.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.enabled)
            RepaintBoundary(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _BokehBackdropPainter(
                        palette: p,
                        phase: _controller.value * math.pi * 2,
                      ),
                    );
                  },
                ),
              ),
            )
          else
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: p.isDark
                        ? [
                            const Color(0xFF0A1411),
                            p.background,
                            const Color(0xFF060A09),
                          ]
                        : [
                            const Color(0xFFF6FAF8),
                            p.background,
                            const Color(0xFFEBF2EE),
                          ],
                  ),
                ),
              ),
            ),
          widget.child,
        ],
      ),
    );
  }
}

class _BokehBackdropPainter extends CustomPainter {
  const _BokehBackdropPainter({required this.palette, required this.phase});

  final SakinahColors palette;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Smooth atmospheric base gradient (velvet obsidian-emerald dark / luminous alabaster-jade light)
    final baseGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: palette.isDark
          ? [
              const Color(0xFF0A1D17),
              const Color(0xFF050C0A),
              const Color(0xFF08191B),
            ]
          : [
              const Color(0xFFE7F4EE),
              const Color(0xFFF6FAF8),
              const Color(0xFFFBF5E7),
            ],
      stops: const [0.0, 0.50, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = baseGradient.createShader(rect));

    final maxDim = math.max(size.width, size.height);
    final isDark = palette.isDark;

    // Orb 1: Luminous emerald aurora (top-left drift)
    final orb1Center = Offset(
      size.width * (0.16 + 0.08 * math.sin(phase)),
      size.height * (0.10 + 0.05 * math.cos(phase)),
    );
    _drawOrb(
      canvas,
      center: orb1Center,
      radius: maxDim * 0.52,
      color: palette.orbPrimary,
      alpha: isDark ? 0.30 : 0.34,
    );

    // Orb 2: Warm champagne gold nebula (upper-right drift)
    final orb2Center = Offset(
      size.width * (0.90 + 0.06 * math.cos(phase + 1.2)),
      size.height * (0.30 + 0.07 * math.sin(phase * 0.9 + 0.6)),
    );
    _drawOrb(
      canvas,
      center: orb2Center,
      radius: maxDim * 0.44,
      color: palette.orbSecondary,
      alpha: isDark ? 0.20 : 0.30,
    );

    // Orb 3: Serene Haramain teal depth (lower-left drift)
    final orb3Center = Offset(
      size.width * (0.20 + 0.09 * math.sin(phase + 2.6)),
      size.height * (0.76 + 0.05 * math.cos(phase + 1.9)),
    );
    _drawOrb(
      canvas,
      center: orb3Center,
      radius: maxDim * 0.52,
      color: palette.orbTertiary,
      alpha: isDark ? 0.24 : 0.24,
    );

    // Orb 4: Soft emerald-gold glow (bottom-right balance)
    final orb4Center = Offset(
      size.width * (0.85 + 0.05 * math.cos(phase + 3.4)),
      size.height * (0.90 + 0.04 * math.sin(phase + 2.1)),
    );
    _drawOrb(
      canvas,
      center: orb4Center,
      radius: maxDim * 0.38,
      color: isDark ? palette.emerald : palette.orbPrimary,
      alpha: isDark ? 0.14 : 0.20,
    );
  }

  void _drawOrb(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
    required double alpha,
  }) {
    final shader = RadialGradient(
      colors: [
        color.withValues(alpha: alpha),
        color.withValues(alpha: alpha * 0.42),
        color.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.45, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _BokehBackdropPainter oldDelegate) {
    return oldDelegate.palette != palette || oldDelegate.phase != phase;
  }
}

/// Frosted translucent glass card with crisp hairline border and safe fallback
/// when [SettingsService.glassEnabled] is false or [blur] is 0.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 20,
    this.blur = 14,
    this.borderColor,
    this.fillColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blur;
  final Color? borderColor;
  final Color? fillColor;
  final VoidCallback? onTap;

  bool _isGlassEnabled(BuildContext context) {
    try {
      return Provider.of<SettingsService>(context).glassEnabled;
    } on ProviderNotFoundException {
      return true;
    } catch (_) {
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final glassOn = _isGlassEnabled(context) && blur > 0;
    final radius = BorderRadius.circular(borderRadius);
    final effectiveBorder = borderColor ?? p.glassBorder;
    final effectiveFill =
        fillColor ?? (glassOn ? p.glassFill : p.surface);

    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: effectiveFill,
        borderRadius: radius,
        border: Border.all(color: effectiveBorder, width: 1),
      ),
      child: child,
    );

    if (glassOn) {
      surface = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: surface,
        ),
      );
    } else {
      surface = ClipRRect(borderRadius: radius, child: surface);
    }

    if (!p.isDark) {
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0E2A21).withValues(alpha: 0.045),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: surface,
      );
    }

    if (onTap != null) {
      surface = AnimatedPressButton(onTap: onTap, child: surface);
    }

    if (margin != null) {
      return Padding(padding: margin!, child: surface);
    }
    return surface;
  }
}

/// Smooth spring-like scale press feedback wrapper with optional haptic click.
class AnimatedPressButton extends StatefulWidget {
  const AnimatedPressButton({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scaleDown = 0.96,
    this.duration,
    this.haptic = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scaleDown;
  final Duration? duration;
  final bool haptic;

  @override
  State<AnimatedPressButton> createState() => _AnimatedPressButtonState();
}

class _AnimatedPressButtonState extends State<AnimatedPressButton> {
  bool _pressed = false;

  bool _hapticsAllowed(BuildContext context) {
    if (!widget.haptic) return false;
    try {
      return Provider.of<SettingsService>(context, listen: false).hapticsEnabled;
    } on ProviderNotFoundException {
      return true;
    } catch (_) {
      return true;
    }
  }

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (_hapticsAllowed(context)) {
      HapticFeedback.selectionClick();
    }
    widget.onTap?.call();
  }

  void _handleLongPress() {
    if (_hapticsAllowed(context)) {
      HapticFeedback.lightImpact();
    }
    widget.onLongPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null || widget.onLongPress != null;
    if (!interactive) return widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap != null ? _handleTap : null,
      onLongPress: widget.onLongPress != null ? _handleLongPress : null,
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1.0,
        duration: widget.duration ?? const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
