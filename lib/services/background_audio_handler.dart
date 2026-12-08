import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../models/audio_models.dart';

/// Bridges Noorify playback actions and metadata with Android/iOS lock-screen controls.
class NoorifyAudioHandler extends BaseAudioHandler with SeekHandler {
  NoorifyAudioHandler({
    required this.onPlay,
    required this.onPause,
    required this.onStop,
    required this.onSeek,
    required this.onSkipToNext,
    required this.onSkipToPrevious,
    required this.onSetSpeed,
  });

  final Future<void> Function() onPlay;
  final Future<void> Function() onPause;
  final Future<void> Function() onStop;
  final Future<void> Function(Duration position) onSeek;
  final Future<void> Function() onSkipToNext;
  final Future<void> Function() onSkipToPrevious;
  final Future<void> Function(double speed) onSetSpeed;

  static bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);

  /// Updates the OS media notification card and lock-screen transport state.
  void syncState({
    required AudioTrack? track,
    required bool playing,
    required bool buffering,
    required Duration position,
    required Duration duration,
    required double speed,
  }) {
    if (track != null) {
      mediaItem.add(
        MediaItem(
          id: track.id,
          album: track.kind.label,
          title: track.title,
          artist: track.artist,
          displaySubtitle: track.subtitle,
          duration: duration > Duration.zero ? duration : null,
        ),
      );
    }

    final processingState = buffering
        ? AudioProcessingState.buffering
        : track == null
            ? AudioProcessingState.idle
            : AudioProcessingState.ready;

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.setSpeed,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: processingState,
        playing: playing,
        updatePosition: position,
        speed: speed,
      ),
    );
  }

  @override
  Future<void> play() => onPlay();

  @override
  Future<void> pause() => onPause();

  @override
  Future<void> stop() => onStop();

  @override
  Future<void> seek(Duration position) => onSeek(position);

  @override
  Future<void> skipToNext() => onSkipToNext();

  @override
  Future<void> skipToPrevious() => onSkipToPrevious();

  @override
  Future<void> setSpeed(double speed) => onSetSpeed(speed);
}
