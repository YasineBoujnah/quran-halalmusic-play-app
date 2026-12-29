import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/download_access_service.dart';
import '../services/download_service.dart';
import '../services/storage_service.dart';
import '../screens/subscription_screen.dart';
import 'artwork_tile.dart';

/// Displays an interactive Spotify-style track row with play, like, and menu actions.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    this.indexNumber,
    this.showArtwork = true,
  });

  final AudioTrack track;
  final VoidCallback onTap;
  final int? indexNumber;
  final bool showArtwork;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final storage = context.watch<StorageService>();
    final downloads = context.watch<DownloadService>();
    final downloadAccess = context.watch<DownloadAccessService>();
    final isCurrent = player.currentTrack?.id == track.id;
    final isPlaying = isCurrent && player.isPlaying;
    final isLiked = storage.isLiked(track.id);
    final isDownloaded = downloads.isDownloaded(track.id);
    final isDownloading = downloads.isDownloading(track.id);
    final dlProgress = downloads.progressFor(track.id);

    return Material(
      color: isCurrent
          ? AppTheme.emerald.withValues(alpha: 0.1)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              if (indexNumber != null)
                SizedBox(
                  width: 30,
                  child: Center(
                    child: isPlaying
                        ? const Icon(
                            Icons.equalizer_rounded,
                            color: AppTheme.emerald,
                            size: 20,
                          )
                        : Text(
                            '$indexNumber',
                            style: TextStyle(
                              color: isCurrent
                                  ? AppTheme.emerald
                                  : AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),
              if (showArtwork) ...[
                ArtworkTile(
                  kind: track.kind,
                  accentColor: track.accentColor,
                  imageAsset: track.imageAsset,
                  size: 48,
                  borderRadius: 9,
                  isPlaying: isPlaying,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isCurrent
                                  ? AppTheme.emerald
                                  : AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (storage.isCompleted(track.id))
                          const Tooltip(
                            message: 'Completed',
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: AppTheme.emerald,
                              size: 18,
                            ),
                          ),
                        if (track.arabicTitle != null &&
                            track.arabicTitle!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            track.arabicTitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.goldSoft,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: track.kind == AudioKind.quran
                                ? AppTheme.emerald.withValues(alpha: 0.16)
                                : AppTheme.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            track.kind == AudioKind.quran ? 'QURAN' : 'VOCAL',
                            style: TextStyle(
                              color: track.kind == AudioKind.quran
                                  ? AppTheme.emeraldSoft
                                  : AppTheme.goldSoft,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${track.artist} • ${track.subtitle}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (downloads.supportedOnPlatform)
                if (isDownloading)
                  IconButton(
                    tooltip: 'Cancel download',
                    onPressed: () => downloads.cancelDownload(track.id),
                    icon: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        value: dlProgress > 0 ? dlProgress : null,
                        strokeWidth: 2.2,
                        color: AppTheme.emerald,
                      ),
                    ),
                  )
                else
                  IconButton(
                    tooltip: isDownloaded
                        ? 'Downloaded offline (tap to remove)'
                        : downloadAccess.hasSubscription
                        ? 'Download for offline'
                        : 'Subscribe to download offline',
                    icon: Icon(
                      isDownloaded
                          ? Icons.download_done_rounded
                          : Icons.download_for_offline_outlined,
                      color: isDownloaded
                          ? AppTheme.emerald
                          : downloadAccess.hasSubscription
                          ? AppTheme.textMuted
                          : AppTheme.goldSoft,
                      size: 20,
                    ),
                    onPressed: () async {
                      if (isDownloaded) {
                        await downloads.deleteDownload(track.id);
                      } else if (!downloadAccess.hasSubscription) {
                        await openDownloadSubscriptionPrompt(
                          context,
                          trackTitle: track.title,
                        );
                      } else {
                        final ok = await downloads.downloadTrack(track);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                downloads.lastError ??
                                    'Download failed. Check internet.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
              IconButton(
                icon: Icon(
                  isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isLiked ? AppTheme.emerald : AppTheme.textMuted,
                  size: 20,
                ),
                tooltip: isLiked ? 'Remove from Liked' : 'Save to Liked',
                onPressed: () => storage.toggleLike(track),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppTheme.textSecondary,
                  size: 20,
                ),
                color: AppTheme.surfaceElevated,
                onSelected: (action) async {
                  if (action == 'queue') {
                    player.addToQueue(track);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Added "${track.title}" to queue'),
                        ),
                      );
                    }
                  } else if (action == 'playlist') {
                    await showAddToPlaylistDialog(context, track);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'queue',
                    child: Row(
                      children: [
                        Icon(Icons.queue_music_rounded, size: 18),
                        SizedBox(width: 10),
                        Text('Add to queue'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'playlist',
                    child: Row(
                      children: [
                        Icon(Icons.playlist_add_rounded, size: 18),
                        SizedBox(width: 10),
                        Text('Add to playlist'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modal bottom sheet allowing the user to add [track] to an existing or new playlist.
Future<void> showAddToPlaylistDialog(
  BuildContext context,
  AudioTrack track,
) async {
  final storage = context.read<StorageService>();
  final controller = TextEditingController();

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Consumer<StorageService>(
          builder: (_, store, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Save to Playlist',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        decoration: InputDecoration(
                          hintText: 'New playlist name...',
                          filled: true,
                          fillColor: AppTheme.surfaceElevated,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.emerald,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () async {
                        final created = await storage.createPlaylist(
                          controller.text,
                        );
                        await storage.addTrackToPlaylist(created.id, track.id);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Saved to "${created.name}"'),
                            ),
                          );
                        }
                      },
                      child: const Text('Create'),
                    ),
                  ],
                ),
                if (store.customPlaylists.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Your Playlists',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: store.customPlaylists.length,
                      itemBuilder: (_, idx) {
                        final pl = store.customPlaylists[idx];
                        final alreadyAdded = pl.trackIds.contains(track.id);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceHighlight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.library_music_rounded,
                              color: AppTheme.emerald,
                            ),
                          ),
                          title: Text(pl.name),
                          subtitle: Text('${pl.trackIds.length} tracks'),
                          trailing: alreadyAdded
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppTheme.emerald,
                                )
                              : const Icon(Icons.add_circle_outline_rounded),
                          onTap: () async {
                            await storage.addTrackToPlaylist(pl.id, track.id);
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Added to "${pl.name}"'),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      );
    },
  );
  controller.dispose();
}
