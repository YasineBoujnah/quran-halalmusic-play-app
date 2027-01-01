import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';

/// Preferred streaming audio quality tier.
enum AudioQualityPref { standard, high }

/// Persists user appearance, playback, search history, and sleep timer preferences.
class SettingsService extends ChangeNotifier {
  SettingsService({
    this.skipPrefsInit = false,
    this.onSleepTimerExpired,
    bool? initialOnboardingCompleted,
  }) : _onboardingCompleted = initialOnboardingCompleted ?? skipPrefsInit;

  static const _themeModeKey = 'sakinah_theme_mode_v1';
  static const _glassEnabledKey = 'sakinah_glass_enabled_v1';
  static const _preferredReciterKey = 'sakinah_preferred_reciter_id_v1';
  static const _autoPlayNextKey = 'sakinah_auto_play_next_v1';
  static const _hapticsEnabledKey = 'sakinah_haptics_enabled_v1';
  static const _audioQualityKey = 'sakinah_audio_quality_v1';
  static const _recentSearchesKey = 'sakinah_recent_searches_v1';
  static const _languageKey = 'sakinah_language_v1';
  static const _onboardingCompletedKey = 'sakinah_onboarding_completed_v1';
  static const int _maxRecentSearches = 10;

  final bool skipPrefsInit;
  VoidCallback? onSleepTimerExpired;

  SharedPreferences? _prefs;
  bool _initialized = false;

  ThemeMode _themeMode = ThemeMode.dark;
  bool _glassEnabled = true;
  String _preferredReciterId = 'yasser-dosari';
  bool _autoPlayNext = true;
  bool _hapticsEnabled = true;
  AudioQualityPref _audioQuality = AudioQualityPref.high;
  AppLanguage _language = AppLanguage.en;
  bool _onboardingCompleted;
  final List<String> _recentSearches = [];

  Timer? _sleepTimer;
  int? _sleepTimerMinutes;
  Duration? _sleepTimerRemaining;

  bool get initialized => _initialized;
  ThemeMode get themeMode => _themeMode;
  bool get glassEnabled => _glassEnabled;
  String get preferredReciterId => _preferredReciterId;
  bool get autoPlayNext => _autoPlayNext;
  bool get hapticsEnabled => _hapticsEnabled;
  AudioQualityPref get audioQuality => _audioQuality;
  AppLanguage get language => _language;
  bool get onboardingCompleted => _onboardingCompleted;
  List<String> get recentSearches => List.unmodifiable(_recentSearches);
  int? get sleepTimerMinutes => _sleepTimerMinutes;
  Duration? get sleepTimerRemaining => _sleepTimerRemaining;

