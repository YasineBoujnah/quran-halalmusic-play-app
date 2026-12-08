import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../screens/full_player_screen.dart';
import '../services/audio_player_service.dart';
import '../services/storage_service.dart';
import 'artwork_tile.dart';

/// Persistent Spotify-style floating mini-player docked above bottom navigation.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final storage = context.watch<StorageService>();
    final isLiked = storage.isLiked(track.id);
    final durMs = player.duration.inMilliseconds;
    final posMs = player.position.inMilliseconds;
    final progress =
        durMs > 0 ? (posMs / durMs).clamp(0.0, 1.0).toDouble() : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: false,
              backgroundColor: Colors.transparent,
              builder: (_) => const FullPlayerScreen(),
            );
          },
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color.lerp(track.accentColor, AppTheme.surfaceElevated, 0.72) ??
                      AppTheme.surfaceElevated,
                  AppTheme.surfaceElevated,
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                  child: Row(
                    children: [
                      ArtworkTile(
                        kind: track.kind,
                        accentColor: track.accentColor,
                        imageAsset: track.imageAsset,
                        size: 44,
                        borderRadius: 8,
                        isPlaying: player.isPlaying,
                      ),
                      const SizedBox(width: 10),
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
                              player.errorMessage ??
                                  (player.isBuffering
                                      ? 'Buffering stream...'
                                      : '${track.artist} • ${player.playingOfflineFile ? 'Offline' : track.kind.label}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: player.errorMessage != null
                                    ? AppTheme.error
                                    : AppTheme.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isLiked
                              ? AppTheme.emerald
                              : AppTheme.textSecondary,
                          size: 21,
                        ),
                        onPressed: () => storage.toggleLike(track),
                      ),
                      if (player.isBuffering)
                        const Padding(
                          padding: EdgeInsets.all(10),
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
                          icon: Icon(
                            player.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: AppTheme.textPrimary,
                            size: 28,
                          ),
                          onPressed: player.togglePlayPause,
                        ),
                    ],
                  ),
                ),
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(14),
                  ),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 2.5,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppTheme.emerald),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
