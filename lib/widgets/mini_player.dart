import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../screens/full_player_screen.dart';
import '../services/audio_player_service.dart';
import 'artwork_tile.dart';

/// Minimal, ultra-smooth floating mini-player docked above the bottom bar.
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
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                Navigator.of(context).push(
                  AppTheme.modalRoute<void>(const FullPlayerScreen()),
                );
              },
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color.lerp(
                            track.accentColor,
                            AppTheme.surfaceElevated,
                            0.78,
                          ) ??
                          AppTheme.surfaceElevated,
                      AppTheme.surfaceElevated,
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.09),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.48),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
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
                            borderRadius: 10,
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
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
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
                                        ? AppTheme.error
                                        : AppTheme.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isBuffering)
                            const Padding(
                              padding: EdgeInsets.all(11),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppTheme.emerald,
                                ),
                              ),
                            )
                          else
                            IconButton(
                              tooltip: isPlaying ? 'Pause' : 'Play',
                              icon: AnimatedSwitcher(
                                duration: AppTheme.fastMotion,
                                child: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  key: ValueKey<bool>(isPlaying),
                                  color: AppTheme.textPrimary,
                                  size: 28,
                                ),
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                player.togglePlayPause();
                              },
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
      ),
    );
  }
}

class _ScopedMiniProgressBar extends StatelessWidget {
  const _ScopedMiniProgressBar({required this.player});

  final AudioPlayerService player;

  @override
  Widget build(BuildContext context) {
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
                bottom: Radius.circular(18),
              ),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 2.4,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.emerald,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
