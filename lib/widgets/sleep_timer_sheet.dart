import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../services/audio_player_service.dart';
import 'glass_surface.dart';

/// Opens a frosted-glass bottom sheet with 1-tap sleep timer presets:
/// 15m, 30m, 45m, End of Track, and Turn Off.
Future<void> showSleepTimerSheet(
  BuildContext context,
  AudioPlayerService player, {
  VoidCallback? onStartedWithTimer,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _SleepTimerSheetContent(
      player: player,
      onStartedWithTimer: onStartedWithTimer,
    ),
  );
}

class _SleepTimerSheetContent extends StatelessWidget {
  const _SleepTimerSheetContent({
    required this.player,
    this.onStartedWithTimer,
  });

  final AudioPlayerService player;
  final VoidCallback? onStartedWithTimer;

  static String _formatCountdown(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$mins:$secs';
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);

    return AnimatedBuilder(
      animation: player,
      builder: (context, _) {
        final remaining = player.sleepRemaining;
        final stopAfter = player.stopAfterCurrent;
        final hasActive = remaining != null || stopAfter;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: GlassCard(
              borderRadius: 26,
              blur: 22,
              fillColor: (p.isDark ? p.surfaceElevated : p.surface)
                  .withValues(alpha: p.isDark ? 0.90 : 0.94),
              borderColor: p.glassBorder,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.bedtime_rounded,
                          color: p.isDark ? p.goldSoft : p.gold,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.pick('Sleep Timer', 'مؤقت النوم'),
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              s.pick(
                                'Audio fades out softly before pausing',
                                'ينخفض الصوت تدريجياً ثم يتوقف بهدوء',
                              ),
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (remaining != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.emerald.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.emerald.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            _formatCountdown(remaining),
                            style: TextStyle(
                              color: p.emerald,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final mins in const [15, 30, 45])
                        _PresetChip(
                          label: s.pick('$mins min', '$mins دقيقة'),
                          icon: Icons.schedule_rounded,
                          selected:
                              remaining != null &&
                              !stopAfter &&
                              (remaining.inMinutes == mins ||
                                  (remaining.inSeconds > (mins - 1) * 60 &&
                                      remaining.inSeconds <= mins * 60)),
                          palette: p,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            player.setSleepTimer(Duration(minutes: mins));
                            onStartedWithTimer?.call();
                            Navigator.of(context).pop();
                          },
                        ),
                      _PresetChip(
                        label: s.pick('End of Track', 'نهاية المقطع'),
                        icon: Icons.stop_circle_outlined,
                        selected: stopAfter,
                        palette: p,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          player.setSleepTimer(null, afterCurrentTrack: true);
                          onStartedWithTimer?.call();
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                  if (hasActive) ...[
                    const SizedBox(height: 14),
                    AnimatedPressButton(
                      haptic: true,
                      onTap: () {
                        player.setSleepTimer(null);
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: p.error.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: p.error.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.close_rounded, color: p.error, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              s.pick('Turn Off', 'إيقاف المؤقت'),
                              style: TextStyle(
                                color: p.error,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final SakinahColors palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return AnimatedPressButton(
      haptic: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? p.emerald
              : p.surfaceHighlight.withValues(alpha: p.isDark ? 0.55 : 0.72),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? p.emerald : p.glassBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? p.onAccent : p.textSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected ? p.onAccent : p.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
