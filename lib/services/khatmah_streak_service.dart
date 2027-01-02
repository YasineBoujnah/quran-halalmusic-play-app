import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/auth_config.dart';
import '../data/quran_juz_catalog.dart';

enum KhatmahGoalType { minutes, hizb }

enum KhatmahActivitySource { listen, read }

/// Milestone medal earned from reading/listening streaks or Khatmah progress.
class KhatmahMedal {
  const KhatmahMedal({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.descEn,
    required this.descAr,
    required this.requirementValue,
    required this.badgeHex,
    required this.isJuzBased,
    required this.isKhatmahBased,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String descEn;
  final String descAr;
  final int requirementValue;
  final int badgeHex;
  final bool isJuzBased;
  final bool isKhatmahBased;

  static const List<KhatmahMedal> catalog = [
    KhatmahMedal(
      id: 'streak_1',
      titleEn: 'First Step',
      titleAr: 'الخطوة الأولى',
      descEn: '1-day Quran streak',
      descAr: 'سلسلة يوم واحد',
      requirementValue: 1,
      badgeHex: 0xFF22C58B,
      isJuzBased: false,
      isKhatmahBased: false,
    ),
    KhatmahMedal(
      id: 'streak_3',
      titleEn: 'Steady Heart',
      titleAr: 'قلب ثابت',
      descEn: '3-day Quran streak',
      descAr: 'سلسلة 3 أيام متواصلة',
      requirementValue: 3,
      badgeHex: 0xFF38BDF8,
      isJuzBased: false,
      isKhatmahBased: false,
    ),
    KhatmahMedal(
      id: 'streak_7',
      titleEn: '7-Day Medal',
      titleAr: 'وسام 7 أيام',
      descEn: '7-day unbroken streak',
      descAr: 'سلسلة أسبوع كامل',
      requirementValue: 7,
      badgeHex: 0xFFE2C275,
      isJuzBased: false,
      isKhatmahBased: false,
    ),
    KhatmahMedal(
      id: 'streak_14',
      titleEn: '14-Day Medal',
      titleAr: 'وسام 14 يوماً',
      descEn: '2-week consistency',
      descAr: 'مواظبة أسبوعين',
      requirementValue: 14,
      badgeHex: 0xFFA78BFA,
      isJuzBased: false,
      isKhatmahBased: false,
    ),
    KhatmahMedal(
      id: 'streak_30',
      titleEn: '30-Day Medal',
      titleAr: 'وسام 30 يوماً',
      descEn: 'Full month of Quran',
      descAr: 'شهر كامل مع القرآن',
      requirementValue: 30,
      badgeHex: 0xFFF59E0B,
      isJuzBased: false,
      isKhatmahBased: false,
    ),
    KhatmahMedal(
      id: 'streak_100',
      titleEn: '100-Day Crown',
      titleAr: 'تاج 100 يوم',
      descEn: 'Century streak legend',
      descAr: 'أسطورة 100 يوم',
      requirementValue: 100,
      badgeHex: 0xFFFB7185,
      isJuzBased: false,
      isKhatmahBased: false,
    ),
    KhatmahMedal(
      id: 'juz_1',
      titleEn: 'First Juz',
      titleAr: 'الجزء الأول',
      descEn: 'Complete 1 full Juz',
      descAr: 'إتمام جزء كامل',
      requirementValue: 1,
      badgeHex: 0xFF10B981,
      isJuzBased: true,
      isKhatmahBased: false,
    ),
    KhatmahMedal(
      id: 'khatmah_1',
      titleEn: 'Khatmah Master',
      titleAr: 'ختمة كاملة',
      descEn: 'Complete all 30 Juz',
      descAr: 'إتمام 30 جزءاً',
      requirementValue: 1,
      badgeHex: 0xFFFBBF24,
      isJuzBased: false,
      isKhatmahBased: true,
    ),
  ];
}

/// Tracks daily Quran reading/listening goals (minutes or Hizb/day), separate
/// read vs listen statistics, daily streaks, milestone medals (7-day, 30-day,
/// etc.), automatic Juz (1–30) & Surah (1–114) completion, and Firebase sync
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

  /// Optional hooks wired by [SakinahApp] to create in-app notifications.
  void Function(KhatmahMedal medal)? onMedalUnlocked;
  void Function()? onDailyGoalReached;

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
  int _todayListenSeconds = 0;
  int _todayReadSeconds = 0;
  int _totalListenSeconds = 0;
  int _totalReadSeconds = 0;
  int _todayVersesRead = 0;
  int _longestStreakDays = 0;
  int _khatmahCount = 0;
  bool _todayGoalNotified = false;
  final Set<String> _activeDateKeys = {};
  final Set<int> _completedSurahs = {};
  final Set<String> _unlockedMedalIds = {};
  final Map<String, ({int listen, int read})> _dailyBreakdown = {};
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

  int get todayListenSeconds {
    _ensureTodayDate();
    return _todayListenSeconds;
  }

  int get todayReadSeconds {
    _ensureTodayDate();
    return _todayReadSeconds;
  }

  int get totalListenSeconds => _totalListenSeconds;
  int get totalReadSeconds => _totalReadSeconds;
  int get totalSeconds => _totalListenSeconds + _totalReadSeconds;

  int get todayMinutes => todaySeconds ~/ 60;
  int get todayListenMinutes => todayListenSeconds ~/ 60;
  int get todayReadMinutes => todayReadSeconds ~/ 60;
  int get totalListenMinutes => _totalListenSeconds ~/ 60;
  int get totalReadMinutes => _totalReadSeconds ~/ 60;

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
  Set<String> get unlockedMedalIds => Set.unmodifiable(_unlockedMedalIds);

  int get unlockedMedalCount =>
      KhatmahMedal.catalog.where((m) => isMedalUnlocked(m)).length;

  bool isMedalUnlocked(KhatmahMedal medal) {
    if (_unlockedMedalIds.contains(medal.id)) return true;
    if (medal.isKhatmahBased) return _khatmahCount >= medal.requirementValue;
    if (medal.isJuzBased) return completedJuzCount >= medal.requirementValue;
    return longestStreakDays >= medal.requirementValue;
  }

  double medalProgress(KhatmahMedal medal) {
    if (isMedalUnlocked(medal)) return 1.0;
    if (medal.isKhatmahBased) {
      return (completedJuzCount / 30).clamp(0.0, 1.0);
    }
    if (medal.isJuzBased) {
      var bestJuz = 0.0;
      for (final juz in QuranJuzCatalog.allJuz) {
        final ratio = QuranJuzCatalog.juzProgress(juz, _completedSurahs);
        if (ratio > bestJuz) bestJuz = ratio;
      }
      return bestJuz.clamp(0.0, 1.0);
    }
    return (longestStreakDays / medal.requirementValue).clamp(0.0, 1.0);
  }

  /// Next locked streak medal for progress banner display.
  KhatmahMedal? get nextStreakMedal {
    for (final m in KhatmahMedal.catalog) {
      if (!m.isJuzBased && !m.isKhatmahBased && !isMedalUnlocked(m)) {
        return m;
      }
    }
    return null;
  }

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

  /// Last 7 calendar days with separate listening vs reading seconds.
  List<({String dateKey, int weekday, int listenSeconds, int readSeconds, bool active})>
      get last7DaysBreakdown {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (var i = 6; i >= 0; i--)
        () {
          final d = today.subtract(Duration(days: i));
          final k = dateKeyOf(d);
          final entry = _dailyBreakdown[k];
          final listenSecs = k == _todayDateKey
              ? _todayListenSeconds
              : (entry?.listen ?? 0);
          final readSecs = k == _todayDateKey
              ? _todayReadSeconds
              : (entry?.read ?? 0);
          return (
            dateKey: k,
            weekday: d.weekday,
            listenSeconds: listenSecs,
            readSeconds: readSecs,
            active: _activeDateKeys.contains(k) ||
                (listenSecs + readSecs) >= 30,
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
      _todayListenSeconds = 0;
      _todayReadSeconds = 0;
      _todayVersesRead = 0;
      _todayGoalNotified = false;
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
    _checkAndUnlockMedals(notify: false);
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
  Future<void> recordActivitySeconds(
    int seconds, {
    int versesRead = 0,
    KhatmahActivitySource source = KhatmahActivitySource.listen,
  }) async {
    if (seconds <= 0 && versesRead <= 0) return;
    _ensureTodayDate();
    final wasGoalMet = _todayGoalNotified || dailyGoalMet;

    if (seconds > 0) {
      _todaySeconds += seconds;
      if (source == KhatmahActivitySource.read) {
        _todayReadSeconds += seconds;
        _totalReadSeconds += seconds;
      } else {
        _todayListenSeconds += seconds;
        _totalListenSeconds += seconds;
      }
      _dailyBreakdown[_todayDateKey] = (
        listen: _todayListenSeconds,
        read: _todayReadSeconds,
      );
      _pruneDailyBreakdown();
    }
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

    if (!wasGoalMet && dailyGoalMet && !_todayGoalNotified) {
      _todayGoalNotified = true;
      onDailyGoalReached?.call();
    }
    _checkAndUnlockMedals(notify: true);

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
    _checkAndUnlockMedals(notify: true);
    if (!added && _khatmahCount == 0) {
      _safeNotify();
      await _persist();
      return;
    }
    _updatedAt = _clock().toUtc();
    _safeNotify();
    await _persist();
  }

  void _checkAndUnlockMedals({required bool notify}) {
    for (final medal in KhatmahMedal.catalog) {
      if (_unlockedMedalIds.contains(medal.id)) continue;
      final earned = medal.isKhatmahBased
          ? _khatmahCount >= medal.requirementValue
          : medal.isJuzBased
              ? completedJuzCount >= medal.requirementValue
              : longestStreakDays >= medal.requirementValue;
      if (earned) {
        _unlockedMedalIds.add(medal.id);
        if (notify) {
          onMedalUnlocked?.call(medal);
        }
      }
    }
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

  void _pruneDailyBreakdown() {
    if (_dailyBreakdown.length <= 30) return;
    final sortedKeys = _dailyBreakdown.keys.toList()..sort();
    for (final key in sortedKeys.take(_dailyBreakdown.length - 30)) {
      _dailyBreakdown.remove(key);
    }
  }

  Map<String, dynamic> toSyncJson() {
    _ensureTodayDate();
    final sortedSurahs = _completedSurahs.toList()..sort();
    final sortedDates = _activeDateKeys.toList()..sort();
    final sortedMedals = _unlockedMedalIds.toList()..sort();
    final breakdownMap = <String, Map<String, int>>{};
    for (final entry in _dailyBreakdown.entries) {
      breakdownMap[entry.key] = {
        'listen': entry.value.listen,
        'read': entry.value.read,
      };
    }
    return {
      'goalType': _goalType.name,
      'dailyMinutesGoal': _dailyMinutesGoal,
      'dailyHizbGoal': _dailyHizbGoal,
      'todayDateKey': _todayDateKey,
      'todaySeconds': _todaySeconds,
      'todayListenSeconds': _todayListenSeconds,
      'todayReadSeconds': _todayReadSeconds,
      'totalListenSeconds': _totalListenSeconds,
      'totalReadSeconds': _totalReadSeconds,
      'todayVersesRead': _todayVersesRead,
      'longestStreakDays': longestStreakDays,
      'khatmahCount': _khatmahCount,
      'completedSurahs': sortedSurahs,
      'activeDateKeys': sortedDates,
      'unlockedMedals': sortedMedals,
      'dailyBreakdown': breakdownMap,
      'updatedAt': _updatedAt.toUtc().toIso8601String(),
    };
  }

  /// Conflict-free merge of remote Firebase Khatmah state into local state.
  Future<void> mergeRemoteJson(Map<String, dynamic> remote) async {
    _applyJson(remote, merge: true);
    _checkAndUnlockMedals(notify: false);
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

    final remoteMedals =
        (map['unlockedMedals'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((id) => id.isNotEmpty)
            .toList() ??
        const <String>[];
    if (!merge) _unlockedMedalIds.clear();
    _unlockedMedalIds.addAll(remoteMedals);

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

    final remoteTotalListen = (map['totalListenSeconds'] as num?)?.toInt() ?? 0;
    final remoteTotalRead = (map['totalReadSeconds'] as num?)?.toInt() ?? 0;
    _totalListenSeconds = merge
        ? (remoteTotalListen > _totalListenSeconds
              ? remoteTotalListen
              : _totalListenSeconds)
        : remoteTotalListen;
    _totalReadSeconds = merge
        ? (remoteTotalRead > _totalReadSeconds
              ? remoteTotalRead
              : _totalReadSeconds)
        : remoteTotalRead;

    final remoteBreakdown = map['dailyBreakdown'];
    if (remoteBreakdown is Map) {
      if (!merge) _dailyBreakdown.clear();
      for (final entry in remoteBreakdown.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (key.length == 10 && value is Map) {
          final rListen = (value['listen'] as num?)?.toInt() ?? 0;
          final rRead = (value['read'] as num?)?.toInt() ?? 0;
          final existing = _dailyBreakdown[key];
          _dailyBreakdown[key] = (
            listen: merge && existing != null
                ? (rListen > existing.listen ? rListen : existing.listen)
                : rListen,
            read: merge && existing != null
                ? (rRead > existing.read ? rRead : existing.read)
                : rRead,
          );
        }
      }
      _pruneDailyBreakdown();
    }

    final remoteDateKey = (map['todayDateKey'] as String?) ?? '';
    final remoteSecs = (map['todaySeconds'] as num?)?.toInt() ?? 0;
    final remoteListenToday = (map['todayListenSeconds'] as num?)?.toInt() ?? 0;
    final remoteReadToday = (map['todayReadSeconds'] as num?)?.toInt() ?? 0;
    final remoteVerses = (map['todayVersesRead'] as num?)?.toInt() ?? 0;
    final currentKey = dateKeyOf(_clock());
    if (remoteDateKey == currentKey) {
      _todayDateKey = currentKey;
      _todaySeconds = merge
          ? (remoteSecs > _todaySeconds ? remoteSecs : _todaySeconds)
          : remoteSecs;
      _todayListenSeconds = merge
          ? (remoteListenToday > _todayListenSeconds
                ? remoteListenToday
                : _todayListenSeconds)
          : remoteListenToday;
      _todayReadSeconds = merge
          ? (remoteReadToday > _todayReadSeconds
                ? remoteReadToday
                : _todayReadSeconds)
          : remoteReadToday;
      _todayVersesRead = merge
          ? (remoteVerses > _todayVersesRead ? remoteVerses : _todayVersesRead)
          : remoteVerses;
    } else if (!merge) {
      _todayDateKey = currentKey;
      _todaySeconds = 0;
      _todayListenSeconds = 0;
      _todayReadSeconds = 0;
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
