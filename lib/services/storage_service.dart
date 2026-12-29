import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audio_models.dart';

/// Persists liked tracks, recently played items, and custom user playlists.
class StorageService extends ChangeNotifier {
  StorageService({this.skipPrefsInit = false});

  static const _likedKey = 'noorify_liked_tracks_v1';
  static const _recentKey = 'noorify_recent_tracks_v1';
  static const _playlistsKey = 'noorify_custom_playlists_v1';
  static const _playbackKey = 'noorify_playback_checkpoint_v1';
  static const _completedKey = 'noorify_completed_tracks_v1';

  final bool skipPrefsInit;
  SharedPreferences? _prefs;

  final List<String> _likedIds = [];
  final List<AudioTrack> _recentTracks = [];
  final List<UserCustomPlaylist> _customPlaylists = [];
  final Set<String> _completedTrackIds = {};
  PlaybackCheckpoint? _playbackCheckpoint;
  bool _initialized = false;

  bool get initialized => _initialized;
  List<String> get likedIds => List.unmodifiable(_likedIds);
  List<AudioTrack> get recentTracks => List.unmodifiable(_recentTracks);
  List<UserCustomPlaylist> get customPlaylists =>
      List.unmodifiable(_customPlaylists);
  List<String> get completedTrackIds => List.unmodifiable(_completedTrackIds);
  PlaybackCheckpoint? get playbackCheckpoint => _playbackCheckpoint;

