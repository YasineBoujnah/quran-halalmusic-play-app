import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/download_access_service.dart';
import '../services/download_service.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/track_tile.dart';
import 'subscription_screen.dart';

/// Streamlined playlist & reciter detail screen with less text and 1-tap play.
class PlaylistDetailScreen extends StatefulWidget {
  const PlaylistDetailScreen({
    super.key,
    required this.playlist,
    this.arabicHeader,
  });

  final AudioPlaylist playlist;
  final String? arabicHeader;

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerService>();
    final dlSupported = context.select<DownloadService, bool>(
      (d) => d.supportedOnPlatform,
    );
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );
    final playlist = widget.playlist;
    final q = _filter.trim().toLowerCase();
    final tracks = q.isEmpty
        ? playlist.tracks
        : playlist.tracks.where((t) {
            final hay =
                '${t.title} ${t.subtitle} ${t.artist} ${t.arabicTitle ?? ''}'
                    .toLowerCase();
            return hay.contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            expandedHeight: 230,
            pinned: true,
            backgroundColor: AppTheme.surface,
            flexibleSpace: FlexibleSpaceBar(
              background: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      playlist.accentColor.withValues(alpha: 0.65),
                      playlist.secondaryColor.withValues(alpha: 0.45),
                      AppTheme.background,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 48, 20, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ArtworkTile(
                          kind: playlist.kind,
                          accentColor: playlist.accentColor,
                          secondaryColor: playlist.secondaryColor,
                          imageAsset: playlist.imageAsset,
                          size: 118,
                          borderRadius: 18,
                          arabicText: widget.arabicHeader,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                playlist.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${playlist.tracks.length} tracks',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.emerald,
                            foregroundColor: const Color(0xFF04130D),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          onPressed: tracks.isEmpty
                              ? null
                              : () {
                                  HapticFeedback.lightImpact();
                                  player.playPlaylist(
                                    playlist.copyWith(tracks: tracks),
                                  );
                                },
                          icon: const Icon(Icons.play_arrow_rounded, size: 22),
                          label: const Text(
                            'Play All',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.outlined(
                        tooltip: 'Shuffle',
                        style: IconButton.styleFrom(
                          side: const BorderSide(color: AppTheme.divider),
                          padding: const EdgeInsets.all(12),
                        ),
                        onPressed: tracks.isEmpty
                            ? null
                            : () {
                                HapticFeedback.lightImpact();
                                player.playPlaylist(
                                  playlist.copyWith(tracks: tracks),
                                  shuffled: true,
                                );
                              },
                        icon: const Icon(Icons.shuffle_rounded, size: 20),
                      ),
                      if (dlSupported && tracks.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        IconButton.outlined(
                          tooltip: hasSub
                              ? 'Download first 5 offline'
                              : 'Subscribe to download',
                          style: IconButton.styleFrom(
                            side: const BorderSide(color: AppTheme.divider),
                            padding: const EdgeInsets.all(12),
                          ),
                          onPressed: () async {
                            if (!hasSub) {
                              await openDownloadSubscriptionPrompt(
                                context,
                                trackTitle: playlist.title,
                              );
                              return;
                            }
                            final downloads = context.read<DownloadService>();
                            final subset = tracks.take(5).toList();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Downloading ${subset.length} tracks...',
                                ),
                              ),
                            );
                            await downloads.downloadTracks(subset);
                            if (context.mounted &&
                                downloads.lastError != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(downloads.lastError!)),
                              );
                            }
                          },
                          icon: Icon(
                            Icons.download_for_offline_outlined,
                            size: 20,
                            color: hasSub
                                ? AppTheme.emerald
                                : AppTheme.goldSoft,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (playlist.tracks.length > 12) ...[
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (val) => setState(() => _filter = val),
                      decoration: InputDecoration(
                        hintText: 'Filter Surahs...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        filled: true,
                        fillColor: AppTheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (tracks.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'No tracks found',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 130),
              sliver: SliverList.builder(
                itemCount: tracks.length,
                itemBuilder: (context, index) {
                  final track = tracks[index];
                  return TrackTile(
                    track: track,
                    indexNumber: index + 1,
                    showArtwork: playlist.tracks.length <= 20,
                    onTap: () => player.playTrack(track, contextQueue: tracks),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
