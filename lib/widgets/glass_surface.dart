import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../services/settings_service.dart';

/// Soft luminous ambient backdrop with a smooth base gradient and delicate
/// radial bokeh orbs (emerald, gold, teal). Painted once inside a
/// [RepaintBoundary] so scrolling content never triggers 60fps BackdropFilter
/// invalidations across the GPU pipeline.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({
    super.key,
    required this.child,
    this.animate = false,
    this.enabled = true,
  });

  final Widget child;
  final bool animate;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return ColoredBox(
      color: p.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: IgnorePointer(
              child: enabled
                  ? CustomPaint(
                      painter: _BokehBackdropPainter(
                        palette: p,
                        phase: 0.65,
                      ),
                    )
                  : DecoratedBox(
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
                                  const Color(0xFFF6FBF8),
                                  p.background,
                                  const Color(0xFFFFFFFF),
                                ],
                        ),
                      ),
                    ),
            ),
          ),
          widgetChild(child),
        ],
      ),
    );
  }

  Widget widgetChild(Widget c) => c;
}

class _BokehBackdropPainter extends CustomPainter {
  const _BokehBackdropPainter({required this.palette, required this.phase});

  final SakinahColors palette;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Smooth atmospheric base gradient (velvet obsidian-emerald dark / crisp porcelain-alabaster light)
    final baseGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: palette.isDark
          ? const [
              Color(0xFF0A1D17),
              Color(0xFF050C0A),
              Color(0xFF08191B),
            ]
          : const [
              Color(0xFFF7FAF8),
              Color(0xFFF2F7F4),
              Color(0xFFEEF4F1),
            ],
      stops: const [0.0, 0.52, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = baseGradient.createShader(rect));

    final maxDim = math.max(size.width, size.height);
    final isDark = palette.isDark;

    // Orb 1: Luminous emerald aurora (top-left)
    final orb1Center = Offset(
      size.width * (0.16 + 0.08 * math.sin(phase)),
      size.height * (0.10 + 0.05 * math.cos(phase)),
    );
    _drawOrb(
      canvas,
      center: orb1Center,
      radius: maxDim * 0.48,
      color: isDark ? palette.orbPrimary : const Color(0xFF6EE7B7),
      alpha: isDark ? 0.28 : 0.11,
    );

    // Orb 2: Warm sunlit champagne gold (upper-right)
    final orb2Center = Offset(
      size.width * (0.90 + 0.06 * math.cos(phase + 1.2)),
      size.height * (0.28 + 0.07 * math.sin(phase * 0.9 + 0.6)),
    );
    _drawOrb(
      canvas,
      center: orb2Center,
      radius: maxDim * 0.40,
      color: isDark ? palette.orbSecondary : const Color(0xFFFCD34D),
      alpha: isDark ? 0.18 : 0.09,
    );

    // Orb 3: Serene teal depth (lower-left)
    final orb3Center = Offset(
      size.width * (0.20 + 0.09 * math.sin(phase + 2.6)),
      size.height * (0.76 + 0.05 * math.cos(phase + 1.9)),
    );
    _drawOrb(
      canvas,
      center: orb3Center,
      radius: maxDim * 0.44,
      color: isDark ? palette.orbTertiary : const Color(0xFF5EEAD4),
      alpha: isDark ? 0.22 : 0.08,
    );

    // Orb 4: Soft emerald balance (bottom-right)
    final orb4Center = Offset(
      size.width * (0.85 + 0.05 * math.cos(phase + 3.4)),
      size.height * (0.90 + 0.04 * math.sin(phase + 2.1)),
    );
    _drawOrb(
      canvas,
      center: orb4Center,
      radius: maxDim * 0.34,
      color: isDark ? palette.emerald : const Color(0xFF6EE7B7),
      alpha: isDark ? 0.12 : 0.07,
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
        color.withValues(alpha: alpha * 0.40),
        color.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.48, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _BokehBackdropPainter oldDelegate) {
    return oldDelegate.palette != palette || oldDelegate.phase != phase;
  }
}

/// Frosted translucent glass card with crisp hairline border and safe fallback
/// when [SettingsService.glassEnabled] is false or [blur] is 0. Active blur is
/// capped at 10px for smooth 120fps scrolling on Android GPUs.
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
    final effectiveBlur = blur.clamp(0.0, 10.0);
    final glassOn = _isGlassEnabled(context) && effectiveBlur > 0;
    final radius = BorderRadius.circular(borderRadius);
    final effectiveBorder =
        borderColor ?? (p.isDark ? p.glassBorder : const Color(0x1F0C2B22));
    final effectiveFill =
        fillColor ??
        (p.isDark
            ? (glassOn ? p.glassFill : p.surface)
            : const Color(0xF7FFFFFF));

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
          filter: ImageFilter.blur(
            sigmaX: effectiveBlur,
            sigmaY: effectiveBlur,
          ),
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
              color: const Color(0xFF0E2A21).withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 5),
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

/// Compact circular frosted-glass icon button used across headers.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 38,
    this.iconSize = 19,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return AnimatedPressButton(
      scaleDown: 0.92,
      haptic: true,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: p.glassFill,
          shape: BoxShape.circle,
          border: Border.all(color: p.glassBorder),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: iconSize,
          color: color ?? p.textPrimary,
        ),
      ),
    );
  }
}

