import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/audio_models.dart';
import 'background_audio_handler.dart';
import 'download_service.dart';
import 'storage_service.dart';

enum PlayerRepeatMode { off, all, one }

/// Abstraction over audio playback so UI/unit tests can run without platform channels.
abstract class AudioBackend {
  Stream<Duration> get onPositionChanged;
  Stream<Duration> get onDurationChanged;
  Stream<PlayerState> get onPlayerStateChanged;
  Stream<void> get onPlayerComplete;

  Future<void> playUrl(String url);
  Future<void> playFile(String filePath);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> seek(Duration position);
  Future<void> setPlaybackRate(double rate);
  Future<void> dispose();
}

/// Default `audioplayers` backend supporting Android, iOS, Windows, and Web.
class AudioplayersBackend implements AudioBackend {
  AudioplayersBackend() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Stream<Duration> get onPositionChanged => _player.onPositionChanged;

  @override
  Stream<Duration> get onDurationChanged => _player.onDurationChanged;

  @override
  Stream<PlayerState> get onPlayerStateChanged => _player.onPlayerStateChanged;

  @override
  Stream<void> get onPlayerComplete => _player.onPlayerComplete;

  @override
  Future<void> playUrl(String url) => _player.play(UrlSource(url));

  @override
  Future<void> playFile(String filePath) =>
      _player.play(DeviceFileSource(filePath));

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setPlaybackRate(double rate) => _player.setPlaybackRate(rate);

  @override
  Future<void> dispose() => _player.dispose();
}

/// Central Spotify-like audio queue and playback controller.
class AudioPlayerService extends ChangeNotifier {
  AudioPlayerService({
    AudioBackend? backend,
    this.storage,
    this.downloads,
    this.enableBackgroundService = true,
  }) : _backend = backend ?? AudioplayersBackend() {
    _subscriptions.addAll([
      _backend.onPositionChanged.listen((pos) {
        _position = pos;
        if ((pos.inSeconds - _lastSyncedSecond).abs() >= 1) {
          _lastSyncedSecond = pos.inSeconds;
          _syncBackground();
        }
        notifyListeners();
      }),
      _backend.onDurationChanged.listen((dur) {
        _duration = dur;
        _syncBackground();
        notifyListeners();
      }),
      _backend.onPlayerStateChanged.listen((state) {
        _playerState = state;
        if (state == PlayerState.playing) {
          _isBuffering = false;
        }
        _syncBackground();
        notifyListeners();
      }),
      _backend.onPlayerComplete.listen((_) => _handleTrackComplete()),
    ]);
  }

  final AudioBackend _backend;
  final StorageService? storage;
  final DownloadService? downloads;
  final bool enableBackgroundService;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final Random _random = Random();
  NoorifyAudioHandler? _bgHandler;
  int _lastSyncedSecond = -1;
  bool _playingOfflineFile = false;

  List<AudioTrack> _queue = [];
  int _currentIndex = -1;
  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isBuffering = false;
  bool _shuffle = false;
  PlayerRepeatMode _repeatMode = PlayerRepeatMode.off;
  double _playbackSpeed = 1.0;
  String? _errorMessage;
  Timer? _sleepTimer;
  Duration? _sleepRemaining;
  bool _stopAfterCurrent = false;

  List<AudioTrack> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  AudioTrack? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;
  bool get isPlaying => _playerState == PlayerState.playing;
  bool get isBuffering => _isBuffering;
  Duration get position => _position;
  Duration get duration {
    if (_duration > Duration.zero) return _duration;
    final secs = currentTrack?.durationSeconds ?? 0;
    return secs > 0 ? Duration(seconds: secs) : Duration.zero;
  }

  bool get shuffle => _shuffle;
  PlayerRepeatMode get repeatMode => _repeatMode;
  double get playbackSpeed => _playbackSpeed;
  String? get errorMessage => _errorMessage;
  Duration? get sleepRemaining => _sleepRemaining;
  bool get stopAfterCurrent => _stopAfterCurrent;
  bool get playingOfflineFile => _playingOfflineFile;
  bool get backgroundControlsReady => _bgHandler != null;

