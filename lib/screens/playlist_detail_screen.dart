import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/download_access_service.dart';
import '../services/download_service.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/track_tile.dart';
import 'subscription_screen.dart';

/// Spotify-style playlist or reciter detail page with Play/Shuffle and filter bar.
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
    final downloads = context.watch<DownloadService>();
    final downloadAccess = context.watch<DownloadAccessService>();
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
        slivers: [
          SliverAppBar(
            expandedHeight: 270,
            pinned: true,
            backgroundColor: AppTheme.surface,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      playlist.accentColor.withValues(alpha: 0.72),
                      playlist.secondaryColor.withValues(alpha: 0.55),
                      AppTheme.background,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ArtworkTile(
                          kind: playlist.kind,
                          accentColor: playlist.accentColor,
                          secondaryColor: playlist.secondaryColor,
                          imageAsset: playlist.imageAsset,
                          size: 132,
                          borderRadius: 16,
                          arabicText:
                              widget.arabicHeader ??
                              (playlist.kind == AudioKind.quran
                                  ? 'القرآن الكريم'
                                  : 'أناشيد إسلامية'),
                          badgeText: playlist.badge,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  playlist.badge,
                                  style: const TextStyle(
                                    color: AppTheme.goldSoft,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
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
                                playlist.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${playlist.tracks.length} tracks • ${playlist.kind.label}',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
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
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.description,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.emerald,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          onPressed: tracks.isEmpty
                              ? null
                              : () => player.playPlaylist(
                                  playlist.copyWith(tracks: tracks),
                                ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 24),
                          label: const Text(
                            'Play All',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textPrimary,
                          side: const BorderSide(color: AppTheme.divider),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        onPressed: tracks.isEmpty
                            ? null
                            : () => player.playPlaylist(
                                playlist.copyWith(tracks: tracks),
                                shuffled: true,
                              ),
                        icon: const Icon(Icons.shuffle_rounded, size: 20),
                        label: const Text('Shuffle'),
                      ),
                      if (downloads.supportedOnPlatform &&
                          tracks.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        IconButton.outlined(
                          tooltip: downloadAccess.hasSubscription
                              ? 'Download first 5 tracks offline'
                              : 'Subscribe to download offline',
                          style: IconButton.styleFrom(
                            side: const BorderSide(color: AppTheme.divider),
                            padding: const EdgeInsets.all(13),
                          ),
                          onPressed: () async {
                            if (!downloadAccess.hasSubscription) {
                              await openDownloadSubscriptionPrompt(
                                context,
                                trackTitle: playlist.title,
                              );
                              return;
                            }
                            final subset = tracks.take(5).toList();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Downloading ${subset.length} tracks for offline listening...',
                                ),
                              ),
                            );
                            await downloads.downloadTracks(subset);
                            if (!context.mounted) return;
                            if (downloads.lastError != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(downloads.lastError!),
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            Icons.download_for_offline_outlined,
                            color: downloadAccess.hasSubscription
                                ? AppTheme.emerald
                                : AppTheme.goldSoft,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (playlist.tracks.length > 12) ...[
                    const SizedBox(height: 14),
                    TextField(
                      onChanged: (val) => setState(() => _filter = val),
                      decoration: InputDecoration(
                        hintText: 'Filter Surah or track inside playlist...',
                        prefixIcon: const Icon(Icons.search_rounded),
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
                  'No matching tracks found.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 120),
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
