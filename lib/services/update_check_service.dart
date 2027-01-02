import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_version.dart';

/// Metadata describing a newer public Sakinah release on GitHub.
@immutable
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.tagName,
    required this.releaseName,
    required this.apkDownloadUrl,
    required this.htmlUrl,
    this.releaseNotes = '',
    this.publishedAt,
  });

  final String latestVersion;
  final String tagName;
  final String releaseName;
  final String apkDownloadUrl;
  final String htmlUrl;
  final String releaseNotes;
  final DateTime? publishedAt;

  Map<String, dynamic> toJson() => {
    'latestVersion': latestVersion,
    'tagName': tagName,
    'releaseName': releaseName,
    'apkDownloadUrl': apkDownloadUrl,
    'htmlUrl': htmlUrl,
    'releaseNotes': releaseNotes,
    'publishedAt': publishedAt?.toUtc().toIso8601String(),
  };

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) => AppUpdateInfo(
    latestVersion: (json['latestVersion'] as String?) ?? '',
    tagName: (json['tagName'] as String?) ?? '',
    releaseName: (json['releaseName'] as String?) ?? '',
    apkDownloadUrl: (json['apkDownloadUrl'] as String?) ?? AppVersion.downloadPageUrl,
    htmlUrl: (json['htmlUrl'] as String?) ?? AppVersion.downloadPageUrl,
    releaseNotes: (json['releaseNotes'] as String?) ?? '',
    publishedAt: json['publishedAt'] is String
        ? DateTime.tryParse(json['publishedAt'] as String)
        : null,
  );
}

enum UpdateCheckStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  error,
}

/// Checks GitHub Releases for newer public Sakinah versions so users who
/// installed from the QR download link get a 1-tap update banner.
class UpdateCheckService extends ChangeNotifier {
  UpdateCheckService({
    this.client,
    this.currentVersion = AppVersion.current,
    this.skipPrefsInit = false,
    this.skipPlatformChannel = false,
  });

  static const _platform = MethodChannel('com.noorify.app.quran_app/platform');
  static const _dismissedVersionKey = 'sakinah_update_dismissed_v1';
  static const _lastCheckedMsKey = 'sakinah_update_last_checked_ms_v1';
  static const _cachedReleaseKey = 'sakinah_update_cached_release_v1';
  static const _checkThrottle = Duration(hours: 6);

  final http.Client? client;
  final String currentVersion;
  final bool skipPrefsInit;
  final bool skipPlatformChannel;

  /// Optional callback invoked when a newer stable GitHub release is discovered.
  void Function(AppUpdateInfo info)? onUpdateFound;

  SharedPreferences? _prefs;
  bool _initialized = false;
  bool _disposed = false;
  UpdateCheckStatus _status = UpdateCheckStatus.idle;
  AppUpdateInfo? _availableUpdate;
  String? _dismissedVersion;
  DateTime? _lastCheckedAt;
  String? _errorMessage;

  bool get initialized => _initialized;
  UpdateCheckStatus get status => _status;
  bool get isChecking => _status == UpdateCheckStatus.checking;
  AppUpdateInfo? get availableUpdate => _availableUpdate;
  DateTime? get lastCheckedAt => _lastCheckedAt;
  String? get errorMessage => _errorMessage;

  bool get hasUpdate =>
      _availableUpdate != null &&
      isVersionNewer(_availableUpdate!.latestVersion, currentVersion);

  bool get shouldShowBanner =>
      hasUpdate && _dismissedVersion != _availableUpdate!.latestVersion;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Parses semantic version strings like `v1.0.6`, `1.2.0+8`, `1.0.5`.
  /// Returns `null` for non-semver tags like `dev-preview`.
  static List<int>? parseSemver(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    cleaned = cleaned.split('+').first.split('-').first.trim();
    if (cleaned.isEmpty) return null;
    final parts = cleaned.split('.');
    if (parts.isEmpty || parts.length > 4) return null;
    final nums = <int>[];
    for (final part in parts) {
      final parsed = int.tryParse(part);
      if (parsed == null || parsed < 0) return null;
      nums.add(parsed);
    }
    while (nums.length < 3) {
      nums.add(0);
    }
    return nums;
  }

  /// Returns true strictly when [candidate] is a higher semantic version than [current].
  static bool isVersionNewer(String candidate, String current) {
    final candParts = parseSemver(candidate);
    final currParts = parseSemver(current);
    if (candParts == null || currParts == null) return false;
    final len = candParts.length > currParts.length
        ? candParts.length
        : currParts.length;
    for (var i = 0; i < len; i++) {
      final c = i < candParts.length ? candParts[i] : 0;
      final cur = i < currParts.length ? currParts[i] : 0;
      if (c > cur) return true;
      if (c < cur) return false;
    }
    return false;
  }

