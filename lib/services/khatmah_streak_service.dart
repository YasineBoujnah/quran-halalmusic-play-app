import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/auth_config.dart';
import '../data/quran_juz_catalog.dart';

enum KhatmahGoalType { minutes, hizb }

/// Tracks daily Quran reading/listening goals (minutes or Hizb/day), daily
/// streaks, automatic Juz (1–30) & Surah (1–114) completion, and Firebase sync
/// via Sakinah's `/api/app/sync` backend endpoint.
class KhatmahStreakService extends ChangeNotifier {
  KhatmahStreakService({
    this.client,
    this.skipPrefsInit = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const _storageKey = 'sakinah_khatmah_streak_v1';

  final http.Client? client;
  final bool skipPrefsInit;
  final DateTime Function() _clock;

  SharedPreferences? _prefs;
  bool _initialized = false;
  bool _disposed = false;
  bool _syncing = false;
  DateTime? _lastCloudSyncAt;

  KhatmahGoalType _goalType = KhatmahGoalType.minutes;
  int _dailyMinutesGoal = 10;
  int _dailyHizbGoal = 1;

  String _todayDateKey = '';
  int _todaySeconds = 0;
  int _todayVersesRead = 0;
  int _longestStreakDays = 0;
  int _khatmahCount = 0;
  final Set<String> _activeDateKeys = {};
  final Set<int> _completedSurahs = {};
  DateTime _updatedAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get initialized => _initialized;
  bool get isSyncing => _syncing;
  DateTime? get lastCloudSyncAt => _lastCloudSyncAt;
  KhatmahGoalType get goalType => _goalType;
  int get dailyMinutesGoal => _dailyMinutesGoal;
  int get dailyHizbGoal => _dailyHizbGoal;
  int get todaySeconds {
    _ensureTodayDate();
    return _todaySeconds;
  }

  int get todayMinutes => todaySeconds ~/ 60;
  int get todayVersesRead {
    _ensureTodayDate();
    return _todayVersesRead;
  }

  /// Effective Hizb fraction completed today (combining verses read + listening time).
  double get todayHizbProgress {
    _ensureTodayDate();
    final byVerses = _todayVersesRead / QuranJuzCatalog.approxVersesPerHizb;
    final byTime = _todaySeconds / QuranJuzCatalog.approxSecondsPerHizb;
    return byVerses > byTime ? byVerses : byTime;
  }

  /// Progress (0.0..1.0) toward today's configured reading/listening goal.
  double get dailyGoalProgress {
    _ensureTodayDate();
    if (_goalType == KhatmahGoalType.hizb) {
      final target = _dailyHizbGoal.clamp(1, 10);
      return (todayHizbProgress / target).clamp(0.0, 1.0);
    }
    final targetSecs = _dailyMinutesGoal.clamp(5, 180) * 60;
    return (_todaySeconds / targetSecs).clamp(0.0, 1.0);
  }

  bool get dailyGoalMet => dailyGoalProgress >= 1.0;

  Set<int> get completedSurahs => Set.unmodifiable(_completedSurahs);
  int get completedSurahCount => _completedSurahs.length;
  int get completedJuzCount => QuranJuzCatalog.completedJuzCount(_completedSurahs);
  double get khatmahProgress =>
      (_completedSurahs.length / QuranJuzCatalog.totalSurahs).clamp(0.0, 1.0);
  int get khatmahCount => _khatmahCount;
  Set<String> get activeDateKeys => Set.unmodifiable(_activeDateKeys);
  int get longestStreakDays =>
      _longestStreakDays < currentStreakDays ? currentStreakDays : _longestStreakDays;

  /// Active consecutive days ending today or yesterday (so streak doesn't vanish at midnight).
  int get currentStreakDays {
    if (_activeDateKeys.isEmpty) return 0;
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = dateKeyOf(today);
    final yesterdayKey = dateKeyOf(today.subtract(const Duration(days: 1)));

    DateTime cursor;
    if (_activeDateKeys.contains(todayKey)) {
      cursor = today;
    } else if (_activeDateKeys.contains(yesterdayKey)) {
      cursor = today.subtract(const Duration(days: 1));
    } else {
      return 0;
    }

    var streak = 0;
    while (_activeDateKeys.contains(dateKeyOf(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Returns the last 7 calendar days (oldest -> today) and whether each day had Quran activity.
  List<({String dateKey, int weekday, bool active})> get last7DaysActivity {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (var i = 6; i >= 0; i--)
        () {
          final d = today.subtract(Duration(days: i));
          final k = dateKeyOf(d);
          return (
            dateKey: k,
            weekday: d.weekday,
            active: _activeDateKeys.contains(k),
          );
        }(),
    ];
  }

  static String dateKeyOf(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _ensureTodayDate() {
    final currentKey = dateKeyOf(_clock());
    if (_todayDateKey != currentKey) {
      _todayDateKey = currentKey;
      _todaySeconds = 0;
      _todayVersesRead = 0;
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _todayDateKey = dateKeyOf(_clock());
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        final raw = _prefs?.getString(_storageKey);
        if (raw != null && raw.isNotEmpty) {
          _applyJson(jsonDecode(raw) as Map<String, dynamic>, merge: false);
        }
      } catch (_) {}
    }
    _ensureTodayDate();
    _initialized = true;
    _safeNotify();
  }

  Future<void> setDailyGoal({
    required KhatmahGoalType type,
    int? minutes,
    int? hizb,
  }) async {
    _goalType = type;
    if (minutes != null) {
      _dailyMinutesGoal = minutes.clamp(5, 180);
    }
    if (hizb != null) {
      _dailyHizbGoal = hizb.clamp(1, 10);
    }
    _updatedAt = _clock().toUtc();
    _safeNotify();
    await _persist();
  }

  /// Records active Quran listening or reading seconds toward today's goal and streak.
  Future<void> recordActivitySeconds(int seconds, {int versesRead = 0}) async {
    if (seconds <= 0 && versesRead <= 0) return;
    _ensureTodayDate();
    if (seconds > 0) _todaySeconds += seconds;
    if (versesRead > 0) _todayVersesRead += versesRead;

    // Count day as active once the user reads/listens for >= 30s or >= 3 verses.
    if (_todaySeconds >= 30 || _todayVersesRead >= 3) {
      _activeDateKeys.add(_todayDateKey);
      _pruneOldDates();
      final streak = currentStreakDays;
      if (streak > _longestStreakDays) {
        _longestStreakDays = streak;
      }
    }
    _updatedAt = _clock().toUtc();
    _safeNotify();
    await _persist();
  }

  /// Marks a Surah (1..114) completed automatically from audio playback or Mushaf reading.
  Future<void> markSurahCompleted(int surahNumber) async {
    if (surahNumber < 1 || surahNumber > 114) return;
    _ensureTodayDate();
    final added = _completedSurahs.add(surahNumber);
    _activeDateKeys.add(_todayDateKey);
    _pruneOldDates();
    final streak = currentStreakDays;
    if (streak > _longestStreakDays) {
      _longestStreakDays = streak;
    }
    if (_completedSurahs.length >= QuranJuzCatalog.totalSurahs) {
      _khatmahCount += 1;
    }
    if (!added && _khatmahCount == 0) {
      _safeNotify();
      await _persist();
      return;
    }
    _updatedAt = _clock().toUtc();
    _safeNotify();
    await _persist();
  }

  /// Toggles manual Surah completion inside the Khatmah sheet.
  Future<void> toggleSurahCompleted(int surahNumber) async {
    if (surahNumber < 1 || surahNumber > 114) return;
    if (_completedSurahs.contains(surahNumber)) {
      _completedSurahs.remove(surahNumber);
      _updatedAt = _clock().toUtc();
      _safeNotify();
      await _persist();
    } else {
      await markSurahCompleted(surahNumber);
    }
  }

  /// Starts a fresh Khatmah cycle while preserving total completed Khatmah count and streak.
  Future<void> startNewKhatmah() async {
    _completedSurahs.clear();
    _updatedAt = _clock().toUtc();
    _safeNotify();
    await _persist();
  }

  void _pruneOldDates() {
    if (_activeDateKeys.length <= 400) return;
    final sorted = _activeDateKeys.toList()..sort();
    _activeDateKeys
      ..clear()
      ..addAll(sorted.sublist(sorted.length - 400));
  }

  Map<String, dynamic> toSyncJson() {
    _ensureTodayDate();
    final sortedSurahs = _completedSurahs.toList()..sort();
    final sortedDates = _activeDateKeys.toList()..sort();
    return {
      'goalType': _goalType.name,
      'dailyMinutesGoal': _dailyMinutesGoal,
      'dailyHizbGoal': _dailyHizbGoal,
      'todayDateKey': _todayDateKey,
      'todaySeconds': _todaySeconds,
      'todayVersesRead': _todayVersesRead,
      'longestStreakDays': longestStreakDays,
      'khatmahCount': _khatmahCount,
      'completedSurahs': sortedSurahs,
      'activeDateKeys': sortedDates,
      'updatedAt': _updatedAt.toUtc().toIso8601String(),
    };
  }

  /// Conflict-free merge of remote Firebase Khatmah state into local state.
  Future<void> mergeRemoteJson(Map<String, dynamic> remote) async {
    _applyJson(remote, merge: true);
    _safeNotify();
    await _persist();
  }

  void _applyJson(Map<String, dynamic> map, {required bool merge}) {
    final remoteUpdated =
        DateTime.tryParse((map['updatedAt'] as String?) ?? '')?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0);
    final preferRemoteSettings = !merge || remoteUpdated.isAfter(_updatedAt);

    if (preferRemoteSettings) {
      final rawType = map['goalType'] as String?;
      if (rawType == KhatmahGoalType.hizb.name) {
        _goalType = KhatmahGoalType.hizb;
      } else if (rawType == KhatmahGoalType.minutes.name) {
        _goalType = KhatmahGoalType.minutes;
      }
      final mins = (map['dailyMinutesGoal'] as num?)?.toInt();
      if (mins != null && mins >= 5 && mins <= 180) {
        _dailyMinutesGoal = mins;
      }
      final hizb = (map['dailyHizbGoal'] as num?)?.toInt();
      if (hizb != null && hizb >= 1 && hizb <= 10) {
        _dailyHizbGoal = hizb;
      }
    }

    final remoteSurahs =
        (map['completedSurahs'] as List<dynamic>?)
            ?.map((e) => (e as num?)?.toInt())
            .whereType<int>()
            .where((n) => n >= 1 && n <= 114)
            .toList() ??
        const <int>[];
    if (!merge) _completedSurahs.clear();
    _completedSurahs.addAll(remoteSurahs);

    final remoteDates =
        (map['activeDateKeys'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((k) => k.length == 10)
            .toList() ??
        const <String>[];
    if (!merge) _activeDateKeys.clear();
    _activeDateKeys.addAll(remoteDates);
    _pruneOldDates();

    final remoteLongest = (map['longestStreakDays'] as num?)?.toInt() ?? 0;
    _longestStreakDays = merge
        ? (remoteLongest > _longestStreakDays
              ? remoteLongest
              : _longestStreakDays)
        : remoteLongest;

    final remoteKhatmahs = (map['khatmahCount'] as num?)?.toInt() ?? 0;
    _khatmahCount = merge
        ? (remoteKhatmahs > _khatmahCount ? remoteKhatmahs : _khatmahCount)
        : remoteKhatmahs;

    final remoteDateKey = (map['todayDateKey'] as String?) ?? '';
    final remoteSecs = (map['todaySeconds'] as num?)?.toInt() ?? 0;
    final remoteVerses = (map['todayVersesRead'] as num?)?.toInt() ?? 0;
    final currentKey = dateKeyOf(_clock());
    if (remoteDateKey == currentKey) {
      _todayDateKey = currentKey;
      _todaySeconds = merge
          ? (remoteSecs > _todaySeconds ? remoteSecs : _todaySeconds)
          : remoteSecs;
      _todayVersesRead = merge
          ? (remoteVerses > _todayVersesRead ? remoteVerses : _todayVersesRead)
          : remoteVerses;
    } else if (!merge) {
      _todayDateKey = currentKey;
      _todaySeconds = 0;
      _todayVersesRead = 0;
    }

    if (remoteUpdated.isAfter(_updatedAt)) {
      _updatedAt = remoteUpdated;
    }
  }

  /// Syncs Khatmah & streak progress with Firebase Firestore via `/api/app/sync`.
  Future<bool> syncWithFirebaseBackend({
    required String email,
    String? idToken,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty && (idToken == null || idToken.trim().isEmpty)) {
      return false;
    }
    if (_syncing || _disposed) return false;
    _syncing = true;
    _safeNotify();

    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse('${AuthConfig.backendBaseUrl}/api/app/sync');
      final payload = <String, dynamic>{
        if (idToken != null && idToken.trim().isNotEmpty)
          'idToken': idToken.trim(),
        if (cleanEmail.isNotEmpty) 'email': cleanEmail,
        'khatmah': toSyncJson(),
      };
      final resp = await httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final remoteKhatmah = decoded['khatmah'];
        if (remoteKhatmah is Map<String, dynamic>) {
          await mergeRemoteJson(remoteKhatmah);
        }
        _lastCloudSyncAt = _clock();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      if (client == null) httpClient.close();
      _syncing = false;
      _safeNotify();
    }
  }

  Future<void> _persist() async {
    if (skipPrefsInit) return;
    try {
      await _prefs?.setString(_storageKey, jsonEncode(toSyncJson()));
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