  /// Registers Android/iOS lock-screen and notification shade media controls.
  Future<void> initBackgroundControls() async {
    if (!enableBackgroundService ||
        _bgHandler != null ||
        !NoorifyAudioHandler.isSupportedPlatform) {
      return;
    }
    try {
      final handler = NoorifyAudioHandler(
        onPlay: () async {
          if (!isPlaying) await togglePlayPause();
        },
        onPause: () async {
          if (isPlaying) await togglePlayPause();
        },
        onStop: () async {
          await _backend.stop();
          _playerState = PlayerState.stopped;
          _position = Duration.zero;
          _syncBackground();
          notifyListeners();
        },
        onSeek: seek,
        onSkipToNext: playNext,
        onSkipToPrevious: playPrevious,
        onSetSpeed: setSpeed,
      );

      await AudioService.init(
        builder: () => handler,
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.noorify.app.quran_app.audio',
          androidNotificationChannelName: 'Noorify Audio Playback',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
      _bgHandler = handler;
      _syncBackground();
      notifyListeners();
    } catch (_) {
      // Non-fatal fallback if platform audio service isn't available.
    }
  }

  void _syncBackground() {
    _bgHandler?.syncState(
      track: currentTrack,
      playing: isPlaying,
      buffering: _isBuffering,
      position: _position,
      duration: duration,
      speed: _playbackSpeed,
    );
  }

  Future<void> playTrack(
    AudioTrack track, {
    List<AudioTrack>? contextQueue,
  }) async {
    final targetQueue = contextQueue != null && contextQueue.isNotEmpty
        ? List<AudioTrack>.from(contextQueue)
        : [track];

    var idx = targetQueue.indexWhere((t) => t.id == track.id);
    if (idx == -1) {
      targetQueue.insert(0, track);
      idx = 0;
    }

    _queue = targetQueue;
    _currentIndex = idx;
    await _startCurrent();
  }

  Future<void> playPlaylist(
    AudioPlaylist playlist, {
    bool shuffled = false,
    int startIndex = 0,
  }) async {
    if (playlist.tracks.isEmpty) return;
    final list = List<AudioTrack>.from(playlist.tracks);
    if (shuffled) {
      _shuffle = true;
      list.shuffle(_random);
      _currentIndex = 0;
    } else {
      _currentIndex = startIndex.clamp(0, list.length - 1);
    }
    _queue = list;
    await _startCurrent();
  }

  Future<void> _startCurrent() async {
    final track = currentTrack;
    if (track == null) return;

    _errorMessage = null;
    _isBuffering = true;
    _position = Duration.zero;
    _lastSyncedSecond = -1;
    _duration = track.durationSeconds > 0
        ? Duration(seconds: track.durationSeconds)
        : Duration.zero;
    _syncBackground();
    notifyListeners();

    try {
      final offlinePath = downloads?.localPathFor(track.id);
      if (offlinePath != null) {
        _playingOfflineFile = true;
        await _backend.playFile(offlinePath);
      } else {
        _playingOfflineFile = false;
        await _backend.playUrl(track.streamUrl);
      }
      if (_playbackSpeed != 1.0) {
        await _backend.setPlaybackRate(_playbackSpeed);
      }
      _playerState = PlayerState.playing;
      _isBuffering = false;
      await storage?.recordRecent(track);
    } catch (e) {
      _isBuffering = false;
      _playingOfflineFile = false;
      _playerState = PlayerState.stopped;
      _errorMessage = 'Could not stream audio. Check connection and tap retry.';
    }
    _syncBackground();
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (currentTrack == null) return;
    if (isPlaying) {
      await _backend.pause();
      _playerState = PlayerState.paused;
    } else if (_playerState == PlayerState.paused) {
      await _backend.resume();
      _playerState = PlayerState.playing;
    } else {
      await _startCurrent();
    }
    _syncBackground();
    notifyListeners();
  }

  Future<void> retryCurrent() => _startCurrent();

  Future<void> seek(Duration target) async {
    _position = target;
    _syncBackground();
    notifyListeners();
    try {
      await _backend.seek(target);
    } catch (_) {}
  }

  Future<void> playNext() async {
    if (_queue.isEmpty) return;

    if (_shuffle && _queue.length > 1) {
      var next = _random.nextInt(_queue.length);
      if (next == _currentIndex) {
        next = (next + 1) % _queue.length;
      }
      _currentIndex = next;
      await _startCurrent();
      return;
    }

    if (_currentIndex + 1 < _queue.length) {
      _currentIndex++;
      await _startCurrent();
    } else if (_repeatMode == PlayerRepeatMode.all) {
      _currentIndex = 0;
      await _startCurrent();
    } else {
      await _backend.stop();
      _playerState = PlayerState.stopped;
      _position = Duration.zero;
      notifyListeners();
    }
  }

  Future<void> playPrevious() async {
    if (_queue.isEmpty) return;
    if (_position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }
    if (_currentIndex > 0) {
      _currentIndex--;
      await _startCurrent();
    } else if (_repeatMode == PlayerRepeatMode.all) {
      _currentIndex = _queue.length - 1;
      await _startCurrent();
    } else {
      await seek(Duration.zero);
    }
  }

  void addToQueue(AudioTrack track) {
    if (_queue.isEmpty) {
      playTrack(track);
      return;
    }
    if (!_queue.any((t) => t.id == track.id)) {
      _queue.add(track);
      notifyListeners();
    }
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeatMode = switch (_repeatMode) {
      PlayerRepeatMode.off => PlayerRepeatMode.all,
      PlayerRepeatMode.all => PlayerRepeatMode.one,
      PlayerRepeatMode.one => PlayerRepeatMode.off,
    };
    notifyListeners();
  }

  Future<void> setSpeed(double rate) async {
    _playbackSpeed = rate;
    notifyListeners();
    try {
      await _backend.setPlaybackRate(rate);
    } catch (_) {}
  }

  /// Sets a sleep countdown timer or stops playback after the current track.
  void setSleepTimer(Duration? duration, {bool afterCurrentTrack = false}) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepRemaining = null;
    _stopAfterCurrent = afterCurrentTrack;

    if (duration != null && duration > Duration.zero) {
      _sleepRemaining = duration;
      _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final left = _sleepRemaining;
        if (left == null || left.inSeconds <= 1) {
          timer.cancel();
          _sleepTimer = null;
          _sleepRemaining = null;
          _backend.pause();
          _playerState = PlayerState.paused;
          notifyListeners();
        } else {
          _sleepRemaining = Duration(seconds: left.inSeconds - 1);
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  Future<void> _handleTrackComplete() async {
    if (_stopAfterCurrent) {
      _stopAfterCurrent = false;
      _playerState = PlayerState.stopped;
      _position = Duration.zero;
      notifyListeners();
      return;
    }
    if (_repeatMode == PlayerRepeatMode.one) {
      await _startCurrent();
      return;
    }
    await playNext();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _backend.dispose();
    super.dispose();
  }
}
