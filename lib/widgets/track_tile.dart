import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../screens/subscription_screen.dart';
import '../services/audio_player_service.dart';
import '../services/download_access_service.dart';
import '../services/download_service.dart';
import '../services/storage_service.dart';
import 'artwork_tile.dart';

/// Clean, low-clutter track row with scoped selectors (zero audio-tick rebuilds).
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

  void _openTrackActions(BuildContext context) {
    final player = context.read<AudioPlayerService>();
    final storage = context.read<StorageService>();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final liked = ctx.select<StorageService, bool>(
          (s) => s.isLiked(track.id),
        );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    ArtworkTile(
                      kind: track.kind,
                      accentColor: track.accentColor,
                      imageAsset: track.imageAsset,
                      size: 46,
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: liked ? AppTheme.emerald : AppTheme.textPrimary,
                  ),
                  title: Text(liked ? 'Remove from Liked' : 'Like'),
                  onTap: () {
                    storage.toggleLike(track);
                    Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.queue_music_rounded),
                  title: const Text('Add to Queue'),
                  onTap: () {
                    player.addToQueue(track);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Queued "${track.title}"')),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded),
                  title: const Text('Add to Playlist'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showAddToPlaylistDialog(context, track);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final playState = context.select<
      AudioPlayerService,
      ({bool isCurrent, bool isPlaying})
    >(
      (p) => (
        isCurrent: p.currentTrack?.id == track.id,
        isPlaying: p.currentTrack?.id == track.id && p.isPlaying,
      ),
    );
    final isCompleted = context.select<StorageService, bool>(
      (s) => s.isCompleted(track.id),
    );
    final dlState = context.select<
      DownloadService,
      ({bool supported, bool downloaded, bool downloading, double progress})
    >(
      (d) => (
        supported: d.supportedOnPlatform,
        downloaded: d.isDownloaded(track.id),
        downloading: d.isDownloading(track.id),
        progress: d.progressFor(track.id),
      ),
    );
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );

    final isCurrent = playState.isCurrent;
    final isPlaying = playState.isPlaying;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: isCurrent
            ? AppTheme.emerald.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          onLongPress: () => _openTrackActions(context),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: [
                if (indexNumber != null)
                  SizedBox(
                    width: 28,
                    child: Center(
                      child: isPlaying
                          ? const Icon(
                              Icons.graphic_eq_rounded,
                              color: AppTheme.emerald,
                              size: 19,
                            )
                          : Text(
                              '$indexNumber',
                              style: TextStyle(
                                color: isCurrent
                                    ? AppTheme.emerald
                                    : AppTheme.textMuted,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                    ),
                  ),
                if (showArtwork) ...[
                  ArtworkTile(
                    kind: track.kind,
                    accentColor: track.accentColor,
                    imageAsset: track.imageAsset,
                    size: 46,
                    borderRadius: 10,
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
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          if (isCompleted) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppTheme.emerald,
                              size: 15,
                            ),
                          ],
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
                      const SizedBox(height: 2),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (dlState.supported)
                  if (dlState.downloading)
                    IconButton(
                      tooltip: 'Cancel download',
                      onPressed: () =>
                          context.read<DownloadService>().cancelDownload(
                            track.id,
                          ),
                      icon: SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          value: dlState.progress > 0 ? dlState.progress : null,
                          strokeWidth: 2,
                          color: AppTheme.emerald,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      tooltip: dlState.downloaded
                          ? 'Remove offline download'
                          : hasSub
                          ? 'Download'
                          : 'Subscribe to download',
                      icon: Icon(
                        dlState.downloaded
                            ? Icons.download_done_rounded
                            : Icons.download_for_offline_outlined,
                        color: dlState.downloaded
                            ? AppTheme.emerald
                            : hasSub
                            ? AppTheme.textMuted
                            : AppTheme.goldSoft,
                        size: 20,
                      ),
                      onPressed: () async {
                        final downloads = context.read<DownloadService>();
                        if (dlState.downloaded) {
                          await downloads.deleteDownload(track.id);
                        } else if (!hasSub) {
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
                                  downloads.lastError ?? 'Download failed.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                IconButton(
                  tooltip: 'More',
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppTheme.textMuted,
                    size: 20,
                  ),
                  onPressed: () => _openTrackActions(context),
                ),
              ],
            ),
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
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                const SizedBox(height: 14),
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
                            borderRadius: BorderRadius.circular(14),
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
                  const SizedBox(height: 14),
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
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceHighlight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.library_music_rounded,
                              color: AppTheme.emerald,
                              size: 20,
                            ),
                          ),
                          title: Text(pl.name),
                          subtitle: Text('${pl.trackIds.length} tracks'),
                          trailing: Icon(
                            alreadyAdded
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            color: alreadyAdded ? AppTheme.emerald : null,
                          ),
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
