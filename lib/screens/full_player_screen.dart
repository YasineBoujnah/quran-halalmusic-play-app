import 'dart:math';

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

/// Full-screen Spotify-style audio player modal with Quran ambient video, timer, and queue.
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
  QuranVideoTheme _videoTheme = QuranVideoTheme.galaxy;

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

    final isLiked = storage.isLiked(track.id);
    final maxSeconds = max(player.duration.inSeconds, 1).toDouble();
    final currentSeconds =
        (_draggingSeconds ?? player.position.inSeconds.toDouble()).clamp(
          0.0,
          maxSeconds,
        );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              track.accentColor.withValues(alpha: 0.72),
              Color.lerp(track.accentColor, AppTheme.background, 0.72) ??
                  AppTheme.surface,
              AppTheme.background,
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: QuranAmbientVideoBackdrop(
                theme: track.kind == AudioKind.quran
                    ? _videoTheme
                    : QuranVideoTheme.classic,
                accentColor: track.accentColor,
                enableVideoPlayback: widget.enableVideoPlayback,
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
                child: Column(
                  children: [
                    // Top dismiss bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 32,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        Column(
                          children: [
                            Text(
                              track.kind == AudioKind.quran
                                  ? (player.playingOfflineFile
                                        ? 'QURAN • OFFLINE'
                                        : 'PLAYING QURAN')
                                  : (player.playingOfflineFile
                                        ? 'HALAL AUDIO • OFFLINE'
                                        : 'HALAL AUDIO • VOCAL'),
                              style: const TextStyle(
                                color: AppTheme.goldSoft,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                              ),
                            ),
                            Text(
                              track.artist,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.playlist_add_rounded),
                          tooltip: 'Add to Playlist',
                          onPressed: () =>
                              showAddToPlaylistDialog(context, track),
                        ),
                      ],
                    ),
                    if (track.kind == AudioKind.quran) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final theme in QuranVideoTheme.values)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: ChoiceChip(
                                  avatar: Icon(
                                    theme.icon,
                                    size: 15,
                                    color: _videoTheme == theme
                                        ? Colors.black
                                        : AppTheme.goldSoft,
                                  ),
                                  label: Text(theme.label),
                                  selected: _videoTheme == theme,
                                  selectedColor: AppTheme.emerald,
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.45),
                                  side: BorderSide(
                                    color: _videoTheme == theme
                                        ? AppTheme.emerald
                                        : Colors.white.withValues(alpha: 0.2),
                                  ),
                                  labelStyle: TextStyle(
                                    color: _videoTheme == theme
                                        ? Colors.black
                                        : AppTheme.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _videoTheme = theme),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Large Artwork Card (compact glass frame when Quran video plays)
                    LayoutBuilder(
                      builder: (_, constraints) {
                        final isVideoMode = track.kind == AudioKind.quran &&
                            _videoTheme != QuranVideoTheme.classic;
                        final artSize = isVideoMode
                            ? min(constraints.maxWidth - 48, 220.0)
                            : min(constraints.maxWidth - 16, 300.0);
                        return ArtworkTile(
                          kind: track.kind,
                          accentColor: track.accentColor,
                          imageAsset: track.imageAsset,
                          size: artSize,
                          borderRadius: 24,
                          arabicText: track.arabicTitle ?? track.title,
                          badgeText: track.kind == AudioKind.quran
                              ? 'HOLY QURAN'
                              : 'VOCAL ONLY',
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    // Animated minimalist equalizer strip
                    AnimatedBuilder(
                      animation: _waveController,
                      builder: (_, _) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(18, (i) {
                            final phase =
                                (_waveController.value * 2 * pi) + i * 0.55;
                            final h = player.isPlaying
                                ? (6 + 14 * (0.5 + 0.5 * sin(phase)))
                                : 5.0;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 2.5,
                              ),
                              width: 3.2,
                              height: h,
                              decoration: BoxDecoration(
                                color: player.isPlaying
                                    ? AppTheme.emerald
                                    : AppTheme.textMuted.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    // Title + Like button
                    Row(
                      children: [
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
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${track.artist} • ${track.subtitle}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13.5,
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
                                : AppTheme.textPrimary,
                            size: 28,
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
                          color: AppTheme.error.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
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
                                  color: AppTheme.textPrimary,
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
                    const SizedBox(height: 12),
                    // Seek Scrubber
                    Slider(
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(
                              Duration(seconds: currentSeconds.round()),
                            ),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            player.duration > Duration.zero
                                ? _formatDuration(player.duration)
                                : '--:--',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Transport controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.shuffle_rounded,
                            color: player.shuffle
                                ? AppTheme.emerald
                                : AppTheme.textSecondary,
                          ),
                          onPressed: player.toggleShuffle,
                        ),
                        IconButton(
                          iconSize: 38,
                          icon: const Icon(Icons.skip_previous_rounded),
                          onPressed: player.playPrevious,
                        ),
                        GestureDetector(
                          onTap: player.togglePlayPause,
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: const BoxDecoration(
                              color: AppTheme.textPrimary,
                              shape: BoxShape.circle,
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
                          iconSize: 38,
                          icon: const Icon(Icons.skip_next_rounded),
                          onPressed: player.playNext,
                        ),
                        IconButton(
                          icon: Icon(
                            player.repeatMode == PlayerRepeatMode.one
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            color: player.repeatMode != PlayerRepeatMode.off
                                ? AppTheme.emerald
                                : AppTheme.textSecondary,
                          ),
                          onPressed: player.cycleRepeatMode,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Bottom utilities row: Speed, Sleep Timer, Queue
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surface.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          TextButton.icon(
                            onPressed: () => _showSpeedSheet(context, player),
                            icon: const Icon(Icons.speed_rounded, size: 18),
                            label: Text('${player.playbackSpeed}x'),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _showSleepTimerSheet(context, player),
                            icon: Icon(
                              Icons.bedtime_outlined,
                              size: 18,
                              color:
                                  player.sleepRemaining != null ||
                                      player.stopAfterCurrent
                                  ? AppTheme.goldSoft
                                  : AppTheme.textSecondary,
                            ),
                            label: Text(
                              player.sleepRemaining != null
                                  ? _formatDuration(player.sleepRemaining!)
                                  : player.stopAfterCurrent
                                  ? 'End of Track'
                                  : 'Timer',
                              style: TextStyle(
                                color:
                                    player.sleepRemaining != null ||
                                        player.stopAfterCurrent
                                    ? AppTheme.goldSoft
                                    : AppTheme.textSecondary,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _showQueueSheet(context, player),
                            icon: const Icon(
                              Icons.queue_music_rounded,
                              size: 18,
                            ),
                            label: Text('Queue (${player.queue.length})'),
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
                                    : AppTheme.textSecondary,
                              ),
                              onPressed: () async {
                                if (downloads.isDownloaded(track.id)) {
                                  await downloads.deleteDownload(track.id);
                                  return;
                                }
                                final downloaded = await downloads
                                    .downloadTrack(track);
                                if (!downloaded && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        downloads.lastError ??
                                            downloadAccess.statusMessage ??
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
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
