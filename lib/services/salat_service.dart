import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/salat_cities.dart';
import '../models/salat_models.dart';

/// Manages prayer times (live Aladhan API + pure-Dart offline fallback), city
/// selection, per-prayer reminders (0/5/10/15/30 min), and native Android Adhan alarms.
class SalatService extends ChangeNotifier {
  SalatService({
    this.client,
    this.skipPrefsInit = false,
    this.skipPlatformChannel = false,
    this.locationProvider,
  });

  static const _platform = MethodChannel('com.noorify.app.quran_app/platform');

  static const _cityKey = 'sakinah_salat_city_v1';
  static const _methodKey = 'sakinah_salat_method_v1';
  static const _enabledMapKey = 'sakinah_salat_enabled_v1';
  static const _offsetMapKey = 'sakinah_salat_offsets_v1';
  static const _playAdhanKey = 'sakinah_salat_play_adhan_v1';
  static const _cachedTimesKey = 'sakinah_salat_cached_times_v1';
  static const _cachedDateKey = 'sakinah_salat_cached_date_v1';
  static const _tuneMinutesKey = 'sakinah_salat_tune_min_v1';
  static const _muezzinKey = 'sakinah_salat_muezzin_v1';
  static const _softFajrKey = 'sakinah_salat_soft_fajr_v1';

  static const List<int> offsetOptions = [0, 5, 10, 15, 30];

  final http.Client? client;
  final bool skipPrefsInit;
  final bool skipPlatformChannel;
  final Future<Map<String, dynamic>?> Function()? locationProvider;

  SharedPreferences? _prefs;
  bool _initialized = false;
  bool _disposed = false;
  bool _loadingTimes = false;
  bool _locatingCity = false;
  bool _notificationsEnabled = true;
  bool _exactAlarmsAllowed = true;
  bool _fullScreenIntentAllowed = true;
  bool _usingLiveApi = false;
  bool _playAdhanSound = true;
  AdhanMuezzin _muezzin = AdhanMuezzin.makkah;
  bool _softFajrAdhan = true;
  final Map<String, bool> _cachedAdhanFiles = {};
  final Set<String> _downloadingAdhanFiles = {};
  int _timeAdjustmentMinutes = 0;
  String _languageCode = 'en';
  String? _locationError;

  SalatCity _city = SalatCities.defaultCity;
  SalatCalculationMethod _method = SalatCalculationMethod.tunisia;
  final Map<SalatPrayer, bool> _enabled = {
    for (final p in SalatPrayer.values) p: true,
  };
  final Map<SalatPrayer, int> _minutesBefore = {
    for (final p in SalatPrayer.values) p: 0,
  };
  Map<SalatPrayer, DateTime> _todayTimes = {};
  Map<SalatPrayer, DateTime> _tomorrowTimes = {};
  String? _statusNote;

  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  bool get initialized => _initialized;
  bool get loadingTimes => _loadingTimes;
  bool get locatingCity => _locatingCity;
  String? get locationError => _locationError;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get exactAlarmsAllowed => _exactAlarmsAllowed;
  bool get fullScreenIntentAllowed => _fullScreenIntentAllowed;
  bool get usingLiveApi => _usingLiveApi;
  bool get playAdhanSound => _playAdhanSound;
  AdhanMuezzin get muezzin => _muezzin;
  bool get softFajrAdhan => _softFajrAdhan;
  int get timeAdjustmentMinutes => _timeAdjustmentMinutes;
  String get languageCode => _languageCode;
  SalatCity get city => _city;
  SalatCalculationMethod get method => _method;
  String? get statusNote => _statusNote;
  DateTime get now => _now;

  bool isMuezzinCached(AdhanMuezzin m) => _cachedAdhanFiles[m.fileName] == true;
  bool get isSoftFajrCached =>
      _cachedAdhanFiles[AdhanMuezzin.fajrSoftFileName] == true;
  bool isDownloadingAudioFile(String fileName) =>
      _downloadingAdhanFiles.contains(fileName);

  String get _localizedCityName =>
      (_languageCode == 'ar' && _city.arabicName.isNotEmpty)
      ? _city.arabicName
      : _city.name;

  DateTime _applyAdjustment(DateTime dt) => _timeAdjustmentMinutes == 0
      ? dt
      : dt.add(Duration(minutes: _timeAdjustmentMinutes));

  bool isEnabled(SalatPrayer prayer) => _enabled[prayer] ?? true;
  int minutesBefore(SalatPrayer prayer) => _minutesBefore[prayer] ?? 0;