  Future<void> init({bool autoCheck = true}) async {
    if (_initialized) return;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _dismissedVersion = _prefs?.getString(_dismissedVersionKey);
        final lastMs = _prefs?.getInt(_lastCheckedMsKey);
        if (lastMs != null && lastMs > 0) {
          _lastCheckedAt = DateTime.fromMillisecondsSinceEpoch(lastMs);
        }
        final cachedRaw = _prefs?.getString(_cachedReleaseKey);
        if (cachedRaw != null && cachedRaw.isNotEmpty) {
          try {
            final info = AppUpdateInfo.fromJson(
              jsonDecode(cachedRaw) as Map<String, dynamic>,
            );
            if (isVersionNewer(info.latestVersion, currentVersion)) {
              _availableUpdate = info;
              _status = UpdateCheckStatus.updateAvailable;
            }
          } catch (_) {}
        }
      } catch (_) {}
    }
    _initialized = true;
    _safeNotify();

    if (autoCheck && !skipPrefsInit) {
      await checkForUpdates(force: false);
    }
  }

  /// Queries GitHub's `/releases/latest` endpoint and updates availability state.
  Future<bool> checkForUpdates({bool force = false}) async {
    if (_disposed) return false;
    if (!force &&
        _lastCheckedAt != null &&
        DateTime.now().difference(_lastCheckedAt!) < _checkThrottle) {
      return hasUpdate;
    }

    _status = UpdateCheckStatus.checking;
    _errorMessage = null;
    _safeNotify();

    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse(AppVersion.latestReleaseApiUrl);
      final resp = await httpClient
          .get(
            uri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Sakinah-App/${AppVersion.current}',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (resp.statusCode != 200) {
        _status = UpdateCheckStatus.error;
        _errorMessage = 'Could not reach release server (${resp.statusCode})';
        _safeNotify();
        return false;
      }

      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final isPrerelease = decoded['prerelease'] == true;
      final isDraft = decoded['draft'] == true;
      final tagName = (decoded['tag_name'] as String?)?.trim() ?? '';
      final parsed = parseSemver(tagName);

      _lastCheckedAt = DateTime.now();
      await _prefs?.setInt(
        _lastCheckedMsKey,
        _lastCheckedAt!.millisecondsSinceEpoch,
      );

      if (isPrerelease || isDraft || parsed == null) {
        _availableUpdate = null;
        _status = UpdateCheckStatus.upToDate;
        await _prefs?.remove(_cachedReleaseKey);
        _safeNotify();
        return false;
      }

      final cleanVersion = parsed.take(3).join('.');
      if (!isVersionNewer(cleanVersion, currentVersion)) {
        _availableUpdate = null;
        _status = UpdateCheckStatus.upToDate;
        await _prefs?.remove(_cachedReleaseKey);
        _safeNotify();
        return false;
      }

      var apkUrl = AppVersion.downloadPageUrl;
      final assets = (decoded['assets'] as List<dynamic>?) ?? const [];
      for (final item in assets) {
        if (item is! Map<String, dynamic>) continue;
        final name = (item['name'] as String?) ?? '';
        final url = (item['browser_download_url'] as String?) ?? '';
        if (name.toLowerCase().endsWith('.apk') && url.isNotEmpty) {
          apkUrl = url;
          break;
        }
      }

      final htmlUrl =
          (decoded['html_url'] as String?)?.trim().isNotEmpty == true
          ? (decoded['html_url'] as String).trim()
          : AppVersion.downloadPageUrl;
      final releaseName =
          (decoded['name'] as String?)?.trim().isNotEmpty == true
          ? (decoded['name'] as String).trim()
          : 'Sakinah v$cleanVersion';
      final body = (decoded['body'] as String?)?.trim() ?? '';
      final published = decoded['published_at'] is String
          ? DateTime.tryParse(decoded['published_at'] as String)
          : null;

      final info = AppUpdateInfo(
        latestVersion: cleanVersion,
        tagName: tagName,
        releaseName: releaseName,
        apkDownloadUrl: apkUrl,
        htmlUrl: htmlUrl,
        releaseNotes: body,
        publishedAt: published,
      );
      _availableUpdate = info;
      _status = UpdateCheckStatus.updateAvailable;
      await _prefs?.setString(_cachedReleaseKey, jsonEncode(info.toJson()));
      onUpdateFound?.call(info);
      _safeNotify();
      return true;
    } catch (_) {
      _status = UpdateCheckStatus.error;
      _errorMessage = 'Offline — check again when connected';
      _safeNotify();
      return false;
    } finally {
      if (client == null) httpClient.close();
    }
  }

  /// Hides the Home update banner for the currently announced version.
  Future<void> dismissCurrentUpdate() async {
    final version = _availableUpdate?.latestVersion;
    if (version == null || version.isEmpty) return;
    _dismissedVersion = version;
    _safeNotify();
    await _prefs?.setString(_dismissedVersionKey, version);
  }

  /// Opens the direct APK download URL (or download page fallback) via native browser.
  Future<bool> openUpdateDownload() async {
    final url = _availableUpdate?.apkDownloadUrl ?? AppVersion.downloadPageUrl;
    if (skipPlatformChannel) return true;
    try {
      final ok = await _platform.invokeMethod<bool>('openUrl', {'url': url});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
