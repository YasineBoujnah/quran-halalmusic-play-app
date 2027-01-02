import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../services/qibla_compass_service.dart';
import 'glass_surface.dart';

/// Luxury Liquid-Glass live Qibla compass card with smooth sensor rotation,
/// golden Kaaba pointer, emerald ±5° alignment glow + haptic pulse, and
/// Dark/Light + English/Arabic support.
class QiblaCompassCard extends StatefulWidget {
  const QiblaCompassCard({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.cityName,
    this.headingStreamOverride,
  });

  final double latitude;
  final double longitude;
  final String cityName;
  final Stream<double>? headingStreamOverride;

  @override
  State<QiblaCompassCard> createState() => _QiblaCompassCardState();
}

class _QiblaCompassCardState extends State<QiblaCompassCard> {
  static const double _alignmentToleranceDeg = 5.0;

  StreamSubscription<double>? _sub;
  double? _heading;
  bool _wasAligned = false;

  double get _qiblaBearing =>
      QiblaCompassService.calculateQiblaBearing(widget.latitude, widget.longitude);

  double get _distanceKm =>
      QiblaCompassService.distanceToMakkahKm(widget.latitude, widget.longitude);

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant QiblaCompassCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.headingStreamOverride != widget.headingStreamOverride) {
      _sub?.cancel();
      _heading = null;
      _wasAligned = false;
      _subscribe();
    }
  }

  void _subscribe() {
    final stream =
        widget.headingStreamOverride ?? QiblaCompassService.headingStream();
    _sub = stream.listen(
      (deg) {
        if (!mounted) return;
        final normalized = (deg % 360.0 + 360.0) % 360.0;
        final diff = QiblaCompassService.angularDifference(
          normalized,
          _qiblaBearing,
        );
        final aligned = diff.abs() <= _alignmentToleranceDeg;
        if (aligned && !_wasAligned) {
          HapticFeedback.heavyImpact();
        }
        _wasAligned = aligned;
        setState(() => _heading = normalized);
      },
      onError: (_) {
        // Keep static compass visible cleanly if sensor errors.
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _sub = null;
    super.dispose();
  }

  String _formatDistance(double km, AppStrings s) {
    final rounded = km.round();
    final formatted = rounded.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );
    return s.pick('$formatted km to Makkah', '$formatted كم إلى مكة');
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final qibla = _qiblaBearing;
    final distanceKm = _distanceKm;
    final heading = _heading;
    final diff = heading == null
        ? null
        : QiblaCompassService.angularDifference(heading, qibla);
    final isAligned = diff != null && diff.abs() <= _alignmentToleranceDeg;
    final cardinal = QiblaCompassService.cardinalDirection(
      qibla,
      arabic: s.isArabic,
    );
    final bearingLabel = '${qibla.round()}° $cardinal';

    return GlassCard(
      borderRadius: 22,
      blur: 0,
      borderColor: isAligned
          ? p.emerald.withValues(alpha: 0.85)
          : p.gold.withValues(alpha: p.isDark ? 0.35 : 0.45),
      fillColor: isAligned
          ? p.emerald.withValues(alpha: p.isDark ? 0.14 : 0.10)
          : p.glassFill,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: icon + title/distance + live status pill
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isAligned
                        ? [p.emerald, const Color(0xFF0F6B4B)]
                        : [
                            p.gold.withValues(alpha: 0.28),
                            p.emerald.withValues(alpha: 0.22),
                          ],
                  ),
                  border: Border.all(
                    color: isAligned
                        ? p.emerald
                        : p.gold.withValues(alpha: 0.55),
                  ),
                ),
                child: Icon(
                  Icons.explore_rounded,
                  color: isAligned ? Colors.white : p.gold,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.pick('Qibla Compass', 'اتجاه القبلة'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.cityName} • ${_formatDistance(distanceKm, s)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isAligned
                      ? p.emerald
                      : p.gold.withValues(alpha: p.isDark ? 0.16 : 0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isAligned
                        ? p.emerald
                        : p.gold.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isAligned) ...[
                      Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: p.onAccent,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      isAligned
                          ? s.pick('Facing Qibla!', 'أنت باتجاه القبلة!')
                          : bearingLabel,
                      style: TextStyle(
                        color: isAligned
                            ? p.onAccent
                            : (p.isDark ? p.goldSoft : p.textPrimary),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Center custom-painted Qibla compass dial
          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              width: 214,
              height: 214,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (isAligned ? p.emerald : p.gold).withValues(
                      alpha: isAligned
                          ? (p.isDark ? 0.36 : 0.24)
                          : (p.isDark ? 0.14 : 0.10),
                    ),
                    blurRadius: isAligned ? 28 : 16,
                    spreadRadius: isAligned ? 2 : 0,
                  ),
                ],
              ),
              child: RepaintBoundary(
                child: CustomPaint(
                  size: const Size(214, 214),
                  painter: _QiblaDialPainter(
                    headingDeg: heading ?? 0.0,
                    qiblaDeg: qibla,
                    isAligned: isAligned,
                    hasLiveSensor: heading != null,
                    isArabic: s.isArabic,
                    palette: p,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Bottom metrics + calibration/turn guidance
          Row(
            children: [
              Expanded(
                child: _MetricPill(
                  icon: Icons.navigation_rounded,
                  label: s.pick('Qibla Angle', 'زاوية القبلة'),
                  value: bearingLabel,
                  palette: p,
                  accent: isAligned ? p.emerald : p.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricPill(
                  icon: heading == null
                      ? Icons.screen_rotation_alt_rounded
                      : (isAligned
                            ? Icons.verified_rounded
                            : (diff! > 0
                                  ? Icons.turn_right_rounded
                                  : Icons.turn_left_rounded)),
                  label: heading == null
                      ? s.pick('Compass', 'البوصلة')
                      : s.pick('Guidance', 'التوجيه'),
                  value: heading == null
                      ? s.pick('Static Angle', 'زاوية ثابتة')
                      : (isAligned
                            ? s.pick('Aligned ±5°', 'محاذاة ±5°')
                            : (diff! > 0
                                  ? s.pick(
                                      'Right ${diff.abs().round()}°',
                                      'يميناً ${diff.abs().round()}°',
                                    )
                                  : s.pick(
                                      'Left ${diff.abs().round()}°',
                                      'يساراً ${diff.abs().round()}°',
                                    ))),
                  palette: p,
                  accent: isAligned ? p.emerald : p.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                heading == null
                    ? Icons.all_inclusive_rounded
                    : (isAligned
                          ? Icons.mosque_rounded
                          : Icons.compass_calibration_outlined),
                size: 14,
                color: isAligned ? p.emerald : p.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  heading == null
                      ? s.pick(
                          'Move phone in a figure-8 to calibrate',
                          'حرّك الهاتف بشكل رقم 8 لمعايرة البوصلة',
                        )
                      : (isAligned
                            ? s.pick(
                                'Aligned with the Kaaba in Makkah',
                                'محاذاة دقيقة باتجاه الكعبة المشرفة',
                              )
                            : s.pick(
                                'Align the golden Kaaba needle with the top marker',
                                'وجّه مؤشر الكعبة الذهبي نحو العلامة العلوية',
                              )),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isAligned ? p.emerald : p.textMuted,
                    fontSize: 11.5,
                    fontWeight: isAligned ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.palette,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final SakinahColors palette;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(
          alpha: palette.isDark ? 0.65 : 0.8,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.glassBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  const _QiblaDialPainter({
    required this.headingDeg,
    required this.qiblaDeg,
    required this.isAligned,
    required this.hasLiveSensor,
    required this.isArabic,
    required this.palette,
  });

  final double headingDeg;
  final double qiblaDeg;
  final bool isAligned;
  final bool hasLiveSensor;
  final bool isArabic;
  final SakinahColors palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;
    final dialBg = RadialGradient(
      colors: palette.isDark
          ? [
              isAligned ? const Color(0xFF134433) : const Color(0xFF122620),
              const Color(0xFF08120F),
            ]
          : [
              isAligned ? const Color(0xFFE6F6EE) : const Color(0xFFFBFCFB),
              const Color(0xFFEDF3F0),
            ],
    );

    // Dial base disc
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = dialBg.createShader(
          Rect.fromCircle(center: center, radius: radius),
        ),
    );

    // Outer glass rim
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isAligned ? 2.4 : 1.5
        ..color = isAligned
            ? palette.emerald
            : palette.gold.withValues(alpha: palette.isDark ? 0.5 : 0.6),
    );

    // Inner subtle guide ring
    canvas.drawCircle(
      center,
      radius * 0.66,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = palette.glassBorder,
    );

    // Fixed top phone-facing marker triangle (12 o'clock)
    final topMarkerPath = Path()
      ..moveTo(center.dx, center.dy - radius - 2)
      ..lineTo(center.dx - 6, center.dy - radius + 8)
      ..lineTo(center.dx + 6, center.dy - radius + 8)
      ..close();
    canvas.drawPath(
      topMarkerPath,
      Paint()..color = isAligned ? palette.emerald : palette.gold,
    );

    // Rotating compass rose (rotates by -heading so N points to true North)
    final headingRad = -headingDeg * math.pi / 180.0;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(headingRad);

    // 72 graduation ticks around dial
    final tickPaint = Paint()..strokeCap = StrokeCap.round;
    for (var deg = 0; deg < 360; deg += 5) {
      final isMajor = deg % 30 == 0;
      final isCardinal = deg % 90 == 0;
      final angle = (deg - 90) * math.pi / 180.0;
      final innerR = radius - (isCardinal ? 14 : (isMajor ? 10 : 6));
      final outerR = radius - 3;
      tickPaint
        ..strokeWidth = isCardinal ? 2.0 : (isMajor ? 1.4 : 0.8)
        ..color = isCardinal
            ? (deg == 0 ? palette.emerald : palette.gold)
            : palette.textMuted.withValues(alpha: isMajor ? 0.65 : 0.32);
      canvas.drawLine(
        Offset(math.cos(angle) * innerR, math.sin(angle) * innerR),
        Offset(math.cos(angle) * outerR, math.sin(angle) * outerR),
        tickPaint,
      );
    }

    // Cardinal direction labels (N / E / S / W)
    final cardinals = isArabic
        ? const [
            (0.0, 'ش'),
            (90.0, 'ق'),
            (180.0, 'ج'),
            (270.0, 'غ'),
          ]
        : const [
            (0.0, 'N'),
            (90.0, 'E'),
            (180.0, 'S'),
            (270.0, 'W'),
          ];
    final labelRadius = radius - 26;
    for (final (deg, text) in cardinals) {
      final rad = (deg - 90) * math.pi / 180.0;
      final pos = Offset(
        math.cos(rad) * labelRadius,
        math.sin(rad) * labelRadius,
      );
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      // Counter-rotate labels so letters stay upright as dial spins
      canvas.rotate(-headingRad);
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: deg == 0 ? palette.emerald : palette.textSecondary,
            fontSize: deg == 0 ? 13 : 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Golden Kaaba Qibla pointer needle (points at qiblaDeg relative to North)
    final qiblaRad = qiblaDeg * math.pi / 180.0;
    canvas.save();
    canvas.rotate(qiblaRad);

    // Subtle luminous beam behind needle
    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          (isAligned ? palette.emerald : palette.gold).withValues(alpha: 0.0),
          (isAligned ? palette.emerald : palette.gold).withValues(alpha: 0.22),
        ],
      ).createShader(Rect.fromLTWH(-10, -radius + 16, 20, radius - 16));
    final beamPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-10, -radius + 22)
      ..lineTo(10, -radius + 22)
      ..close();
    canvas.drawPath(beamPath, beamPaint);

    // Forward golden/emerald needle blade
    final needlePath = Path()
      ..moveTo(0, -radius + 24)
      ..lineTo(6.5, 0)
      ..lineTo(0, 12)
      ..lineTo(-6.5, 0)
      ..close();
    canvas.drawPath(
      needlePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isAligned
              ? [const Color(0xFF34D399), palette.emerald]
              : [const Color(0xFFF5DE9A), palette.gold],
        ).createShader(Rect.fromLTWH(-7, -radius + 24, 14, radius - 12)),
    );

    // Counter-tail
    final tailPath = Path()
      ..moveTo(0, 12)
      ..lineTo(4, 0)
      ..lineTo(0, 32)
      ..lineTo(-4, 0)
      ..close();
    canvas.drawPath(
      tailPath,
      Paint()..color = palette.textMuted.withValues(alpha: 0.35),
    );

    // Miniature Kaaba emblem at needle tip
    final kaabaCenter = Offset(0, -radius + 18);
    final kaabaRect = Rect.fromCenter(
      center: kaabaCenter,
      width: 15,
      height: 15,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(3)),
      Paint()..color = const Color(0xFF141816),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(3)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = isAligned ? const Color(0xFF6EE7B7) : const Color(0xFFF2D17B),
    );
    // Golden Kiswah band across Kaaba
    canvas.drawLine(
      Offset(kaabaRect.left + 2, kaabaRect.top + 5),
      Offset(kaabaRect.right - 2, kaabaRect.top + 5),
      Paint()
        ..strokeWidth = 2.0
        ..color = const Color(0xFFE5C158),
    );

    canvas.restore(); // undo qibla rotation
    canvas.restore(); // undo heading rotation

    // Center pivot medallion
    canvas.drawCircle(
      center,
      7.5,
      Paint()..color = palette.isDark ? const Color(0xFF0B1914) : Colors.white,
    );
    canvas.drawCircle(
      center,
      7.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = isAligned ? palette.emerald : palette.gold,
    );
    canvas.drawCircle(
      center,
      2.6,
      Paint()..color = isAligned ? palette.emerald : palette.gold,
    );
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter oldDelegate) {
    return oldDelegate.headingDeg != headingDeg ||
        oldDelegate.qiblaDeg != qiblaDeg ||
        oldDelegate.isAligned != isAligned ||
        oldDelegate.hasLiveSensor != hasLiveSensor ||
        oldDelegate.isArabic != isArabic ||
        oldDelegate.palette != palette;
  }
}