  Future<void> init() async {
    if (_initialized) return;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _loadFromPrefs();
      } catch (_) {
        // Safe fallback to in-memory persistence if platform storage unavailable.
      }
    }
    _initialized = true;
    notifyListeners();
  }

  void _loadFromPrefs() {
    final prefs = _prefs;
    if (prefs == null) return;

    final liked = prefs.getStringList(_likedKey);
    if (liked != null) {
      _likedIds
        ..clear()
        ..addAll(liked);
    }

    final recentRaw = prefs.getString(_recentKey);
    if (recentRaw != null && recentRaw.isNotEmpty) {
      try {
        final list = jsonDecode(recentRaw) as List<dynamic>;
        _recentTracks
          ..clear()
          ..addAll(
            list.map((e) => AudioTrack.fromJson(e as Map<String, dynamic>)),
          );
      } catch (_) {}
    }

    final playlistsRaw = prefs.getString(_playlistsKey);
    if (playlistsRaw != null && playlistsRaw.isNotEmpty) {
      try {
        final list = jsonDecode(playlistsRaw) as List<dynamic>;
        _customPlaylists
          ..clear()
          ..addAll(
            list.map(
              (e) => UserCustomPlaylist.fromJson(e as Map<String, dynamic>),
            ),
          );
      } catch (_) {}
    }

    final playbackRaw = prefs.getString(_playbackKey);
    if (playbackRaw != null && playbackRaw.isNotEmpty) {
      try {
        _playbackCheckpoint = PlaybackCheckpoint.fromJson(
          jsonDecode(playbackRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    _completedTrackIds
      ..clear()
      ..addAll(prefs.getStringList(_completedKey) ?? const []);
  }

  bool isLiked(String trackId) => _likedIds.contains(trackId);

  Future<void> toggleLike(AudioTrack track) async {
    if (_likedIds.contains(track.id)) {
      _likedIds.remove(track.id);
    } else {
      _likedIds.insert(0, track.id);
    }
    notifyListeners();
    await _prefs?.setStringList(_likedKey, _likedIds);
  }

  Future<void> recordRecent(AudioTrack track) async {
    _recentTracks.removeWhere((t) => t.id == track.id);
    _recentTracks.insert(0, track);
    if (_recentTracks.length > 25) {
      _recentTracks.removeRange(25, _recentTracks.length);
    }
    notifyListeners();
    await _prefs?.setString(
      _recentKey,
      jsonEncode(_recentTracks.map((t) => t.toJson()).toList()),
    );
  }

  bool isCompleted(String trackId) => _completedTrackIds.contains(trackId);

  Future<void> recordCompleted(AudioTrack track) async {
    if (!_completedTrackIds.add(track.id)) return;
    notifyListeners();
    await _prefs?.setStringList(_completedKey, _completedTrackIds.toList());
  }

  Future<void> savePlaybackCheckpoint({
    required List<AudioTrack> queue,
    required int currentIndex,
    required Duration position,
  }) async {
    if (queue.isEmpty || currentIndex < 0 || currentIndex >= queue.length) {
      return;
    }
    _playbackCheckpoint = PlaybackCheckpoint(
      queue: List<AudioTrack>.unmodifiable(queue),
      currentIndex: currentIndex,
      position: position,
    );
    await _prefs?.setString(
      _playbackKey,
      jsonEncode(_playbackCheckpoint!.toJson()),
    );
  }

  Future<UserCustomPlaylist> createPlaylist(String name) async {
    final trimmed = name.trim();
    final playlist = UserCustomPlaylist(
      id: 'user-pl-${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed.isEmpty ? 'My Islamic Mix' : trimmed,
      trackIds: const [],
    );
    _customPlaylists.insert(0, playlist);
    notifyListeners();
    await _savePlaylists();
    return playlist;
  }

  Future<void> addTrackToPlaylist(String playlistId, String trackId) async {
    final index = _customPlaylists.indexWhere((p) => p.id == playlistId);
    if (index == -1) return;
    final current = _customPlaylists[index];
    if (current.trackIds.contains(trackId)) return;
    _customPlaylists[index] = UserCustomPlaylist(
      id: current.id,
      name: current.name,
      trackIds: [...current.trackIds, trackId],
    );
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _customPlaylists.removeWhere((p) => p.id == playlistId);
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> _savePlaylists() async {
    await _prefs?.setString(
      _playlistsKey,
      jsonEncode(_customPlaylists.map((p) => p.toJson()).toList()),
    );
  }

  /// Merges synced likes, playlists, and recent tracks from a remote/sync snapshot.
  Future<void> mergeRemoteSnapshot({
    required List<String> likedIds,
    required List<UserCustomPlaylist> customPlaylists,
    required List<AudioTrack> recentTracks,
    List<String> completedTrackIds = const [],
    PlaybackCheckpoint? playbackCheckpoint,
  }) async {
    for (final id in likedIds.reversed) {
      if (!_likedIds.contains(id)) {
        _likedIds.insert(0, id);
      }
    }

    for (final remotePl in customPlaylists) {
      final existingIdx = _customPlaylists.indexWhere(
        (p) => p.id == remotePl.id,
      );
      if (existingIdx == -1) {
        _customPlaylists.add(remotePl);
      } else {
        final mergedIds = {
          ..._customPlaylists[existingIdx].trackIds,
          ...remotePl.trackIds,
        }.toList();
        _customPlaylists[existingIdx] = UserCustomPlaylist(
          id: remotePl.id,
          name: remotePl.name,
          trackIds: mergedIds,
        );
      }
    }

    for (final t in recentTracks.reversed) {
      if (!_recentTracks.any((r) => r.id == t.id)) {
        _recentTracks.add(t);
      }
    }
    if (_recentTracks.length > 25) {
      _recentTracks.removeRange(25, _recentTracks.length);
    }
    _completedTrackIds.addAll(completedTrackIds);
    _playbackCheckpoint ??= playbackCheckpoint;

    notifyListeners();
    await _prefs?.setStringList(_likedKey, _likedIds);
    await _savePlaylists();
    await _prefs?.setString(
      _recentKey,
      jsonEncode(_recentTracks.map((t) => t.toJson()).toList()),
    );
    await _prefs?.setStringList(_completedKey, _completedTrackIds.toList());
    if (_playbackCheckpoint != null) {
      await _prefs?.setString(
        _playbackKey,
        jsonEncode(_playbackCheckpoint!.toJson()),
      );
    }
  }

  /// Clears all locally stored user likes, playlists, recents, and checkpoints.
  Future<void> clearAllUserData() async {
    _likedIds.clear();
    _recentTracks.clear();
    _customPlaylists.clear();
    _completedTrackIds.clear();
    _playbackCheckpoint = null;
    notifyListeners();
    await _prefs?.remove(_likedKey);
    await _prefs?.remove(_recentKey);
    await _prefs?.remove(_playlistsKey);
    await _prefs?.remove(_playbackKey);
    await _prefs?.remove(_completedKey);
  }
}

class PlaybackCheckpoint {
  const PlaybackCheckpoint({
    required this.queue,
    required this.currentIndex,
    required this.position,
  });

  final List<AudioTrack> queue;
  final int currentIndex;
  final Duration position;

  AudioTrack get currentTrack => queue[currentIndex];

  Map<String, dynamic> toJson() => {
    'queue': queue.map((track) => track.toJson()).toList(),
    'currentIndex': currentIndex,
    'positionMs': position.inMilliseconds,
  };

  factory PlaybackCheckpoint.fromJson(Map<String, dynamic> json) {
    final tracks = (json['queue'] as List<dynamic>)
        .map((item) => AudioTrack.fromJson(item as Map<String, dynamic>))
        .toList();
    final index = (json['currentIndex'] as int?) ?? 0;
    if (tracks.isEmpty || index < 0 || index >= tracks.length) {
      throw const FormatException('Invalid playback checkpoint queue');
    }
    return PlaybackCheckpoint(
      queue: tracks,
      currentIndex: index,
      position: Duration(milliseconds: (json['positionMs'] as int?) ?? 0),
    );
  }
}
