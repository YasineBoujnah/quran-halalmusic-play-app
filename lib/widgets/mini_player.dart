import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../screens/full_player_screen.dart';
import '../services/audio_player_service.dart';
import 'artwork_tile.dart';
import 'glass_surface.dart';

/// Minimal, ultra-smooth frosted glass floating mini-player docked above the bottom bar.
/// Uses scoped selectors + ValueListenable progress so audio ticks never rebuild it.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.select<
      AudioPlayerService,
      ({AudioTrack? track, bool playing, bool buffering, String? error})
    >(
      (p) => (
        track: p.currentTrack,
        playing: p.isPlaying,
        buffering: p.isBuffering,
        error: p.errorMessage,
      ),
    );

    final track = state.track;

    return AnimatedSwitcher(
      duration: AppTheme.mediumMotion,
      switchInCurve: AppTheme.smoothCurve,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.3),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: track == null
          ? const SizedBox.shrink(key: ValueKey('empty'))
          : _MiniPlayerCard(
              key: ValueKey<String>(track.id),
              track: track,
              isPlaying: state.playing,
              isBuffering: state.buffering,
              errorMessage: state.error,
            ),
    );
  }
}

class _MiniPlayerCard extends StatelessWidget {
  const _MiniPlayerCard({
    super.key,
    required this.track,
    required this.isPlaying,
    required this.isBuffering,
    required this.errorMessage,
  });

  final AudioTrack track;
  final bool isPlaying;
  final bool isBuffering;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerService>();
    final p = AppTheme.palette(context);

    final tintedFill = p.isDark
        ? (Color.lerp(p.glassFill, track.accentColor, 0.16) ?? p.glassFill)
        : (Color.lerp(const Color(0xF2FFFFFF), track.accentColor, 0.05) ??
              const Color(0xF2FFFFFF));
    final tintedBorder = p.isDark
        ? (Color.lerp(p.glassBorder, track.accentColor, 0.24) ?? p.glassBorder)
        : (Color.lerp(const Color(0x200D2B22), track.accentColor, 0.22) ??
              const Color(0x200D2B22));

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: GestureDetector(
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx < -280) {
              HapticFeedback.lightImpact();
              player.playNext();
            } else if (vx > 280) {
              HapticFeedback.lightImpact();
              player.playPrevious();
            }
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: p.isDark
                      ? Colors.black.withValues(alpha: 0.44)
                      : const Color(0xFF0A1F18).withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: GlassCard(
              borderRadius: 20,
              blur: 10,
              fillColor: tintedFill,
              borderColor: tintedBorder,
              padding: EdgeInsets.zero,
              onTap: () {
                Navigator.of(context).push(
                  AppTheme.modalRoute<void>(const FullPlayerScreen()),
                );
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
                    child: Row(
                      children: [
                        ArtworkTile(
                          kind: track.kind,
                          accentColor: track.accentColor,
                          imageAsset: track.imageAsset,
                          size: 42,
                          borderRadius: 11,
                          isPlaying: isPlaying,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                errorMessage ??
                                    (isBuffering
                                        ? 'Loading...'
                                        : track.artist),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: errorMessage != null
                                      ? p.error
                                      : p.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isBuffering)
                          Padding(
                            padding: const EdgeInsets.all(11),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: p.emerald,
                              ),
                            ),
                          )
                        else
                          AnimatedPressButton(
                            scaleDown: 0.88,
                            haptic: true,
                            onTap: player.togglePlayPause,
                            child: Tooltip(
                              message: isPlaying ? 'Pause' : 'Play',
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: AnimatedSwitcher(
                                  duration: AppTheme.fastMotion,
                                  child: Icon(
                                    isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    key: ValueKey<bool>(isPlaying),
                                    color: p.textPrimary,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _ScopedMiniProgressBar(player: player),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScopedMiniProgressBar extends StatelessWidget {
  const _ScopedMiniProgressBar({required this.player});

  final AudioPlayerService player;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return ValueListenableBuilder<Duration>(
      valueListenable: player.durationNotifier,
      builder: (_, dur, _) {
        final durMs = dur.inMilliseconds;
        return ValueListenableBuilder<Duration>(
          valueListenable: player.positionNotifier,
          builder: (_, pos, _) {
            final progress = durMs > 0
                ? (pos.inMilliseconds / durMs).clamp(0.0, 1.0).toDouble()
                : 0.0;
            return ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 2.5,
                backgroundColor: p.textPrimary.withValues(
                  alpha: p.isDark ? 0.10 : 0.08,
                ),
                valueColor: AlwaysStoppedAnimation<Color>(p.emerald),
              ),
            );
          },
        );
      },
    );
  }
}
