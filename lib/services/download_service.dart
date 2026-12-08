import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audio_models.dart';
import 'download_access_service.dart';

/// Downloads and caches MP3 audio tracks locally using Dio + path_provider.
class DownloadService extends ChangeNotifier {
  DownloadService({Dio? dio, this.skipPrefsInit = false, this.access})
    : _dio = dio ?? Dio();

  static const _downloadsKey = 'noorify_downloaded_tracks_v1';

  final Dio _dio;
  final bool skipPrefsInit;
  final DownloadAccessService? access;
  SharedPreferences? _prefs;

  final Map<String, String> _localPaths = {};
  final Map<String, AudioTrack> _downloadedMeta = {};
  final Map<String, double> _progress = {};
  final Map<String, CancelToken> _cancelTokens = {};
  bool _initialized = false;
  String? _lastError;

  bool get initialized => _initialized;
  String? get lastError => _lastError;
  bool get supportedOnPlatform => !kIsWeb;

  List<AudioTrack> get downloadedTracks =>
      _downloadedMeta.values.toList(growable: false);

  bool isDownloaded(String trackId) => _localPaths.containsKey(trackId);
  bool isDownloading(String trackId) => _progress.containsKey(trackId);
  double progressFor(String trackId) => _progress[trackId] ?? 0.0;

  String? localPathFor(String trackId) {
    final path = _localPaths[trackId];
    if (path == null) return null;
    if (!kIsWeb && File(path).existsSync()) {
      return path;
    }
    return null;
  }

  Future<void> init() async {
    if (_initialized) return;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _loadSaved();
      } catch (_) {}
    }
    _initialized = true;
    notifyListeners();
  }

  void _loadSaved() {
    final raw = _prefs?.getString(_downloadsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final path = map['localPath'] as String?;
        final trackJson = map['track'] as Map<String, dynamic>?;
        if (path != null &&
            trackJson != null &&
            !kIsWeb &&
            File(path).existsSync()) {
          final track = AudioTrack.fromJson(trackJson);
          _localPaths[track.id] = path;
          _downloadedMeta[track.id] = track;
        }
      }
    } catch (_) {}
  }

  /// Downloads [track] into app documents directory and records local metadata.
  Future<bool> downloadTrack(AudioTrack track) async {
    if (kIsWeb) return false;
    if (isDownloaded(track.id) || isDownloading(track.id)) return true;
    if (access != null) {
      try {
        if (!await access!.authorizeDownload()) {
          _lastError =
              access!.statusMessage ?? 'Watch an ad or subscribe to download.';
          notifyListeners();
          return false;
        }
      } catch (error) {
        _lastError = 'Could not authorize this download: $error';
        notifyListeners();
        return false;
      }
    }

    final token = CancelToken();
    _cancelTokens[track.id] = token;
    _progress[track.id] = 0.0;
    notifyListeners();

    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final audioDir = Directory(
        '${docsDir.path}${Platform.pathSeparator}noorify_audio',
      );
      if (!audioDir.existsSync()) {
        await audioDir.create(recursive: true);
      }

      final safeName = track.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final filePath = '${audioDir.path}${Platform.pathSeparator}$safeName.mp3';

      await _dio.download(
        track.streamUrl,
        filePath,
        cancelToken: token,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            _progress[track.id] = (received / total).clamp(0.0, 1.0);
            notifyListeners();
          }
        },
      );

      _progress.remove(track.id);
      _cancelTokens.remove(track.id);
      _localPaths[track.id] = filePath;
      _downloadedMeta[track.id] = track;
      _lastError = null;
      await _persist();
      notifyListeners();
      return true;
    } on DioException catch (error) {
      _lastError = 'Download failed: ${error.message ?? 'network error'}';
      _progress.remove(track.id);
      _cancelTokens.remove(track.id);
      notifyListeners();
      return false;
    } catch (error) {
      _lastError = 'Download failed: $error';
      _progress.remove(track.id);
      _cancelTokens.remove(track.id);
      notifyListeners();
      return false;
    }
  }

  void cancelDownload(String trackId) {
    _cancelTokens[trackId]?.cancel();
    _cancelTokens.remove(trackId);
    _progress.remove(trackId);
    notifyListeners();
  }

  Future<void> deleteDownload(String trackId) async {
    final path = _localPaths.remove(trackId);
    _downloadedMeta.remove(trackId);
    if (path != null && !kIsWeb) {
      try {
        final file = File(path);
        if (file.existsSync()) {
          await file.delete();
        }
      } catch (_) {}
    }
    await _persist();
    notifyListeners();
  }

  Future<void> downloadTracks(List<AudioTrack> tracks) async {
    for (final t in tracks) {
      if (!isDownloaded(t.id)) {
        await downloadTrack(t);
      }
    }
  }

  Future<void> _persist() async {
    final payload = _downloadedMeta.entries
        .map(
          (e) => {'localPath': _localPaths[e.key], 'track': e.value.toJson()},
        )
        .toList();
    await _prefs?.setString(_downloadsKey, jsonEncode(payload));
  }

  /// Helper used in unit tests to inject a pre-downloaded entry without disk I/O.
  @visibleForTesting
  void debugRegisterDownload(AudioTrack track, String localPath) {
    _localPaths[track.id] = localPath;
    _downloadedMeta[track.id] = track;
    notifyListeners();
  }
}