  List<SalatScheduleEntry> get todayEntries => [
    for (final p in SalatPrayer.values)
      SalatScheduleEntry(
        prayer: p,
        prayerTime: _applyAdjustment(_todayTimes[p] ?? _fallbackTimeFor(p, _now)),
        enabled: isEnabled(p),
        minutesBefore: minutesBefore(p),
      ),
  ];

  /// Returns the next upcoming prayer entry (rolls over to tomorrow's Fajr after Isha).
  SalatScheduleEntry get nextPrayer {
    final current = _now;
    for (final p in SalatPrayer.values) {
      final raw = _todayTimes[p];
      if (raw != null) {
        final t = _applyAdjustment(raw);
        if (t.isAfter(current)) {
          return SalatScheduleEntry(
            prayer: p,
            prayerTime: t,
            enabled: isEnabled(p),
            minutesBefore: minutesBefore(p),
          );
        }
      }
    }
    final tomorrowFajr = _applyAdjustment(
      _tomorrowTimes[SalatPrayer.fajr] ??
          _fallbackTimeFor(
            SalatPrayer.fajr,
            current.add(const Duration(days: 1)),
          ),
    );
    return SalatScheduleEntry(
      prayer: SalatPrayer.fajr,
      prayerTime: tomorrowFajr,
      enabled: isEnabled(SalatPrayer.fajr),
      minutesBefore: minutesBefore(SalatPrayer.fajr),
    );
  }

