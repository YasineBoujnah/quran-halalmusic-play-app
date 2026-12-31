import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'subscription_screen.dart';

/// Serene, GPU-optimized full-screen audio player with scoped position updates
/// (no full-tree rebuilds on audio ticks) and minimal glassmorphic controls.
class FullPlayerScreen extends StatefulWidget {
  const FullPlayerScreen({super.key, this.enableVideoPlayback = true});

  final bool enableVideoPlayback;

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  QuranVideoTheme _videoTheme = QuranVideoTheme.haramain;
  bool _wasPlaying = false;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  void _syncWaveAnimation(bool isPlaying) {
    if (isPlaying == _wasPlaying) return;
    _wasPlaying = isPlaying;
    if (isPlaying) {
      _waveController.repeat(reverse: true);
    } else {
      _waveController.stop();
    }
  }

  void _showSpeedSheet(BuildContext context, AudioPlayerService player) {
    const speeds = [0.75, 0.9, 1.0, 1.15, 1.25, 1.5];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Speed', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 14),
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
                            ? const Color(0xFF04130D)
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                title: Text('$mins min'),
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
              title: const Text('End of track'),
              onTap: () {
                player.setSleepTimer(null, afterCurrentTrack: true);
                Navigator.pop(ctx);
              },
            ),
            if (player.sleepRemaining != null || player.stopAfterCurrent)
              ListTile(
                leading: const Icon(Icons.close_rounded, color: AppTheme.error),
                title: const Text('Turn off'),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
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
                      size: 42,
                      borderRadius: 10,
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
    final player = context.read<AudioPlayerService>();
    final state = context.select<
      AudioPlayerService,
      ({
        AudioTrack? track,
        bool isPlaying,
        bool isBuffering,
        bool shuffle,
        PlayerRepeatMode repeat,
        double speed,
        Duration? sleep,
        bool stopAfter,
        bool offline,
        String? error,
      })
    >(
      (p) => (
        track: p.currentTrack,
        isPlaying: p.isPlaying,
        isBuffering: p.isBuffering,
        shuffle: p.shuffle,
        repeat: p.repeatMode,
        speed: p.playbackSpeed,
        sleep: p.sleepRemaining,
        stopAfter: p.stopAfterCurrent,
        offline: p.playingOfflineFile,
        error: p.errorMessage,
      ),
    );

    final track = state.track;
    _syncWaveAnimation(state.isPlaying);

    if (track == null) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(child: Text('No audio selected')),
      );
    }

    final isLiked = context.select<StorageService, bool>(
      (s) => s.isLiked(track.id),
    );
    final dlSupported = context.select<DownloadService, bool>(
      (d) => d.supportedOnPlatform,
    );
    final isDownloaded = context.select<DownloadService, bool>(
      (d) => d.isDownloaded(track.id),
    );
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );
    final isQuran = track.kind == AudioKind.quran;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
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
              isActive: state.isPlaying,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
              child: Column(
                children: [
                  // Minimal top bar
                  Row(
                    children: [
                      _GlassIconButton(
                        icon: Icons.keyboard_arrow_down_rounded,
                        size: 28,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                shadows: [
                                  Shadow(color: Colors.black87, blurRadius: 8),
                                ],
                              ),
                            ),
                            if (state.offline)
                              const Text(
                                'Offline',
                                style: TextStyle(
                                  color: AppTheme.emerald,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _GlassIconButton(
                        icon: Icons.playlist_add_rounded,
                        tooltip: 'Add to Playlist',
                        onPressed: () =>
                            showAddToPlaylistDialog(context, track),
                      ),
                    ],
                  ),

                  // Compact visual theme switcher (Quran only)
                  if (isQuran) ...[
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final theme in QuranVideoTheme.values)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3.5,
                              ),
                              child: _BackdropThemeChip(
                                theme: theme,
                                selected: _videoTheme == theme,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _videoTheme = theme);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  // Centerpiece artwork / reciter portrait
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: isQuran
                            ? _QuranReciterFocal(
                                track: track,
                                isPlaying: state.isPlaying,
                                waveController: _waveController,
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ArtworkTile(
                                    kind: track.kind,
                                    accentColor: track.accentColor,
                                    imageAsset: track.imageAsset,
                                    size: 248,
                                    borderRadius: 24,
                                    arabicText: track.arabicTitle,
                                  ),
                                  const SizedBox(height: 18),
                                  _MiniEqualizer(
                                    controller: _waveController,
                                    isPlaying: state.isPlaying,
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),

                  // Frosted Glass Control Dock
                  RepaintBoundary(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.48),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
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
                                            fontSize: 19,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          track.artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.72,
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
                                      size: 26,
                                    ),
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      context
                                          .read<StorageService>()
                                          .toggleLike(track);
                                    },
                                  ),
                                ],
                              ),

                              if (state.error != null) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.wifi_off_rounded,
                                      color: AppTheme.error,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        state.error!,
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
                              ],

                              const SizedBox(height: 6),
                              _PlayerSeekSection(player: player),
                              const SizedBox(height: 8),

                              // Transport Controls
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.shuffle_rounded,
                                      color: state.shuffle
                                          ? AppTheme.emerald
                                          : Colors.white60,
                                    ),
                                    onPressed: player.toggleShuffle,
                                  ),
                                  IconButton(
                                    iconSize: 34,
                                    color: Colors.white,
                                    icon: const Icon(
                                      Icons.skip_previous_rounded,
                                    ),
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      player.playPrevious();
                                    },
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      HapticFeedback.mediumImpact();
                                      player.togglePlayPause();
                                    },
                                    child: Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            AppTheme.emerald,
                                            Color(0xFF159B6E),
                                          ],
                                        ),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppTheme.emerald.withValues(
                                              alpha: 0.38,
                                            ),
                                            blurRadius: 18,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: state.isBuffering
                                          ? const Padding(
                                              padding: EdgeInsets.all(19),
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.6,
                                                color: Color(0xFF04130D),
                                              ),
                                            )
                                          : Icon(
                                              state.isPlaying
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              color: const Color(0xFF04130D),
                                              size: 36,
                                            ),
                                    ),
                                  ),
                                  IconButton(
                                    iconSize: 34,
                                    color: Colors.white,
                                    icon: const Icon(Icons.skip_next_rounded),
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      player.playNext();
                                    },
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      state.repeat == PlayerRepeatMode.one
                                          ? Icons.repeat_one_rounded
                                          : Icons.repeat_rounded,
                                      color:
                                          state.repeat != PlayerRepeatMode.off
                                          ? AppTheme.emerald
                                          : Colors.white60,
                                    ),
                                    onPressed: player.cycleRepeatMode,
                                  ),
                                ],
                              ),

                              const SizedBox(height: 6),
                              // Compact icon utility strip
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  TextButton(
                                    onPressed: () =>
                                        _showSpeedSheet(context, player),
                                    child: Text(
                                      '${state.speed}x',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Sleep Timer',
                                    icon: Icon(
                                      Icons.bedtime_outlined,
                                      size: 20,
                                      color:
                                          state.sleep != null || state.stopAfter
                                          ? AppTheme.goldSoft
                                          : Colors.white70,
                                    ),
                                    onPressed: () =>
                                        _showSleepTimerSheet(context, player),
                                  ),
                                  IconButton(
                                    tooltip: 'Queue',
                                    icon: const Icon(
                                      Icons.queue_music_rounded,
                                      size: 21,
                                      color: Colors.white70,
                                    ),
                                    onPressed: () =>
                                        _showQueueSheet(context, player),
                                  ),
                                  if (dlSupported)
                                    IconButton(
                                      tooltip: isDownloaded
                                          ? 'Remove offline download'
                                          : hasSub
                                          ? 'Download offline'
                                          : 'Subscribe to download',
                                      icon: Icon(
                                        isDownloaded
                                            ? Icons.download_done_rounded
                                            : Icons
                                                  .download_for_offline_outlined,
                                        size: 21,
                                        color: isDownloaded
                                            ? AppTheme.emerald
                                            : hasSub
                                            ? Colors.white70
                                            : AppTheme.goldSoft,
                                      ),
                                      onPressed: () async {
                                        final downloads = context
                                            .read<DownloadService>();
                                        if (isDownloaded) {
                                          await downloads.deleteDownload(
                                            track.id,
                                          );
                                          return;
                                        }
                                        if (!hasSub) {
                                          await openDownloadSubscriptionPrompt(
                                            context,
                                            trackTitle: track.title,
                                          );
                                          return;
                                        }
                                        final ok = await downloads
                                            .downloadTrack(track);
                                        if (!ok && context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                downloads.lastError ??
                                                    'Download failed.',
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

/// Isolated seek bar + timestamps so only this widget updates on 200ms ticks.
class _PlayerSeekSection extends StatefulWidget {
  const _PlayerSeekSection({required this.player});

  final AudioPlayerService player;

  @override
  State<_PlayerSeekSection> createState() => _PlayerSeekSectionState();
}

class _PlayerSeekSectionState extends State<_PlayerSeekSection> {
  double? _draggingSeconds;

  String _fmt(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 359999);
    final hrs = totalSecs ~/ 3600;
    final mins = (totalSecs % 3600) ~/ 60;
    final secs = totalSecs % 60;
    if (hrs > 0) {
      return '$hrs:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Duration>(
      valueListenable: widget.player.durationNotifier,
      builder: (_, dur, _) {
        final effectiveDur = dur > Duration.zero ? dur : widget.player.duration;
        final maxSeconds = max(effectiveDur.inSeconds, 1).toDouble();
        return ValueListenableBuilder<Duration>(
          valueListenable: widget.player.positionNotifier,
          builder: (_, pos, _) {
            final current = (_draggingSeconds ?? pos.inSeconds.toDouble())
                .clamp(0.0, maxSeconds);
            return Column(
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3.2,
                    activeTrackColor: AppTheme.emerald,
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                    thumbColor: AppTheme.goldSoft,
                    overlayColor: AppTheme.emerald.withValues(alpha: 0.22),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                  ),
                  child: Slider(
                    value: current,
                    min: 0,
                    max: maxSeconds,
                    onChanged: (v) => setState(() => _draggingSeconds = v),
                    onChangeEnd: (v) {
                      setState(() => _draggingSeconds = null);
                      widget.player.seek(Duration(seconds: v.round()));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _fmt(Duration(seconds: current.round())),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        effectiveDur > Duration.zero
                            ? _fmt(effectiveDur)
                            : '--:--',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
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
        color: Colors.black.withValues(alpha: 0.34),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: Colors.white, size: size),
        onPressed: onPressed,
      ),
    );
  }
}

class _BackdropThemeChip extends StatelessWidget {
  const _BackdropThemeChip({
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
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.emerald
              : Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppTheme.emerald
                : Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              theme.icon,
              size: 13.5,
              color: selected ? const Color(0xFF04130D) : AppTheme.goldSoft,
            ),
            const SizedBox(width: 5),
            Text(
              theme.label,
              style: TextStyle(
                color: selected ? const Color(0xFF04130D) : Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuranReciterFocal extends StatelessWidget {
  const _QuranReciterFocal({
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
    final decodePx = (132 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(160, 420);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 126,
          height: 126,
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
                color: AppTheme.emerald.withValues(alpha: 0.28),
                blurRadius: 24,
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              portraitAsset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              cacheWidth: decodePx,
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
        const SizedBox(height: 18),
        if (track.arabicTitle != null && track.arabicTitle!.isNotEmpty)
          Text(
            track.arabicTitle!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              height: 1.25,
              shadows: [Shadow(color: Colors.black87, blurRadius: 14)],
            ),
          ),
        const SizedBox(height: 14),
        _MiniEqualizer(controller: waveController, isPlaying: isPlaying),
      ],
    );
  }
}

class _MiniEqualizer extends StatelessWidget {
  const _MiniEqualizer({required this.controller, required this.isPlaying});

  final AnimationController controller;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, _) {
          return SizedBox(
            height: 22,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(16, (i) {
                final phase = (controller.value * 2 * pi) + i * 0.55;
                final h = isPlaying ? (5 + 14 * (0.5 + 0.5 * sin(phase))) : 4.5;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2.4),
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
                    color: isPlaying
                        ? null
                        : Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }
}
