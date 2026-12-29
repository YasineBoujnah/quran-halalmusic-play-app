import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/download_access_service.dart';
import '../services/download_service.dart';
import '../services/storage_service.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/quran_ambient_video.dart';
import '../widgets/track_tile.dart';
import 'download_access_screen.dart';

/// Full-screen luxury audio player with HD Quran visual backdrops, reciter portraits,
/// glassmorphic controls, playback speed, sleep timer, offline downloads, and queue.
class FullPlayerScreen extends StatefulWidget {
  const FullPlayerScreen({
    super.key,
    this.enableVideoPlayback = true,
  });

  final bool enableVideoPlayback;

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  double? _draggingSeconds;
  QuranVideoTheme _videoTheme = QuranVideoTheme.haramain;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 359999);
    final hrs = totalSecs ~/ 3600;
    final mins = (totalSecs % 3600) ~/ 60;
    final secs = totalSecs % 60;
    if (hrs > 0) {
      return '$hrs:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  void _showSpeedSheet(BuildContext context, AudioPlayerService player) {
    const speeds = [0.75, 0.9, 1.0, 1.15, 1.25, 1.5];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Playback Speed', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final s in speeds)
                    ChoiceChip(
                      label: Text('${s}x'),
                      selected: (player.playbackSpeed - s).abs() < 0.01,
                      selectedColor: AppTheme.emerald,
                      labelStyle: TextStyle(
                        color: (player.playbackSpeed - s).abs() < 0.01
                            ? Colors.black
                            : AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) {
                        player.setSpeed(s);
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSleepTimerSheet(BuildContext context, AudioPlayerService player) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Sleep Timer',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            for (final mins in [10, 15, 30, 45, 60])
              ListTile(
                leading: const Icon(
                  Icons.bedtime_outlined,
                  color: AppTheme.goldSoft,
                ),
                title: Text('$mins minutes'),
                onTap: () {
                  player.setSleepTimer(Duration(minutes: mins));
                  Navigator.pop(ctx);
                },
              ),
            ListTile(
              leading: const Icon(
                Icons.stop_circle_outlined,
                color: AppTheme.emerald,
              ),
              title: const Text('End of current Surah / Track'),
              onTap: () {
                player.setSleepTimer(null, afterCurrentTrack: true);
                Navigator.pop(ctx);
              },
            ),
            if (player.sleepRemaining != null || player.stopAfterCurrent)
              ListTile(
                leading: const Icon(Icons.close_rounded, color: AppTheme.error),
                title: const Text('Turn off Sleep Timer'),
                onTap: () {
                  player.setSleepTimer(null);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _showQueueSheet(BuildContext context, AudioPlayerService player) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Up Next (${player.queue.length})',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: player.queue.length,
                itemBuilder: (_, idx) {
                  final item = player.queue[idx];
                  final active = idx == player.currentIndex;
                  return ListTile(
                    leading: ArtworkTile(
                      kind: item.kind,
                      accentColor: item.accentColor,
                      imageAsset: item.imageAsset,
                      size: 44,
                      borderRadius: 8,
                      isPlaying: active && player.isPlaying,
                    ),
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active ? AppTheme.emerald : AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      item.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      player.playTrack(item, contextQueue: player.queue);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final storage = context.watch<StorageService>();
    final downloads = context.watch<DownloadService>();
    final downloadAccess = context.watch<DownloadAccessService>();
    final track = player.currentTrack;

    if (track == null) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(child: Text('No audio selected.')),
      );
    }

    final isQuran = track.kind == AudioKind.quran;
    final isLiked = storage.isLiked(track.id);
    final maxSeconds = max(player.duration.inSeconds, 1).toDouble();
    final currentSeconds =
        (_draggingSeconds ?? player.position.inSeconds.toDouble()).clamp(
          0.0,
          maxSeconds,
        );

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // High-definition scenic backdrop / looping video / blurred artwork
          Positioned.fill(
            child: QuranAmbientVideoBackdrop(
              theme: isQuran ? _videoTheme : QuranVideoTheme.classic,
              accentColor: track.accentColor,
              fallbackImageAsset:
                  track.imageAsset ??
                  (isQuran
                      ? 'assets/images/quran_bg_haramain.jpg'
                      : 'assets/images/halal_epic_cover.jpg'),
              enableVideoPlayback: widget.enableVideoPlayback,
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 26),
              child: Column(
                children: [
                  // Frosted top header bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _GlassCircleButton(
                        icon: Icons.keyboard_arrow_down_rounded,
                        size: 28,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.36),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppTheme.gold.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  isQuran
                                      ? (player.playingOfflineFile
                                            ? 'QURAN • OFFLINE'
                                            : 'PLAYING QURAN')
                                      : (player.playingOfflineFile
                                            ? 'HALAL AUDIO • OFFLINE'
                                            : 'HALAL AUDIO • VOCAL'),
                                  style: const TextStyle(
                                    color: AppTheme.goldSoft,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black87,
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _GlassCircleButton(
                        icon: Icons.playlist_add_rounded,
                        tooltip: 'Add to Playlist',
                        onPressed: () =>
                            showAddToPlaylistDialog(context, track),
                      ),
                    ],
                  ),

                  // High-Quality Visual Theme Switcher (Quran)
                  if (isQuran) ...[
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final theme in QuranVideoTheme.values)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: _BackdropThemePill(
                                theme: theme,
                                selected: _videoTheme == theme,
                                onTap: () =>
                                    setState(() => _videoTheme = theme),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 22),

                  // Centerpiece Visual Card
                  if (isQuran)
                    _QuranReciterGlassCard(
                      track: track,
                      isPlaying: player.isPlaying,
                      waveController: _waveController,
                    )
                  else
                    LayoutBuilder(
                      builder: (_, constraints) {
                        final artSize = min(constraints.maxWidth - 28, 285.0);
                        return Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.48),
                                    blurRadius: 32,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: ArtworkTile(
                                kind: track.kind,
                                accentColor: track.accentColor,
                                imageAsset: track.imageAsset,
                                size: artSize,
                                borderRadius: 22,
                                arabicText: track.arabicTitle ?? track.title,
                                badgeText: 'HALAL AUDIO',
                              ),
                            ),
                            const SizedBox(height: 18),
                            _MiniEqualizer(
                              controller: _waveController,
                              isPlaying: player.isPlaying,
                            ),
                          ],
                        );
                      },
                    ),

                  const SizedBox(height: 22),

                  // Frosted Glass Controls Panel
                  ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.46),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Column(
                          children: [
                            // Title + Like button
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        track.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${track.artist} • ${track.subtitle}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.78,
                                          ),
                                          fontSize: 13,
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
                                        : Colors.white,
                                    size: 27,
                                  ),
                                  onPressed: () => storage.toggleLike(track),
                                ),
                              ],
                            ),

                            if (player.errorMessage != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.error.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.wifi_off_rounded,
                                      color: AppTheme.error,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        player.errorMessage!,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: player.retryCurrent,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 8),

                            // Refined Seeker
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 3.6,
                                activeTrackColor: AppTheme.emerald,
                                inactiveTrackColor: Colors.white.withValues(
                                  alpha: 0.22,
                                ),
                                thumbColor: AppTheme.goldSoft,
                                overlayColor: AppTheme.emerald.withValues(
                                  alpha: 0.22,
                                ),
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 6.5,
                                ),
                              ),
                              child: Slider(
                                value: currentSeconds,
                                min: 0,
                                max: maxSeconds,
                                onChanged: (val) =>
                                    setState(() => _draggingSeconds = val),
                                onChangeEnd: (val) {
                                  setState(() => _draggingSeconds = null);
                                  player.seek(Duration(seconds: val.round()));
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _formatDuration(
                                      Duration(
                                        seconds: currentSeconds.round(),
                                      ),
                                    ),
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    player.duration > Duration.zero
                                        ? _formatDuration(player.duration)
                                        : '--:--',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Luxury Transport Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    Icons.shuffle_rounded,
                                    color: player.shuffle
                                        ? AppTheme.emerald
                                        : Colors.white.withValues(alpha: 0.72),
                                  ),
                                  onPressed: player.toggleShuffle,
                                ),
                                IconButton(
                                  iconSize: 36,
                                  color: Colors.white,
                                  icon: const Icon(Icons.skip_previous_rounded),
                                  onPressed: player.playPrevious,
                                ),
                                GestureDetector(
                                  onTap: player.togglePlayPause,
                                  child: Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          AppTheme.emerald,
                                          Color(0xFF0FA968),
                                        ],
                                      ),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.emerald.withValues(
                                            alpha: 0.45,
                                          ),
                                          blurRadius: 20,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: player.isBuffering
                                        ? const Padding(
                                            padding: EdgeInsets.all(20),
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.8,
                                              color: Colors.black,
                                            ),
                                          )
                                        : Icon(
                                            player.isPlaying
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            color: Colors.black,
                                            size: 38,
                                          ),
                                  ),
                                ),
                                IconButton(
                                  iconSize: 36,
                                  color: Colors.white,
                                  icon: const Icon(Icons.skip_next_rounded),
                                  onPressed: player.playNext,
                                ),
                                IconButton(
                                  icon: Icon(
                                    player.repeatMode == PlayerRepeatMode.one
                                        ? Icons.repeat_one_rounded
                                        : Icons.repeat_rounded,
                                    color:
                                        player.repeatMode !=
                                            PlayerRepeatMode.off
                                        ? AppTheme.emerald
                                        : Colors.white.withValues(alpha: 0.72),
                                  ),
                                  onPressed: player.cycleRepeatMode,
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),
                            Divider(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                            const SizedBox(height: 6),

                            // Utility Controls: Speed, Timer, Queue, Offline Download
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                TextButton.icon(
                                  onPressed: () =>
                                      _showSpeedSheet(context, player),
                                  icon: const Icon(
                                    Icons.speed_rounded,
                                    size: 17,
                                    color: Colors.white70,
                                  ),
                                  label: Text(
                                    '${player.playbackSpeed}x',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () =>
                                      _showSleepTimerSheet(context, player),
                                  icon: Icon(
                                    Icons.bedtime_outlined,
                                    size: 17,
                                    color:
                                        player.sleepRemaining != null ||
                                            player.stopAfterCurrent
                                        ? AppTheme.goldSoft
                                        : Colors.white70,
                                  ),
                                  label: Text(
                                    player.sleepRemaining != null
                                        ? _formatDuration(
                                            player.sleepRemaining!,
                                          )
                                        : player.stopAfterCurrent
                                        ? 'End of Track'
                                        : 'Timer',
                                    style: TextStyle(
                                      color:
                                          player.sleepRemaining != null ||
                                              player.stopAfterCurrent
                                          ? AppTheme.goldSoft
                                          : Colors.white,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () =>
                                      _showQueueSheet(context, player),
                                  icon: const Icon(
                                    Icons.queue_music_rounded,
                                    size: 17,
                                    color: Colors.white70,
                                  ),
                                  label: Text(
                                    'Queue (${player.queue.length})',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                if (downloads.supportedOnPlatform)
                                  IconButton(
                                    tooltip: downloads.isDownloaded(track.id)
                                        ? 'Downloaded offline'
                                        : 'Download offline',
                                    icon: Icon(
                                      downloads.isDownloaded(track.id)
                                          ? Icons.download_done_rounded
                                          : Icons.download_for_offline_outlined,
                                      color: downloads.isDownloaded(track.id)
                                          ? AppTheme.emerald
                                          : Colors.white70,
                                    ),
                                    onPressed: () async {
                                      if (downloads.isDownloaded(track.id)) {
                                        await downloads.deleteDownload(
                                          track.id,
                                        );
                                        return;
                                      }
                                      final downloaded = await downloads
                                          .downloadTrack(track);
                                      if (!downloaded && context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              downloads.lastError ??
                                                  downloadAccess
                                                      .statusMessage ??
                                                  'Download failed.',
                                            ),
                                            action: SnackBarAction(
                                              label: 'Options',
                                              onPressed: () {
                                                Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        const DownloadAccessScreen(),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 22,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.36),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: Colors.white, size: size),
        onPressed: onPressed,
      ),
    );
  }
}

class _BackdropThemePill extends StatelessWidget {
  const _BackdropThemePill({
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final QuranVideoTheme theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.emerald
              : Colors.black.withValues(alpha: 0.44),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppTheme.emerald
                : Colors.white.withValues(alpha: 0.22),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppTheme.emerald.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              theme.icon,
              size: 14,
              color: selected ? Colors.black : AppTheme.goldSoft,
            ),
            const SizedBox(width: 6),
            Text(
              theme.label,
              style: TextStyle(
                color: selected ? Colors.black : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuranReciterGlassCard extends StatelessWidget {
  const _QuranReciterGlassCard({
    required this.track,
    required this.isPlaying,
    required this.waveController,
  });

  final AudioTrack track;
  final bool isPlaying;
  final AnimationController waveController;

  @override
  Widget build(BuildContext context) {
    final portraitAsset = track.imageAsset ?? 'assets/images/quran_cover.jpg';

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: 0.32),
              width: 1.1,
            ),
          ),
          child: Column(
            children: [
              // Glowing Reciter Portrait Frame
              Container(
                width: 118,
                height: 118,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.gold, AppTheme.emerald],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.emerald.withValues(alpha: 0.35),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    portraitAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppTheme.surfaceElevated,
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: AppTheme.goldSoft,
                        size: 46,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (track.arabicTitle != null && track.arabicTitle!.isNotEmpty)
                Text(
                  track.arabicTitle!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 12),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  track.subtitle,
                  style: const TextStyle(
                    color: AppTheme.goldSoft,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _MiniEqualizer(
                controller: waveController,
                isPlaying: isPlaying,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniEqualizer extends StatelessWidget {
  const _MiniEqualizer({
    required this.controller,
    required this.isPlaying,
  });

  final AnimationController controller;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(20, (i) {
            final phase = (controller.value * 2 * pi) + i * 0.52;
            final h = isPlaying ? (6 + 15 * (0.5 + 0.5 * sin(phase))) : 5.0;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              margin: const EdgeInsets.symmetric(horizontal: 2.3),
              width: 3,
              height: h,
              decoration: BoxDecoration(
                gradient: isPlaying
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppTheme.goldSoft, AppTheme.emerald],
                      )
                    : null,
                color: isPlaying ? null : Colors.white.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        );
      },
    );
  }
}