  Duration get timeUntilNextPrayer {
    final diff = nextPrayer.prayerTime.difference(_now);
    return diff.isNegative ? Duration.zero : diff;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _loadPrefs();
      } catch (_) {}
    }
    _recomputeOfflineTimes();
    _initialized = true;
    _safeNotify();

    if (!skipPrefsInit) {
      _startClock();
      unawaited(refreshPermissions());
      unawaited(refreshAdhanCacheStatus());
      unawaited(refreshPrayerTimes());
    }
  }

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = DateTime.now();
      final dayChanged = current.day != _now.day || current.month != _now.month;
      _now = current;
      if (dayChanged) {
        _recomputeOfflineTimes();
        unawaited(refreshPrayerTimes());
      }
      _safeNotify();
    });
  }

  void _loadPrefs() {
    final prefs = _prefs;
    if (prefs == null) return;

    final cityRaw = prefs.getString(_cityKey);
    if (cityRaw != null && cityRaw.isNotEmpty) {
      try {
        _city = SalatCity.fromJson(jsonDecode(cityRaw) as Map<String, dynamic>);
      } catch (_) {}
    }

    final methodId = prefs.getInt(_methodKey);
    if (methodId != null) {
      _method = SalatCalculationMethod.fromId(methodId);
    } else {
      _method = _city.defaultMethod;
    }

    _playAdhanSound = prefs.getBool(_playAdhanKey) ?? true;
    _muezzin = AdhanMuezzin.fromId(prefs.getString(_muezzinKey));
    _softFajrAdhan = prefs.getBool(_softFajrKey) ?? true;
    final savedTune = prefs.getInt(_tuneMinutesKey);
    if (savedTune != null) {
      _timeAdjustmentMinutes = savedTune.clamp(-10, 10);
    }

    final enabledRaw = prefs.getString(_enabledMapKey);
    if (enabledRaw != null && enabledRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(enabledRaw) as Map<String, dynamic>;
        for (final p in SalatPrayer.values) {
          if (decoded.containsKey(p.id)) {
            _enabled[p] = decoded[p.id] == true;
          }
        }
      } catch (_) {}
    }

    final offsetRaw = prefs.getString(_offsetMapKey);
    if (offsetRaw != null && offsetRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(offsetRaw) as Map<String, dynamic>;
        for (final p in SalatPrayer.values) {
          final v = decoded[p.id];
          if (v is int && v >= 0 && v <= 60) {
            _minutesBefore[p] = v;
          }
        }
      } catch (_) {}
    }

    // Load cached API times for today if matching date & city
    final cachedDate = prefs.getString(_cachedDateKey);
    final cachedTimes = prefs.getString(_cachedTimesKey);
    if (cachedDate == _cacheStamp(_now, _city) &&
        cachedTimes != null &&
        cachedTimes.isNotEmpty) {
      try {
        final decoded = jsonDecode(cachedTimes) as Map<String, dynamic>;
        final parsed = _parseCachedTimings(decoded, _now);
        if (parsed.length == SalatPrayer.values.length) {
          _todayTimes = parsed;
          _usingLiveApi = true;
        }
      } catch (_) {}
    }
  }

  String _cacheStamp(DateTime d, SalatCity c) =>
      '${c.id}:${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<SalatPrayer, DateTime> _parseCachedTimings(
    Map<String, dynamic> raw,
    DateTime baseDate,
  ) {
    final map = <SalatPrayer, DateTime>{};
    for (final p in SalatPrayer.values) {
      final value = raw[p.id] as String?;
      final dt = _parseHHMM(value, baseDate);
      if (dt != null) map[p] = dt;
    }
    return map;
  }

  void _recomputeOfflineTimes() {
    if (!_usingLiveApi || _todayTimes.isEmpty) {
      _todayTimes = calculatePrayerTimes(
        date: _now,
        latitude: _city.latitude,
        longitude: _city.longitude,
        method: _method,
      );
    }
    _tomorrowTimes = calculatePrayerTimes(
      date: _now.add(const Duration(days: 1)),
      latitude: _city.latitude,
      longitude: _city.longitude,
      method: _method,
    );
  }

  DateTime _fallbackTimeFor(SalatPrayer p, DateTime date) =>
      calculatePrayerTimes(
        date: date,
        latitude: _city.latitude,
        longitude: _city.longitude,
        method: _method,
      )[p]!;

  Future<void> setCity(SalatCity newCity, {bool syncMethod = true}) async {
    _city = newCity;
    if (syncMethod) {
      _method = newCity.defaultMethod;
      await _prefs?.setInt(_methodKey, _method.id);
    }
    _usingLiveApi = false;
    _todayTimes = {};
    _recomputeOfflineTimes();
    _safeNotify();
    await _prefs?.setString(_cityKey, jsonEncode(newCity.toJson()));
    await refreshPrayerTimes();
  }

  Future<void> setMethod(SalatCalculationMethod newMethod) async {
    if (_method == newMethod) return;
    _method = newMethod;
    _usingLiveApi = false;
    _todayTimes = {};
    _recomputeOfflineTimes();
    _safeNotify();
    await _prefs?.setInt(_methodKey, newMethod.id);
    await refreshPrayerTimes();
  }

  Future<void> setPrayerEnabled(SalatPrayer prayer, bool enabled) async {
    _enabled[prayer] = enabled;
    _safeNotify();
    await _saveEnabledMap();
    await syncNativeAlarms();
  }

  Future<void> setMinutesBefore(SalatPrayer prayer, int minutes) async {
    final safe = minutes.clamp(0, 60);
    _minutesBefore[prayer] = safe;
    _safeNotify();
    await _saveOffsetMap();
    await syncNativeAlarms();
  }

  Future<void> setPlayAdhanSound(bool play) async {
    if (_playAdhanSound == play) return;
    _playAdhanSound = play;
    _safeNotify();
    await _prefs?.setBool(_playAdhanKey, play);
    await syncNativeAlarms();
  }

  /// Selects the preferred Muezzin voice, persists it, triggers background offline
  /// caching, and reschedules native alarms + home-screen widget.
  Future<void> setMuezzin(AdhanMuezzin next) async {
    if (_muezzin == next) return;
    _muezzin = next;
    _safeNotify();
    await _prefs?.setString(_muezzinKey, next.id);
    unawaited(cacheMuezzinAudio(next));
    await syncNativeAlarms();
  }

  /// Enables or disables the dedicated softer Fajr Adhan voice.
  Future<void> setSoftFajrAdhan(bool enabled) async {
    if (_softFajrAdhan == enabled) return;
    _softFajrAdhan = enabled;
    _safeNotify();
    await _prefs?.setBool(_softFajrKey, enabled);
    if (enabled) {
      unawaited(cacheSoftFajrAudio());
    }
    await syncNativeAlarms();
  }

  /// Checks which Muezzin & Fajr MP3s are already cached on device for offline alarms.
  Future<void> refreshAdhanCacheStatus() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      final fileNames = [
        for (final m in AdhanMuezzin.values) m.fileName,
        AdhanMuezzin.fajrSoftFileName,
      ];
      final raw = await _platform.invokeMapMethod<String, dynamic>(
        'getCachedAdhanFiles',
        {'fileNames': fileNames},
      );
      if (raw != null) {
        for (final entry in raw.entries) {
          _cachedAdhanFiles[entry.key] = entry.value == true;
        }
        _safeNotify();
      }
    } catch (_) {}
  }

  Future<bool> cacheMuezzinAudio(AdhanMuezzin voice) {
    return _cacheAudioFile(
      audioUrl: voice.audioUrl,
      fileName: voice.fileName,
    );
  }

  Future<bool> cacheSoftFajrAudio() {
    return _cacheAudioFile(
      audioUrl: AdhanMuezzin.fajrSoftAudioUrl,
      fileName: AdhanMuezzin.fajrSoftFileName,
    );
  }

  Future<bool> _cacheAudioFile({
    required String audioUrl,
    required String fileName,
  }) async {
    if (kIsWeb || skipPlatformChannel) return false;
    if (_downloadingAdhanFiles.contains(fileName)) return false;
    _downloadingAdhanFiles.add(fileName);
    _safeNotify();
    try {
      final ok = await _platform.invokeMethod<bool>('cacheAdhanAudio', {
        'adhanUrl': audioUrl,
        'adhanFile': fileName,
      });
      if (ok == true) {
        _cachedAdhanFiles[fileName] = true;
      }
      return ok == true;
    } catch (_) {
      return false;
    } finally {
      _downloadingAdhanFiles.remove(fileName);
      _safeNotify();
    }
  }

  /// Fine-tunes every prayer time by -10..+10 minutes and resyncs native alarms.
  Future<void> setTimeAdjustmentMinutes(int minutes) async {
    final safe = minutes.clamp(-10, 10);
    if (_timeAdjustmentMinutes == safe) return;
    _timeAdjustmentMinutes = safe;
    _safeNotify();
    await _prefs?.setInt(_tuneMinutesKey, safe);
    await syncNativeAlarms();
  }

  /// Updates the language used in native Adhan notifications and lock-screen UI.
  void setLanguageCode(String code) {
    final normalized = code == 'ar' ? 'ar' : 'en';
    if (_languageCode == normalized) return;
    _languageCode = normalized;
    _safeNotify();
    unawaited(syncNativeAlarms());
  }

  Future<void> _saveEnabledMap() async {
    await _prefs?.setString(
      _enabledMapKey,
      jsonEncode({for (final p in SalatPrayer.values) p.id: isEnabled(p)}),
    );
  }

  Future<void> _saveOffsetMap() async {
    await _prefs?.setString(
      _offsetMapKey,
      jsonEncode({for (final p in SalatPrayer.values) p.id: minutesBefore(p)}),
    );
  }

  /// Fetches live prayer times from Aladhan API for today & falls back cleanly offline.
  Future<void> refreshPrayerTimes() async {
    if (_loadingTimes || _disposed) return;
    _loadingTimes = true;
    _statusNote = null;
    _safeNotify();

    final httpClient = client ?? http.Client();
    try {
      final d = _now;
      final datePath =
          '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
      final uri = Uri.parse(
        'https://api.aladhan.com/v1/timings/$datePath'
        '?latitude=${_city.latitude}&longitude=${_city.longitude}&method=${_method.id}',
      );
      final resp = await httpClient.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        final timings = data?['timings'] as Map<String, dynamic>?;
        if (timings != null) {
          final parsed = <SalatPrayer, DateTime>{};
          final serializable = <String, String>{};
          final apiKeys = <SalatPrayer, String>{
            SalatPrayer.fajr: 'Fajr',
            SalatPrayer.dhuhr: 'Dhuhr',
            SalatPrayer.asr: 'Asr',
            SalatPrayer.maghrib: 'Maghrib',
            SalatPrayer.isha: 'Isha',
          };
          for (final entry in apiKeys.entries) {
            final rawVal = (timings[entry.value] as String?)?.split(' ').first;
            final dt = _parseHHMM(rawVal, d);
            if (dt != null) {
              parsed[entry.key] = dt;
              serializable[entry.key.id] = rawVal!;
            }
          }
          if (parsed.length == SalatPrayer.values.length) {
            _todayTimes = parsed;
            _usingLiveApi = true;
            _statusNote = 'Synced live for ${_city.name}';
            await _prefs?.setString(_cachedDateKey, _cacheStamp(d, _city));
            await _prefs?.setString(_cachedTimesKey, jsonEncode(serializable));
          }
        }
      }
    } catch (_) {
      _usingLiveApi = false;
      _statusNote = 'Offline calculation active for ${_city.name}';
      _recomputeOfflineTimes();
    } finally {
      if (client == null) httpClient.close();
      _loadingTimes = false;
      _safeNotify();
      if (!_disposed) {
        unawaited(_checkExactAlarmPermission());
        await syncNativeAlarms();
      }
    }
  }

  /// Detects the user's current city via native GPS + reverse geocoding (or nearest popular city offline).
  Future<SalatCity?> detectCityViaGps() async {
    if (_locatingCity || _disposed) return null;
    _locatingCity = true;
    _locationError = null;
    _safeNotify();

    try {
      Map<String, dynamic>? result;
      if (locationProvider != null) {
        result = await locationProvider!();
      } else if (!kIsWeb && !skipPlatformChannel) {
        result = await _platform.invokeMapMethod<String, dynamic>(
          'getCurrentLocation',
        );
      } else {
        _locationError =
            'Location is unavailable here. You can pick your city manually.';
        return null;
      }

      if (result == null) {
        _locationError =
            'Could not detect your location. You can pick your city manually.';
        return null;
      }

      final status = result['status'] as String?;
      if (status == 'denied') {
        _locationError =
            'Location permission denied. You can pick your city manually.';
        return null;
      }
      if (status == 'disabled') {
        _locationError = 'Turn on GPS/Location or pick your city manually.';
        return null;
      }
      if (status != 'ok') {
        _locationError =
            'Could not detect your location. You can pick your city manually.';
        return null;
      }

      final lat = (result['latitude'] as num?)?.toDouble();
      final lon = (result['longitude'] as num?)?.toDouble();
      if (lat == null || lon == null) {
        _locationError =
            'Could not read GPS coordinates. You can pick your city manually.';
        return null;
      }

      final detected =
          await _reverseGeocodeCity(lat, lon) ?? _nearestCityOrCustom(lat, lon);
      if (_disposed) return detected;
      await setCity(detected, syncMethod: true);
      return detected;
    } catch (_) {
      _locationError =
          'Could not detect your location. You can pick your city manually.';
      return null;
    } finally {
      _locatingCity = false;
      _safeNotify();
    }
  }

  Future<SalatCity?> _reverseGeocodeCity(double lat, double lon) async {
    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse(
        'https://api.bigdatacloud.net/data/reverse-geocode-client'
        '?latitude=$lat&longitude=$lon&localityLanguage=en',
      );
      final resp = await httpClient.get(uri).timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return null;
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final rawCity = [
        decoded['city'] as String?,
        decoded['locality'] as String?,
        decoded['principalSubdivision'] as String?,
      ].firstWhere(
        (v) => v != null && v.trim().isNotEmpty,
        orElse: () => null,
      )?.trim();
      final country = (decoded['countryName'] as String?)?.trim() ?? '';
      if (rawCity == null || rawCity.isEmpty) return null;

      SalatCity? matchedPopular;
      final lowerCity = rawCity.toLowerCase();
      for (final c in SalatCities.popular) {
        if (c.name.toLowerCase() == lowerCity) {
          matchedPopular = c;
          break;
        }
      }

      return SalatCity(
        id: matchedPopular?.id ??
            'gps-${lowerCity.replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
        name: rawCity,
        country: country.isNotEmpty
            ? country
            : (matchedPopular?.country ?? 'Local'),
        latitude: lat,
        longitude: lon,
        arabicName: matchedPopular?.arabicName ?? '',
        defaultMethod: matchedPopular?.defaultMethod ??
            SalatCities.inferMethodForCountry(country),
      );
    } catch (_) {
      return null;
    } finally {
      if (client == null) httpClient.close();
    }
  }

  SalatCity _nearestCityOrCustom(double lat, double lon) {
    SalatCity? nearest;
    var bestKm = double.infinity;
    for (final c in SalatCities.popular) {
      final dist = _haversineKm(lat, lon, c.latitude, c.longitude);
      if (dist < bestKm) {
        bestKm = dist;
        nearest = c;
      }
    }
    if (nearest != null && bestKm <= 250.0) {
      return nearest;
    }
    return SalatCity(
      id: 'gps-${lat.toStringAsFixed(2)}-${lon.toStringAsFixed(2)}',
      name: 'My Location',
      country: '${lat.toStringAsFixed(2)}, ${lon.toStringAsFixed(2)}',
      latitude: lat,
      longitude: lon,
      arabicName: 'موقعي الحالي',
      defaultMethod: SalatCalculationMethod.mwl,
    );
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final rLat1 = lat1 * math.pi / 180.0;
    final rLat2 = lat2 * math.pi / 180.0;
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rLat1) *
            math.cos(rLat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  /// Searches any city worldwide via Open-Meteo geocoding (no API key required).
  Future<List<SalatCity>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return SalatCities.popular;

    final lower = trimmed.toLowerCase();
    final localMatches = SalatCities.popular
        .where(
          (c) =>
              c.name.toLowerCase().contains(lower) ||
              c.country.toLowerCase().contains(lower) ||
              c.arabicName.contains(trimmed),
        )
        .toList();

    if (trimmed.length < 2) return localMatches;

    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse(
        'https://geocoding-api.open-meteo.com/v1/search'
        '?name=${Uri.encodeQueryComponent(trimmed)}&count=12&language=en&format=json',
      );
      final resp = await httpClient.get(uri).timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return localMatches;
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final results = (decoded['results'] as List<dynamic>?) ?? const [];
      final merged = <String, SalatCity>{
        for (final c in localMatches) '${c.name.toLowerCase()}-${c.country.toLowerCase()}': c,
      };
      for (final item in results) {
        final m = item as Map<String, dynamic>;
        final name = (m['name'] as String?)?.trim() ?? '';
        final country = (m['country'] as String?)?.trim() ?? '';
        final lat = (m['latitude'] as num?)?.toDouble();
        final lon = (m['longitude'] as num?)?.toDouble();
        if (name.isEmpty || lat == null || lon == null) continue;
        final key = '${name.toLowerCase()}-${country.toLowerCase()}';
        merged.putIfAbsent(
          key,
          () => SalatCity(
            id: 'geo-${m['id'] ?? key}',
            name: name,
            country: country,
            latitude: lat,
            longitude: lon,
            defaultMethod: SalatCities.inferMethodForCountry(country),
          ),
        );
      }
      return merged.values.toList();
    } catch (_) {
      return localMatches;
    } finally {
      if (client == null) httpClient.close();
    }
  }

  /// Builds the exact alarm payload for the next occurrence of each enabled prayer.
  List<Map<String, dynamic>> buildUpcomingAlarmPayload({DateTime? fromTime}) {
    final reference = fromTime ?? DateTime.now();
    final alarms = <Map<String, dynamic>>[];

    for (final p in SalatPrayer.values) {
      if (!isEnabled(p)) continue;
      final offset = minutesBefore(p);
      DateTime prayerDt = _applyAdjustment(
        _todayTimes[p] ?? _fallbackTimeFor(p, reference),
      );
      var trigger = prayerDt.subtract(Duration(minutes: offset));

      // If today's trigger already passed, schedule tomorrow's occurrence.
      if (!trigger.isAfter(reference)) {
        prayerDt = _applyAdjustment(
          _tomorrowTimes[p] ??
              _fallbackTimeFor(p, reference.add(const Duration(days: 1))),
        );
        trigger = prayerDt.subtract(Duration(minutes: offset));
      }

      alarms.add(
        SalatScheduleEntry(
          prayer: p,
          prayerTime: prayerDt,
          enabled: true,
          minutesBefore: offset,
        ).toAlarmJson(
          cityName: _localizedCityName,
          playAdhan: _playAdhanSound,
          language: _languageCode,
          muezzin: _muezzin,
          softFajrAdhan: _softFajrAdhan,
        ),
      );
    }
    return alarms;
  }

  /// Builds the serialized payload sent to Android's SakinahPrayerWidgetProvider.
  Map<String, dynamic> buildHomeWidgetPayload({DateTime? fromTime}) {
    final reference = fromTime ?? _now;
    final entries = <Map<String, dynamic>>[];
    for (final p in SalatPrayer.values) {
      DateTime dt = _applyAdjustment(
        _todayTimes[p] ?? _fallbackTimeFor(p, reference),
      );
      if (!dt.isAfter(reference)) {
        dt = _applyAdjustment(
          _tomorrowTimes[p] ??
              _fallbackTimeFor(p, reference.add(const Duration(days: 1))),
        );
      }
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      entries.add({
        'prayerId': p.id,
        'nameEn': p.nameEn,
        'nameAr': p.nameAr,
        'formattedTime': '$hh:$mm',
        'timeMillis': dt.millisecondsSinceEpoch,
      });
    }
    return {
      'cityName': _localizedCityName,
      'language': _languageCode,
      'muezzinLabel': _languageCode == 'ar' ? _muezzin.nameAr : _muezzin.nameEn,
      'entries': entries,
    };
  }

  /// Pushes the latest prayer times, city, and Muezzin label to Android home-screen widgets.
  Future<void> syncHomeWidget() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      await _platform.invokeMethod<bool>(
        'updatePrayerWidget',
        buildHomeWidgetPayload(),
      );
    } catch (_) {
      // Safe fallback on non-Android platforms or widget tests.
    }
  }

  /// Synchronizes enabled Salat reminders to native Android AlarmManager and home-screen widgets.
  Future<void> syncNativeAlarms() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      final alarms = buildUpcomingAlarmPayload();
      await _platform.invokeMethod<bool>('scheduleAdhanAlarms', {
        'alarms': alarms,
      });
    } catch (_) {
      // Safe fallback on non-Android platforms or widget tests.
    }
    await syncHomeWidget();
  }

  Future<bool> requestNotificationPermission() async {
    if (kIsWeb || skipPlatformChannel) return true;
    try {
      final granted = await _platform.invokeMethod<bool>(
        'requestNotificationPermission',
      );
      _notificationsEnabled = granted ?? true;
      _safeNotify();
      return _notificationsEnabled;
    } catch (_) {
      return true;
    }
  }

  Future<void> _checkNotificationPermission() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      final enabled = await _platform.invokeMethod<bool>(
        'areNotificationsEnabled',
      );
      if (enabled != null && enabled != _notificationsEnabled) {
        _notificationsEnabled = enabled;
        _safeNotify();
      }
    } catch (_) {}
  }

  Future<void> _checkExactAlarmPermission() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      final allowed = await _platform.invokeMethod<bool>(
        'canScheduleExactAlarms',
      );
      if (allowed != null && allowed != _exactAlarmsAllowed) {
        _exactAlarmsAllowed = allowed;
        _safeNotify();
      }
    } catch (_) {}
  }

  Future<void> refreshPermissions() async {
    await Future.wait([
      _checkNotificationPermission(),
      _checkExactAlarmPermission(),
      _checkFullScreenIntentPermission(),
    ]);
  }

  Future<void> _checkFullScreenIntentPermission() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      final allowed = await _platform.invokeMethod<bool>(
        'canUseFullScreenIntent',
      );
      if (allowed != null && allowed != _fullScreenIntentAllowed) {
        _fullScreenIntentAllowed = allowed;
        _safeNotify();
      }
    } catch (_) {}
  }

  Future<void> openExactAlarmSettings() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      await _platform.invokeMethod<bool>('openExactAlarmSettings');
    } catch (_) {}
  }

  Future<void> openFullScreenIntentSettings() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      await _platform.invokeMethod<bool>('openFullScreenIntentSettings');
    } catch (_) {}
  }

  Future<void> openLockScreenPermissionSettings() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      await _platform.invokeMethod<bool>('openLockScreenPermissionSettings');
    } catch (_) {}
  }

  Future<bool> scheduleLockScreenAdhanTest({int delaySeconds = 5}) async {
    if (kIsWeb || skipPlatformChannel) return false;
    final next = nextPrayer;
    final isArabic = _languageCode == 'ar';
    final cityLabel = _localizedCityName;
    final useSoftFajr = next.prayer == SalatPrayer.fajr && _softFajrAdhan;
    final title = isArabic
        ? 'أذان ${next.prayer.nameAr} • ${next.prayer.nameEn}'
        : '${next.prayer.nameEn} • أذان ${next.prayer.nameAr}';
    final body = 'حيّ على الصلاة • $cityLabel (${next.formattedPrayerTime})';
    try {
      final ok = await _platform.invokeMethod<bool>(
        'scheduleLockScreenAdhanTest',
        {
          'delaySeconds': delaySeconds,
          'title': title,
          'body': body,
          'prayerNameEn': next.prayer.nameEn,
          'prayerNameAr': next.prayer.nameAr,
          'formattedTime': next.formattedPrayerTime,
          'cityName': cityLabel,
          'language': _languageCode,
          'adhanUrl': useSoftFajr
              ? AdhanMuezzin.fajrSoftAudioUrl
              : _muezzin.audioUrl,
          'adhanFile': useSoftFajr
              ? AdhanMuezzin.fajrSoftFileName
              : _muezzin.fileName,
          'softVolume': useSoftFajr,
        },
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> previewAdhan() async {
    final next = nextPrayer;
    final useSoftFajr = next.prayer == SalatPrayer.fajr && _softFajrAdhan;
    await previewMuezzin(_muezzin, isFajrSoft: useSoftFajr);
  }

  Future<void> previewMuezzin(
    AdhanMuezzin voice, {
    bool isFajrSoft = false,
  }) async {
    if (kIsWeb || skipPlatformChannel) return;
    final next = nextPrayer;
    final isArabic = _languageCode == 'ar';
    final cityLabel = _localizedCityName;
    final voiceTitle = isFajrSoft
        ? (isArabic ? 'أذان الفجر الهادئ' : 'Soft Fajr Adhan')
        : (isArabic ? voice.nameAr : voice.nameEn);
    final title = isArabic
        ? '$voiceTitle • ${next.prayer.nameAr}'
        : '$voiceTitle • ${next.prayer.nameEn}';
    final body = 'حيّ على الصلاة • $cityLabel (${next.formattedPrayerTime})';
    try {
      await _platform.invokeMethod<bool>('playAdhanPreview', {
        'title': title,
        'body': body,
        'prayerNameEn': next.prayer.nameEn,
        'prayerNameAr': next.prayer.nameAr,
        'formattedTime': next.formattedPrayerTime,
        'cityName': cityLabel,
        'language': _languageCode,
        'adhanUrl': isFajrSoft
            ? AdhanMuezzin.fajrSoftAudioUrl
            : voice.audioUrl,
        'adhanFile': isFajrSoft
            ? AdhanMuezzin.fajrSoftFileName
            : voice.fileName,
        'softVolume': isFajrSoft,
      });
      unawaited(refreshAdhanCacheStatus());
    } catch (_) {}
  }

  Future<void> stopAdhan() async {
    if (kIsWeb || skipPlatformChannel) return;
    try {
      await _platform.invokeMethod<bool>('stopAdhan');
    } catch (_) {}
  }

  static DateTime? _parseHHMM(String? raw, DateTime date) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return DateTime(date.year, date.month, date.day, h, m);
  }

  /// Pure-Dart offline astronomical prayer time calculator (NOAA solar declination).
  static Map<SalatPrayer, DateTime> calculatePrayerTimes({
    required DateTime date,
    required double latitude,
    required double longitude,
    required SalatCalculationMethod method,
    double? timezoneOffsetHours,
  }) {
    final tz = timezoneOffsetHours ?? date.timeZoneOffset.inMinutes / 60.0;

    double degToRad(double d) => d * math.pi / 180.0;
    double radToDeg(double r) => r * 180.0 / math.pi;
    double fixAngle(double a) {
      var res = a % 360.0;
      if (res < 0) res += 360.0;
      return res;
    }

    double fixHour(double h) {
      var res = h % 24.0;
      if (res < 0) res += 24.0;
      return res;
    }

    var y = date.year;
    var m = date.month;
    final day = date.day;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    final jd =
        (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524.5;
    final d = jd - 2451545.0;

    final g = fixAngle(357.529 + 0.98560028 * d);
    final q = fixAngle(280.459 + 0.98564736 * d);
    final l = fixAngle(
      q + 1.915 * math.sin(degToRad(g)) + 0.020 * math.sin(degToRad(2 * g)),
    );
    final e = 23.439 - 0.00000036 * d;

    final ra =
        radToDeg(
          math.atan2(
            math.cos(degToRad(e)) * math.sin(degToRad(l)),
            math.cos(degToRad(l)),
          ),
        ) /
        15.0;
    var eqt = q / 15.0 - fixHour(ra);
    if (eqt > 12) eqt -= 24;
    if (eqt < -12) eqt += 24;

    final decl = radToDeg(
      math.asin(math.sin(degToRad(e)) * math.sin(degToRad(l))),
    );

    final noon = fixHour(12.0 + tz - longitude / 15.0 - eqt);

    double hourAngleForAltitude(double altDeg) {
      final num =
          math.sin(degToRad(altDeg)) -
          math.sin(degToRad(latitude)) * math.sin(degToRad(decl));
      final den =
          math.cos(degToRad(latitude)) * math.cos(degToRad(decl));
      final ratio = (num / den).clamp(-1.0, 1.0);
      return radToDeg(math.acos(ratio)) / 15.0;
    }

    final fajr = noon - hourAngleForAltitude(-method.fajrAngle);
    final sunset = noon + hourAngleForAltitude(-0.833);
    final asrAlt = radToDeg(
      math.atan(1.0 / (1.0 + math.tan(degToRad((latitude - decl).abs())))),
    );
    final asr = noon + hourAngleForAltitude(asrAlt);
    final isha = method.ishaOffsetMinutes != null
        ? sunset + method.ishaOffsetMinutes! / 60.0
        : noon + hourAngleForAltitude(-(method.ishaAngle ?? 17.0));

    DateTime toDateTime(double hours) {
      final fixed = fixHour(hours);
      final totalMinutes = (fixed * 60).round().clamp(0, 23 * 60 + 59);
      return DateTime(
        date.year,
        date.month,
        date.day,
        totalMinutes ~/ 60,
        totalMinutes % 60,
      );
    }

    return {
      SalatPrayer.fajr: toDateTime(fajr),
      SalatPrayer.dhuhr: toDateTime(noon + 1.0 / 60.0),
      SalatPrayer.asr: toDateTime(asr),
      SalatPrayer.maghrib: toDateTime(sunset + 1.0 / 60.0),
      SalatPrayer.isha: toDateTime(isha),
    };
  }

  @override
  void dispose() {
    _disposed = true;
    _clockTimer?.cancel();
    _clockTimer = null;
    super.dispose();
  }
}