  Future<void> init() async {
    if (_initialized) return;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _loadFromPrefs();
      } catch (_) {
        // Safe fallback to in-memory defaults when platform storage is unavailable.
      }
    }
    _initialized = true;
    notifyListeners();
  }

  void _loadFromPrefs() {
    final prefs = _prefs;
    if (prefs == null) return;

    final themeRaw = prefs.getString(_themeModeKey);
    if (themeRaw != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == themeRaw,
        orElse: () => ThemeMode.dark,
      );
    }

    _glassEnabled = prefs.getBool(_glassEnabledKey) ?? true;

    final reciterId = prefs.getString(_preferredReciterKey);
    if (reciterId != null && reciterId.trim().isNotEmpty) {
      _preferredReciterId = reciterId.trim();
    }

    _autoPlayNext = prefs.getBool(_autoPlayNextKey) ?? true;
    _hapticsEnabled = prefs.getBool(_hapticsEnabledKey) ?? true;

    final qualityRaw = prefs.getString(_audioQualityKey);
    if (qualityRaw != null) {
      _audioQuality = AudioQualityPref.values.firstWhere(
        (q) => q.name == qualityRaw,
        orElse: () => AudioQualityPref.high,
      );
    }

    _language = AppLanguage.fromCode(prefs.getString(_languageKey));
    _onboardingCompleted = prefs.getBool(_onboardingCompletedKey) ?? false;

    final searches = prefs.getStringList(_recentSearchesKey);
    if (searches != null) {
      _recentSearches.clear();
      for (final item in searches) {
        final trimmed = item.trim();
        if (trimmed.isEmpty) continue;
        final lower = trimmed.toLowerCase();
        if (_recentSearches.any((s) => s.toLowerCase() == lower)) continue;
        _recentSearches.add(trimmed);
        if (_recentSearches.length >= _maxRecentSearches) break;
      }
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs?.setString(_themeModeKey, mode.name);
  }

  Future<void> setGlassEnabled(bool enabled) async {
    if (_glassEnabled == enabled) return;
    _glassEnabled = enabled;
    notifyListeners();
    await _prefs?.setBool(_glassEnabledKey, enabled);
  }

  Future<void> setPreferredReciterId(String reciterId) async {
    final trimmed = reciterId.trim();
    if (trimmed.isEmpty || _preferredReciterId == trimmed) return;
    _preferredReciterId = trimmed;
    notifyListeners();
    await _prefs?.setString(_preferredReciterKey, trimmed);
  }

  Future<void> setAutoPlayNext(bool enabled) async {
    if (_autoPlayNext == enabled) return;
    _autoPlayNext = enabled;
    notifyListeners();
    await _prefs?.setBool(_autoPlayNextKey, enabled);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    if (_hapticsEnabled == enabled) return;
    _hapticsEnabled = enabled;
    notifyListeners();
    await _prefs?.setBool(_hapticsEnabledKey, enabled);
  }

  Future<void> setAudioQuality(AudioQualityPref quality) async {
    if (_audioQuality == quality) return;
    _audioQuality = quality;
    notifyListeners();
    await _prefs?.setString(_audioQualityKey, quality.name);
  }

  Future<void> setLanguage(AppLanguage value) async {
    if (_language == value) return;
    _language = value;
    notifyListeners();
    await _prefs?.setString(_languageKey, value.code);
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    if (_onboardingCompleted == completed) return;
    _onboardingCompleted = completed;
    notifyListeners();
    await _prefs?.setBool(_onboardingCompletedKey, completed);
  }

  Future<void> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final lower = trimmed.toLowerCase();
    _recentSearches.removeWhere((item) => item.toLowerCase() == lower);
    _recentSearches.insert(0, trimmed);
    if (_recentSearches.length > _maxRecentSearches) {
      _recentSearches.removeRange(_maxRecentSearches, _recentSearches.length);
    }
    notifyListeners();
    await _prefs?.setStringList(_recentSearchesKey, _recentSearches);
  }

  Future<void> removeRecentSearch(String query) async {
    final lower = query.trim().toLowerCase();
    if (lower.isEmpty) return;

    final before = _recentSearches.length;
    _recentSearches.removeWhere((item) => item.toLowerCase() == lower);
    if (_recentSearches.length == before) return;

    notifyListeners();
    await _prefs?.setStringList(_recentSearchesKey, _recentSearches);
  }

  Future<void> clearRecentSearches() async {
    if (_recentSearches.isEmpty) return;
    _recentSearches.clear();
    notifyListeners();
    await _prefs?.setStringList(_recentSearchesKey, const []);
  }

  /// Starts a sleep countdown in [minutes]. Values `<= 0` cancel any active timer.
  void startSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = null;

    if (minutes <= 0) {
      final hadTimer =
          _sleepTimerMinutes != null || _sleepTimerRemaining != null;
      _sleepTimerMinutes = null;
      _sleepTimerRemaining = null;
      if (hadTimer) notifyListeners();
      return;
    }

    _sleepTimerMinutes = minutes;
    _sleepTimerRemaining = Duration(minutes: minutes);
    notifyListeners();

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final current = _sleepTimerRemaining;
      if (current == null || current <= const Duration(seconds: 1)) {
        timer.cancel();
        _sleepTimer = null;
        _sleepTimerMinutes = null;
        _sleepTimerRemaining = null;
        notifyListeners();
        onSleepTimerExpired?.call();
        return;
      }

      _sleepTimerRemaining = current - const Duration(seconds: 1);
      notifyListeners();
    });
  }

  /// Cancels any active sleep timer without invoking [onSleepTimerExpired].
  void cancelSleepTimer() {
    final hadTimer =
        _sleepTimer != null ||
        _sleepTimerMinutes != null ||
        _sleepTimerRemaining != null;
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTimerMinutes = null;
    _sleepTimerRemaining = null;
    if (hadTimer) notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    super.dispose();
  }
}
