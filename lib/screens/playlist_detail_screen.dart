import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/download_access_service.dart';
import '../services/download_service.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/glass_surface.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/track_tile.dart';
import 'quran_reader_screen.dart';
import 'subscription_screen.dart';

/// Streamlined, glass-styled playlist & reciter detail screen with centered
/// hero portrait for reciters and full Dark/Light adaptation.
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
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final player = context.read<AudioPlayerService>();
    final dlSupported = context.select<DownloadService, bool>(
      (d) => d.supportedOnPlatform,
    );
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );
    final playlist = widget.playlist;
    final isReciter = playlist.id.startsWith('reciter-');
    final accentGold = p.isDark ? p.goldSoft : p.gold;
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
      backgroundColor: p.background,
      body: GlassBackdrop(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverAppBar(
              expandedHeight: isReciter ? 308 : 230,
              pinned: true,
              backgroundColor: p.surface.withValues(alpha: 0.88),
              foregroundColor: p.textPrimary,
              flexibleSpace: FlexibleSpaceBar(
                background: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        playlist.accentColor.withValues(
                          alpha: p.isDark ? 0.56 : 0.28,
                        ),
                        playlist.secondaryColor.withValues(
                          alpha: p.isDark ? 0.34 : 0.14,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: isReciter
                        ? _CenteredReciterHeader(
                            playlist: playlist,
                            arabicHeader: widget.arabicHeader,
                          )
                        : _PlaylistSideBySideHeader(
                            playlist: playlist,
                            arabicHeader: widget.arabicHeader,
                          ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AnimatedPressButton(
                            scaleDown: 0.96,
                            haptic: true,
                            onTap: tracks.isEmpty
                                ? null
                                : () {
                                    player.playPlaylist(
                                      playlist.copyWith(tracks: tracks),
                                    );
                                  },
                            child: Semantics(
                              button: true,
                              enabled: tracks.isNotEmpty,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                decoration: BoxDecoration(
                                  color: tracks.isEmpty
                                      ? p.surfaceHighlight
                                      : p.emerald,
                                  borderRadius: BorderRadius.circular(26),
                                  boxShadow: tracks.isEmpty
                                      ? null
                                      : [
                                          BoxShadow(
                                            color: p.emerald.withValues(
                                              alpha: 0.28,
                                            ),
                                            blurRadius: 14,
                                            offset: const Offset(0, 5),
                                          ),
                                        ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.play_arrow_rounded,
                                      size: 22,
                                      color: tracks.isEmpty
                                          ? p.textMuted
                                          : p.onAccent,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Play All',
                                      style: TextStyle(
                                        color: tracks.isEmpty
                                            ? p.textMuted
                                            : p.onAccent,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (isReciter) ...[
                          const SizedBox(width: 8),
                          GlassCard(
                            borderRadius: 24,
                            blur: 12,
                            borderColor: p.gold.withValues(alpha: 0.45),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 12,
                            ),
                            onTap: () {
                              final reciterId = playlist.id.replaceFirst(
                                'reciter-',
                                '',
                              );
                              Navigator.of(context).push(
                                AppTheme.smoothRoute<void>(
                                  QuranReaderScreen(
                                    initialReciterId: reciterId,
                                  ),
                                ),
                              );
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_stories_rounded,
                                  size: 19,
                                  color: accentGold,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  s.pick('Read', 'قراءة'),
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        GlassCard(
                          borderRadius: 24,
                          blur: 12,
                          padding: const EdgeInsets.all(12),
                          onTap: tracks.isEmpty
                              ? null
                              : () {
                                  player.playPlaylist(
                                    playlist.copyWith(tracks: tracks),
                                    shuffled: true,
                                  );
                                },
                          child: Tooltip(
                            message: 'Shuffle',
                            child: Icon(
                              Icons.shuffle_rounded,
                              size: 20,
                              color: tracks.isEmpty
                                  ? p.textMuted
                                  : p.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GlassCard(
                          key: const Key('playlist-sleep-timer'),
                          borderRadius: 24,
                          blur: 12,
                          padding: const EdgeInsets.all(12),
                          onTap: () => showSleepTimerSheet(context, player),
                          child: Tooltip(
                            message: s.pick('Sleep Timer', 'مؤقت النوم'),
                            child: Icon(
                              Icons.bedtime_rounded,
                              size: 20,
                              color: p.gold,
                            ),
                          ),
                        ),
                        if (dlSupported && tracks.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          GlassCard(
                            borderRadius: 24,
                            blur: 12,
                            padding: const EdgeInsets.all(12),
                            onTap: () async {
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
                            child: Tooltip(
                              message: hasSub
                                  ? 'Download first 5 offline'
                                  : 'Subscribe to download',
                              child: Icon(
                                Icons.download_for_offline_outlined,
                                size: 20,
                                color: hasSub ? p.emerald : accentGold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (playlist.tracks.length > 12) ...[
                      const SizedBox(height: 12),
                      GlassCard(
                        borderRadius: 16,
                        blur: 12,
                        padding: EdgeInsets.zero,
                        child: TextField(
                          onChanged: (val) => setState(() => _filter = val),
                          style: TextStyle(color: p.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Filter Surahs...',
                            hintStyle: TextStyle(color: p.textMuted),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: p.textMuted,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (tracks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'No tracks found',
                    style: TextStyle(color: p.textSecondary),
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
      ),
    );
  }
}

class _CenteredReciterHeader extends StatelessWidget {
  const _CenteredReciterHeader({
    required this.playlist,
    this.arabicHeader,
  });

  final AudioPlaylist playlist;
  final String? arabicHeader;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final decodePx = (128 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(160, 420);
    final showArabic =
        arabicHeader != null &&
        arabicHeader!.isNotEmpty &&
        arabicHeader != playlist.title;
    final accentGold = p.isDark ? p.goldSoft : p.gold;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 34, 24, 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Center(
            child: Container(
              width: 116,
              height: 116,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [p.gold, p.emerald],
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.emerald.withValues(alpha: p.isDark ? 0.28 : 0.22),
                    blurRadius: 22,
                    spreadRadius: 1,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.surface,
                ),
                child: ClipOval(
                  child: playlist.imageAsset != null
                      ? Image.asset(
                          playlist.imageAsset!,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          cacheWidth: decodePx,
                          errorBuilder: (_, _, _) => ColoredBox(
                            color: p.surfaceElevated,
                            child: Icon(
                              Icons.person_rounded,
                              color: p.textSecondary,
                              size: 48,
                            ),
                          ),
                        )
                      : ColoredBox(
                          color: p.surfaceElevated,
                          child: Icon(
                            Icons.person_rounded,
                            color: p.textSecondary,
                            size: 48,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            playlist.title,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          if (showArabic) ...[
            const SizedBox(height: 4),
            Text(
              arabicHeader!,
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accentGold,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            '${playlist.tracks.length} tracks',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaylistSideBySideHeader extends StatelessWidget {
  const _PlaylistSideBySideHeader({
    required this.playlist,
    this.arabicHeader,
  });

  final AudioPlaylist playlist;
  final String? arabicHeader;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return Padding(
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
            arabicText: arabicHeader,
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
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${playlist.tracks.length} tracks',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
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
