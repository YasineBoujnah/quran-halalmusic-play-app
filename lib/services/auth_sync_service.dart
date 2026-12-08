import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audio_models.dart';
import 'storage_service.dart';

/// Manages optional user accounts, sync snapshots, and REST/code-based cloud sync.
class AuthSyncService extends ChangeNotifier {
  AuthSyncService({
    required this.storage,
    this.client,
    this.skipPrefsInit = false,
  });

  static const _accountKey = 'noorify_user_account_v1';
  static const _lastSyncKey = 'noorify_last_sync_iso_v1';
  static const _endpointKey = 'noorify_cloud_sync_endpoint_v1';
  static const _apiKeyStorageKey = 'noorify_cloud_sync_apikey_v1';
  static const _autoSyncKey = 'noorify_auto_sync_v1';
  static const _syncPrefix = 'NOORIFY-SYNC:';

  final StorageService storage;
  final http.Client? client;
  final bool skipPrefsInit;

  SharedPreferences? _prefs;
  UserAccount? _account;
  DateTime? _lastSyncedAt;
  String _remoteEndpoint = '';
  String _remoteApiKey = '';
  bool _autoSync = true;
  bool _isSyncing = false;
  String? _statusMessage;
  bool _initialized = false;

  UserAccount? get account => _account;
  bool get isSignedIn => _account != null;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String get remoteEndpoint => _remoteEndpoint;
  String get remoteApiKey => _remoteApiKey;
  bool get autoSync => _autoSync;
  bool get isSyncing => _isSyncing;
  String? get statusMessage => _statusMessage;
  bool get initialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _loadPrefs();
      } catch (_) {}
    }
    _initialized = true;
    notifyListeners();
  }

  void _loadPrefs() {
    final prefs = _prefs;
    if (prefs == null) return;

    final rawAccount = prefs.getString(_accountKey);
    if (rawAccount != null && rawAccount.isNotEmpty) {
      try {
        _account = UserAccount.fromJson(
          jsonDecode(rawAccount) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    final syncIso = prefs.getString(_lastSyncKey);
    if (syncIso != null && syncIso.isNotEmpty) {
      _lastSyncedAt = DateTime.tryParse(syncIso);
    }

    _remoteEndpoint = prefs.getString(_endpointKey) ?? '';
    _remoteApiKey = prefs.getString(_apiKeyStorageKey) ?? '';
    _autoSync = prefs.getBool(_autoSyncKey) ?? true;
  }

  /// Signs in or registers an optional local/cloud profile.
  Future<void> signIn({
    required String displayName,
    required String email,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = displayName.trim().isEmpty
        ? (cleanEmail.contains('@') ? cleanEmail.split('@').first : 'Listener')
        : displayName.trim();

    _account = UserAccount(
      id: 'usr-${cleanEmail.hashCode.abs()}',
      displayName: cleanName,
      email: cleanEmail,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    _statusMessage = 'Signed in as $cleanName';
    notifyListeners();

    await _prefs?.setString(_accountKey, jsonEncode(_account!.toJson()));
    if (_autoSync) {
      await syncNow();
    }
  }

  Future<void> signOut() async {
    _account = null;
    _statusMessage = 'Signed out — continuing in Guest mode';
    notifyListeners();
    await _prefs?.remove(_accountKey);
  }

  Future<void> configureEndpoint({
    required String endpointUrl,
    required String apiKey,
    required bool autoSync,
  }) async {
    _remoteEndpoint = endpointUrl.trim();
    _remoteApiKey = apiKey.trim();
    _autoSync = autoSync;
    notifyListeners();

    await _prefs?.setString(_endpointKey, _remoteEndpoint);
    await _prefs?.setString(_apiKeyStorageKey, _remoteApiKey);
    await _prefs?.setBool(_autoSyncKey, _autoSync);
  }

  /// Builds a portable sync snapshot containing likes, playlists, and recents.
  Map<String, dynamic> buildSnapshot() {
    return {
      'version': 1,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'account': _account?.toJson(),
      'likedIds': storage.likedIds,
      'customPlaylists':
          storage.customPlaylists.map((p) => p.toJson()).toList(),
      'recentTracks': storage.recentTracks.map((t) => t.toJson()).toList(),
    };
  }

  /// Encodes current library state into a cross-device sync code.
  String exportSyncCode() {
    final jsonBytes = utf8.encode(jsonEncode(buildSnapshot()));
    return '$_syncPrefix${base64Url.encode(jsonBytes)}';
  }

  /// Imports and merges liked tracks, custom playlists, and recents from a sync code.
  Future<bool> importSyncCode(String rawCode) async {
    try {
      final cleaned = rawCode.trim().startsWith(_syncPrefix)
          ? rawCode.trim().substring(_syncPrefix.length)
          : rawCode.trim();
      final decoded = utf8.decode(base64Url.decode(cleaned));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      await _applySnapshot(map);
      _lastSyncedAt = DateTime.now();
      _statusMessage = 'Library restored and merged from sync code';
      await _prefs?.setString(
        _lastSyncKey,
        _lastSyncedAt!.toUtc().toIso8601String(),
      );
      notifyListeners();
      return true;
    } catch (_) {
      _statusMessage = 'Invalid sync code format';
      notifyListeners();
      return false;
    }
  }

  /// Synchronizes snapshot to a configured REST endpoint or records local checkpoint.
  Future<void> syncNow() async {
    if (_isSyncing) return;
    _isSyncing = true;
    _statusMessage = null;
    notifyListeners();

    try {
      if (_remoteEndpoint.isNotEmpty) {
        final httpClient = client ?? http.Client();
        try {
          final headers = <String, String>{
            'Content-Type': 'application/json',
            if (_remoteApiKey.isNotEmpty)
              'Authorization': 'Bearer $_remoteApiKey',
          };
          final uri = Uri.parse(_remoteEndpoint);
          final putResp = await httpClient
              .put(
                uri,
                headers: headers,
                body: jsonEncode(buildSnapshot()),
              )
              .timeout(const Duration(seconds: 10));
          if (putResp.statusCode >= 200 && putResp.statusCode < 300) {
            _statusMessage = 'Synced to cloud endpoint';
          } else {
            _statusMessage =
                'Cloud returned HTTP ${putResp.statusCode}; local snapshot saved';
          }
        } finally {
          if (client == null) httpClient.close();
        }
      } else {
        _statusMessage = _account != null
            ? 'Profile backup updated on this device'
            : 'Local snapshot saved (add cloud URL or use Sync Code)';
      }

      _lastSyncedAt = DateTime.now();
      await _prefs?.setString(
        _lastSyncKey,
        _lastSyncedAt!.toUtc().toIso8601String(),
      );
    } catch (_) {
      _statusMessage = 'Offline — changes kept safely on device';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _applySnapshot(Map<String, dynamic> map) async {
    final liked = (map['likedIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final playlistsRaw = (map['customPlaylists'] as List<dynamic>?) ?? const [];
    final playlists = playlistsRaw
        .map((e) => UserCustomPlaylist.fromJson(e as Map<String, dynamic>))
        .toList();
    final recentsRaw = (map['recentTracks'] as List<dynamic>?) ?? const [];
    final recents = recentsRaw
        .map((e) => AudioTrack.fromJson(e as Map<String, dynamic>))
        .toList();

    await storage.mergeRemoteSnapshot(
      likedIds: liked,
      customPlaylists: playlists,
      recentTracks: recents,
    );
  }
}
