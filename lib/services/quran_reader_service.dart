import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/quran_reader_models.dart';

/// Fetches and caches Uthmani Quran words + word-level reciter audio timestamps
/// from the public Quran.com v4 API, persists exact reading bookmarks (Surah,
/// verse, scroll offset, audio position), and ships a complete 7-verse offline
/// Al-Fatihah fallback.
class QuranReaderService {
  QuranReaderService({
    http.Client? httpClient,
    this.skipPrefs = false,
  }) : _http = httpClient ?? http.Client();

  static const String _baseUrl = 'https://api.quran.com/api/v4';
  static const String _reciterPrefKey = 'sakinah_reader_reciter_id_v1';
  static const String _surahPrefKey = 'sakinah_reader_surah_v1';
  static const String _versePrefKey = 'sakinah_reader_verse_v1';
  static const String _scrollPrefKey = 'sakinah_reader_scroll_v1';
  static const String _positionMsPrefKey = 'sakinah_reader_position_ms_v1';
  static const String _fontSizePrefKey = 'sakinah_reader_font_size_v1';
  static const String _syncOffsetPrefKey = 'sakinah_reader_sync_offset_ms_v1';
  static const String _speedPrefKey = 'sakinah_reader_speed_v1';

  /// Verified Quran.com v4 reciters paired with local high-res Sakinah portraits.
  static const List<ReaderReciter> reciters = [
    ReaderReciter(
      id: 'yasser-dosari',
      quranComId: 174,
      name: 'Yasser ad-Dossari',
      arabicName: 'ياسر الدوسري',
      style: 'Murattal • Word by word',
      imageAsset: 'assets/images/yasser_al_dosari.jpg',
      supportsWordSync: true,
    ),
    ReaderReciter(
      id: 'mishary-alafasy',
      quranComId: 7,
      name: 'Mishary Rashid Alafasy',
      arabicName: 'مشاري راشد العفاسي',
      style: 'Murattal • Word by word',
      imageAsset: 'assets/images/mishary_alafasy.jpg',
      supportsWordSync: true,
    ),
    ReaderReciter(
      id: 'abdulrahman-sudais',
      quranComId: 3,
      name: 'Abdul Rahman Al-Sudais',
      arabicName: 'عبدالرحمن السديس',
      style: 'Haramain • Word by word',
      imageAsset: 'assets/images/abdul_rahman_al_sudais.png',
      supportsWordSync: true,
    ),
    ReaderReciter(
      id: 'mahmoud-husary',
      quranComId: 6,
      name: 'Mahmoud Khalil Al-Husary',
      arabicName: 'محمود خليل الحصري',
      style: 'Tajweed • Word by word',
      imageAsset: 'assets/images/mahmoud_al_husary.jpg',
      supportsWordSync: true,
    ),
    ReaderReciter(
      id: 'abdulbasit-abdulsamad',
      quranComId: 2,
      name: 'Abdul Basit Abdulsamad',
      arabicName: 'عبدالباسط عبدالصمد',
      style: 'Murattal • Word by word',
      imageAsset: 'assets/images/abdul_basit.jpg',
      supportsWordSync: true,
    ),
    ReaderReciter(
      id: 'saud-shuraim',
      quranComId: 10,
      name: 'Saud Al-Shuraim',
      arabicName: 'سعود الشريم',
      style: 'Haramain • Word by word',
      imageAsset: 'assets/images/saud_al_shuraim.jpg',
      supportsWordSync: true,
    ),
    ReaderReciter(
      id: 'mohamed-minshawi',
      quranComId: 9,
      name: 'Mohamed Siddiq Al-Minshawi',
      arabicName: 'محمد صديق المنشاوي',
      style: 'Murattal • Word by word',
      imageAsset: 'assets/images/reciter_classical.jpg',
      supportsWordSync: true,
    ),
    ReaderReciter(
      id: 'abu-bakr-shatri',
      quranComId: 4,
      name: 'Abu Bakr Al-Shatri',
      arabicName: 'أبو بكر الشاطري',
      style: 'Murattal • Word by word',
      imageAsset: 'assets/images/reciter_madinah.jpg',
      supportsWordSync: true,
    ),
    ReaderReciter(
      id: 'maher-muaiqly',
      quranComId: 159,
      name: 'Maher Al-Muaiqly',
      arabicName: 'ماهر المعيقلي',
      style: 'Haramain • Verse sync',
      imageAsset: 'assets/images/maher_al_muaiqly.png',
      supportsWordSync: false,
    ),
    ReaderReciter(
      id: 'saad-ghamdi',
      quranComId: 13,
      name: 'Saad Al-Ghamdi',
      arabicName: 'سعد الغامدي',
      style: 'Classic • Verse sync',
      imageAsset: 'assets/images/saad_al_ghamdi.jpg',
      supportsWordSync: false,
    ),
  ];

  final http.Client _http;
  final bool skipPrefs;

  // Shared in-memory caches across screen opens for instant Surah switching
  // and 0ms bookmark restoration even if the user closes & reopens immediately.
  static final Map<int, List<QuranVerse>> _versesCache = {};
  static final Map<String, ({String audioUrl, List<VerseTiming> timings})>
      _audioCache = {};

  /// Synchronous in-memory mirror so closing & reopening restores in 0ms.
  static ReaderBookmark? _latestBookmark;

  /// Live ValueNotifier so Home screen's Quran Read card reflects last bookmark.
  static final ValueNotifier<ReaderBookmark?> bookmarkNotifier =
      ValueNotifier<ReaderBookmark?>(null);

  static void _publishBookmark(ReaderBookmark bookmark) {
    _latestBookmark = bookmark;
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.idle) {
      bookmarkNotifier.value = bookmark;
    } else {
      binding.addPostFrameCallback((_) {
        bookmarkNotifier.value = _latestBookmark;
      });
    }
  }

  static ReaderReciter reciterById(String? id) {
    if (id == null || id.isEmpty) return reciters.first;
    for (final r in reciters) {
      if (r.id == id) return r;
    }
    return reciters.first;
  }

  /// Clears static caches (primarily for deterministic unit tests).
  static void clearMemoryCache() {
    _versesCache.clear();
    _audioCache.clear();
    _latestBookmark = null;
    bookmarkNotifier.value = null;
  }

  /// Loads the latest saved bookmark from in-memory mirror or SharedPreferences.
  Future<ReaderBookmark> loadBookmark() async {
    final live = _latestBookmark ?? bookmarkNotifier.value;
    if (live != null && skipPrefs) return live;
    if (skipPrefs) {
      return ReaderBookmark(
        surahNumber: 1,
        reciterId: reciters.first.id,
      );
    }
    if (live != null) return live;
    try {
      final prefs = await SharedPreferences.getInstance();
      final reciterId =
          reciterById(prefs.getString(_reciterPrefKey)).id;
      final surah = (prefs.getInt(_surahPrefKey) ?? 1).clamp(1, 114);
      final verse = (prefs.getInt(_versePrefKey) ?? 1).clamp(1, 286);
      final scroll = (prefs.getDouble(_scrollPrefKey) ?? 0.0).clamp(0.0, 1e6);
      final posMs = (prefs.getInt(_positionMsPrefKey) ?? 0).clamp(0, 86400000);
      final font = (prefs.getDouble(_fontSizePrefKey) ?? 27.0).clamp(20.0, 38.0);
      final syncMs = (prefs.getInt(_syncOffsetPrefKey) ?? 75).clamp(-500, 500);
      final speed = (prefs.getDouble(_speedPrefKey) ?? 1.0).clamp(0.75, 1.25);
      final loaded = ReaderBookmark(
        surahNumber: surah,
        reciterId: reciterId,
        verseNumber: verse,
        scrollOffset: scroll,
        positionMs: posMs,
        fontSize: font,
        syncOffsetMs: syncMs,
        playbackSpeed: speed,
      );
      _publishBookmark(loaded);
      return loaded;
    } catch (_) {
      return ReaderBookmark(
        surahNumber: 1,
        reciterId: reciters.first.id,
      );
    }
  }

  /// Persists the exact reading & listening checkpoint synchronously in memory
  /// and asynchronously to SharedPreferences.
  Future<void> saveBookmark(ReaderBookmark bookmark) async {
    final normalized = ReaderBookmark(
      surahNumber: bookmark.surahNumber.clamp(1, 114),
      reciterId: reciterById(bookmark.reciterId).id,
      verseNumber: bookmark.verseNumber.clamp(1, 286),
      scrollOffset: bookmark.scrollOffset < 0 ? 0.0 : bookmark.scrollOffset,
      positionMs: bookmark.positionMs < 0 ? 0 : bookmark.positionMs,
      fontSize: bookmark.fontSize.clamp(20.0, 38.0),
      syncOffsetMs: bookmark.syncOffsetMs.clamp(-500, 500),
      playbackSpeed: bookmark.playbackSpeed.clamp(0.75, 1.25),
    );
    _publishBookmark(normalized);
    if (skipPrefs) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setInt(_surahPrefKey, normalized.surahNumber),
        prefs.setString(_reciterPrefKey, normalized.reciterId),
        prefs.setInt(_versePrefKey, normalized.verseNumber),
        prefs.setDouble(_scrollPrefKey, normalized.scrollOffset),
        prefs.setInt(_positionMsPrefKey, normalized.positionMs),
        prefs.setDouble(_fontSizePrefKey, normalized.fontSize),
        prefs.setInt(_syncOffsetPrefKey, normalized.syncOffsetMs),
        prefs.setDouble(_speedPrefKey, normalized.playbackSpeed),
      ]);
    } catch (_) {
      // Non-fatal preference failure.
    }
  }

  /// Loads Uthmani words and synchronized reciter audio/timestamps for [surahNumber].
  Future<SyncedSurahData> loadSurah({
    required int surahNumber,
    required ReaderReciter reciter,
  }) async {
    final safeSurah = surahNumber.clamp(1, 114);
    try {
      final results = await Future.wait<dynamic>([
        _fetchVerses(safeSurah),
        _fetchAudioAndTimings(safeSurah, reciter),
      ]);
      final verses = results[0] as List<QuranVerse>;
      final audio =
          results[1] as ({String audioUrl, List<VerseTiming> timings});
      return SyncedSurahData(
        surahNumber: safeSurah,
        reciter: reciter,
        audioUrl: audio.audioUrl,
        verses: verses,
        timings: audio.timings,
      );
    } catch (err) {
      if (safeSurah == 1) {
        return offlineFatihahFallback(reciter);
      }
      rethrow;
    }
  }

  Future<List<QuranVerse>> _fetchVerses(int surahNumber) async {
    final cached = _versesCache[surahNumber];
    if (cached != null) return cached;

    final allVerses = <QuranVerse>[];
    var page = 1;
    while (page <= 10) {
      final uri = Uri.parse(
        '$_baseUrl/verses/by_chapter/$surahNumber'
        '?language=en&words=true&word_fields=text_uthmani&per_page=300&page=$page',
      );
      final resp = await _http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) {
        throw Exception('Quran text request failed (${resp.statusCode})');
      }
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final rawVerses = (body['verses'] as List<dynamic>?) ?? const [];
      for (final item in rawVerses) {
        if (item is! Map<String, dynamic>) continue;
        final verseKey = (item['verse_key'] as String?) ?? '';
        final verseNumber =
            (item['verse_number'] as num?)?.toInt() ??
            int.tryParse(verseKey.split(':').last) ??
            (allVerses.length + 1);
        final rawWords = (item['words'] as List<dynamic>?) ?? const [];
        final words = <QuranWord>[];
        for (final w in rawWords) {
          if (w is! Map<String, dynamic>) continue;
          final charType = (w['char_type_name'] as String?) ?? 'word';
          final text =
              (w['text_uthmani'] as String?) ?? (w['text'] as String?) ?? '';
          if (text.trim().isEmpty) continue;
          final pos = (w['position'] as num?)?.toInt() ?? (words.length + 1);
          final transMap = w['translation'];
          final translitMap = w['transliteration'];
          words.add(
            QuranWord(
              position: pos,
              textUthmani: text.trim(),
              verseNumber: verseNumber,
              verseKey: verseKey.isEmpty ? '$surahNumber:$verseNumber' : verseKey,
              isEndMarker: charType == 'end',
              translation:
                  transMap is Map ? (transMap['text']?.toString() ?? '') : '',
              transliteration: translitMap is Map
                  ? (translitMap['text']?.toString() ?? '')
                  : '',
            ),
          );
        }
        if (words.isNotEmpty) {
          allVerses.add(
            QuranVerse(
              verseNumber: verseNumber,
              verseKey: verseKey.isEmpty ? '$surahNumber:$verseNumber' : verseKey,
              words: words,
            ),
          );
        }
      }

      final pagination = body['pagination'] as Map<String, dynamic>?;
      final nextPage = pagination?['next_page'];
      if (nextPage == null) break;
      page = (nextPage as num).toInt();
    }

    if (allVerses.isEmpty) {
      throw Exception('No verses returned for Surah $surahNumber');
    }
    _versesCache[surahNumber] = allVerses;
    return allVerses;
  }

  Future<({String audioUrl, List<VerseTiming> timings})> _fetchAudioAndTimings(
    int surahNumber,
    ReaderReciter reciter,
  ) async {
    final key = '${reciter.quranComId}:$surahNumber';
    final cached = _audioCache[key];
    if (cached != null) return cached;

    final uri = Uri.parse(
      '$_baseUrl/chapter_recitations/${reciter.quranComId}/$surahNumber?segments=true',
    );
    final resp = await _http
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode != 200) {
      throw Exception('Recitation timing request failed (${resp.statusCode})');
    }
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    final audioFile = (body['audio_file'] as Map<String, dynamic>?) ?? const {};
    final audioUrl = (audioFile['audio_url'] as String?) ?? '';
    final rawTimestamps =
        (audioFile['timestamps'] as List<dynamic>?) ?? const [];

    final timings = <VerseTiming>[];
    for (var i = 0; i < rawTimestamps.length; i++) {
      final item = rawTimestamps[i];
      if (item is! Map<String, dynamic>) continue;
      final verseKey = (item['verse_key'] as String?) ?? '$surahNumber:${i + 1}';
      final verseNumber =
          int.tryParse(verseKey.split(':').last) ?? (i + 1);
      final startMs = (item['timestamp_from'] as num?)?.round() ?? 0;
      final endMs = (item['timestamp_to'] as num?)?.round() ?? startMs;

      final segments = <WordSegment>[];
      final rawSegments = item['segments'];
      if (rawSegments is List) {
        for (final seg in rawSegments) {
          if (seg is List && seg.length >= 3) {
            final wp = (seg[0] as num?)?.toInt();
            final sMs = (seg[1] as num?)?.round();
            final eMs = (seg[2] as num?)?.round();
            if (wp != null && sMs != null && eMs != null && eMs >= sMs) {
              segments.add(
                WordSegment(wordPosition: wp, startMs: sMs, endMs: eMs),
              );
            }
          }
        }
      }
      segments.sort((a, b) => a.startMs.compareTo(b.startMs));
      timings.add(
        VerseTiming(
          verseNumber: verseNumber,
          verseKey: verseKey,
          startMs: startMs,
          endMs: endMs,
          segments: segments,
        ),
      );
    }

    timings.sort((a, b) => a.startMs.compareTo(b.startMs));
    final parsed = (audioUrl: audioUrl, timings: timings);
    _audioCache[key] = parsed;
    return parsed;
  }

  /// Complete 7-verse Surah Al-Fatihah Uthmani text + verified Yasser ad-Dossari
  /// word-by-word timings so offline/fallback sessions stay 100% synchronized.
  static SyncedSurahData offlineFatihahFallback(ReaderReciter reciter) {
    const verses = <QuranVerse>[
      QuranVerse(
        verseNumber: 1,
        verseKey: '1:1',
        words: [
          QuranWord(position: 1, textUthmani: 'بِسْمِ', verseNumber: 1, verseKey: '1:1', translation: 'In (the) name', transliteration: "bis'mi"),
          QuranWord(position: 2, textUthmani: 'ٱللَّهِ', verseNumber: 1, verseKey: '1:1', translation: '(of) Allah', transliteration: 'l-lahi'),
          QuranWord(position: 3, textUthmani: 'ٱلرَّحْمَـٰنِ', verseNumber: 1, verseKey: '1:1', translation: 'the Most Gracious', transliteration: 'l-raḥmāni'),
          QuranWord(position: 4, textUthmani: 'ٱلرَّحِيمِ', verseNumber: 1, verseKey: '1:1', translation: 'the Most Merciful', transliteration: 'l-raḥīmi'),
        ],
      ),
      QuranVerse(
        verseNumber: 2,
        verseKey: '1:2',
        words: [
          QuranWord(position: 1, textUthmani: 'ٱلْحَمْدُ', verseNumber: 2, verseKey: '1:2', translation: 'All praises', transliteration: 'al-ḥamdu'),
          QuranWord(position: 2, textUthmani: 'لِلَّهِ', verseNumber: 2, verseKey: '1:2', translation: 'be to Allah', transliteration: 'lillāhi'),
          QuranWord(position: 3, textUthmani: 'رَبِّ', verseNumber: 2, verseKey: '1:2', translation: 'Lord', transliteration: 'rabbi'),
          QuranWord(position: 4, textUthmani: 'ٱلْعَـٰلَمِينَ', verseNumber: 2, verseKey: '1:2', translation: 'of the universe', transliteration: 'l-ʿālamīna'),
        ],
      ),
      QuranVerse(
        verseNumber: 3,
        verseKey: '1:3',
        words: [
          QuranWord(position: 1, textUthmani: 'ٱلرَّحْمَـٰنِ', verseNumber: 3, verseKey: '1:3', translation: 'The Most Gracious', transliteration: 'al-raḥmāni'),
          QuranWord(position: 2, textUthmani: 'ٱلرَّحِيمِ', verseNumber: 3, verseKey: '1:3', translation: 'the Most Merciful', transliteration: 'l-raḥīmi'),
        ],
      ),
      QuranVerse(
        verseNumber: 4,
        verseKey: '1:4',
        words: [
          QuranWord(position: 1, textUthmani: 'مَـٰلِكِ', verseNumber: 4, verseKey: '1:4', translation: 'Master', transliteration: 'māliki'),
          QuranWord(position: 2, textUthmani: 'يَوْمِ', verseNumber: 4, verseKey: '1:4', translation: '(of the) Day', transliteration: 'yawmi'),
          QuranWord(position: 3, textUthmani: 'ٱلدِّينِ', verseNumber: 4, verseKey: '1:4', translation: 'of Judgment', transliteration: 'l-dīni'),
        ],
      ),
      QuranVerse(
        verseNumber: 5,
        verseKey: '1:5',
        words: [
          QuranWord(position: 1, textUthmani: 'إِيَّاكَ', verseNumber: 5, verseKey: '1:5', translation: 'You Alone', transliteration: 'iyyāka'),
          QuranWord(position: 2, textUthmani: 'نَعْبُدُ', verseNumber: 5, verseKey: '1:5', translation: 'we worship', transliteration: 'naʿbudu'),
          QuranWord(position: 3, textUthmani: 'وَإِيَّاكَ', verseNumber: 5, verseKey: '1:5', translation: 'and You Alone', transliteration: 'wa-iyyāka'),
          QuranWord(position: 4, textUthmani: 'نَسْتَعِينُ', verseNumber: 5, verseKey: '1:5', translation: 'we ask for help', transliteration: 'nastaʿīnu'),
        ],
      ),
      QuranVerse(
        verseNumber: 6,
        verseKey: '1:6',
        words: [
          QuranWord(position: 1, textUthmani: 'ٱهْدِنَا', verseNumber: 6, verseKey: '1:6', translation: 'Guide us', transliteration: "ih'dinā"),
          QuranWord(position: 2, textUthmani: 'ٱلصِّرَٰطَ', verseNumber: 6, verseKey: '1:6', translation: '(to) the path', transliteration: 'l-ṣirāṭa'),
          QuranWord(position: 3, textUthmani: 'ٱلْمُسْتَقِيمَ', verseNumber: 6, verseKey: '1:6', translation: 'the straight', transliteration: "l-mus'taqīma"),
        ],
      ),
      QuranVerse(
        verseNumber: 7,
        verseKey: '1:7',
        words: [
          QuranWord(position: 1, textUthmani: 'صِرَٰطَ', verseNumber: 7, verseKey: '1:7', translation: '(The) path', transliteration: 'ṣirāṭa'),
          QuranWord(position: 2, textUthmani: 'ٱلَّذِينَ', verseNumber: 7, verseKey: '1:7', translation: 'of those', transliteration: 'alladhīna'),
          QuranWord(position: 3, textUthmani: 'أَنْعَمْتَ', verseNumber: 7, verseKey: '1:7', translation: 'You have bestowed favor', transliteration: 'anʿamta'),
          QuranWord(position: 4, textUthmani: 'عَلَيْهِمْ', verseNumber: 7, verseKey: '1:7', translation: 'upon them', transliteration: 'ʿalayhim'),
          QuranWord(position: 5, textUthmani: 'غَيْرِ', verseNumber: 7, verseKey: '1:7', translation: 'not', transliteration: 'ghayri'),
          QuranWord(position: 6, textUthmani: 'ٱلْمَغْضُوبِ', verseNumber: 7, verseKey: '1:7', translation: '(of) those who earned wrath', transliteration: 'l-maghḍūbi'),
          QuranWord(position: 7, textUthmani: 'عَلَيْهِمْ', verseNumber: 7, verseKey: '1:7', translation: 'upon themselves', transliteration: 'ʿalayhim'),
          QuranWord(position: 8, textUthmani: 'وَلَا', verseNumber: 7, verseKey: '1:7', translation: 'and not', transliteration: 'walā'),
          QuranWord(position: 9, textUthmani: 'ٱلضَّآلِّينَ', verseNumber: 7, verseKey: '1:7', translation: '(of) those who go astray', transliteration: 'l-ḍālīna'),
        ],
      ),
    ];

    const timings = <VerseTiming>[
      VerseTiming(
        verseNumber: 1,
        verseKey: '1:1',
        startMs: 160,
        endMs: 3083,
        segments: [
          WordSegment(wordPosition: 1, startMs: 160, endMs: 761),
          WordSegment(wordPosition: 2, startMs: 781, endMs: 1412),
          WordSegment(wordPosition: 3, startMs: 1412, endMs: 2313),
          WordSegment(wordPosition: 4, startMs: 2313, endMs: 2983),
        ],
      ),
      VerseTiming(
        verseNumber: 2,
        verseKey: '1:2',
        startMs: 3184,
        endMs: 8890,
        segments: [
          WordSegment(wordPosition: 1, startMs: 3284, endMs: 3814),
          WordSegment(wordPosition: 2, startMs: 3814, endMs: 4605),
          WordSegment(wordPosition: 3, startMs: 4605, endMs: 5146),
          WordSegment(wordPosition: 4, startMs: 5206, endMs: 8690),
        ],
      ),
      VerseTiming(
        verseNumber: 3,
        verseKey: '1:3',
        startMs: 9711,
        endMs: 15657,
        segments: [
          WordSegment(wordPosition: 1, startMs: 9911, endMs: 10952),
          WordSegment(wordPosition: 2, startMs: 10952, endMs: 15457),
        ],
      ),
      VerseTiming(
        verseNumber: 4,
        verseKey: '1:4',
        startMs: 16178,
        endMs: 21825,
        segments: [
          WordSegment(wordPosition: 1, startMs: 16278, endMs: 16989),
          WordSegment(wordPosition: 2, startMs: 16989, endMs: 17500),
          WordSegment(wordPosition: 3, startMs: 17500, endMs: 21825),
        ],
      ),
      VerseTiming(
        verseNumber: 5,
        verseKey: '1:5',
        startMs: 22305,
        endMs: 28712,
        segments: [
          WordSegment(wordPosition: 1, startMs: 22405, endMs: 23226),
          WordSegment(wordPosition: 2, startMs: 23266, endMs: 23887),
          WordSegment(wordPosition: 3, startMs: 23887, endMs: 24788),
          WordSegment(wordPosition: 4, startMs: 24828, endMs: 28712),
        ],
      ),
      VerseTiming(
        verseNumber: 6,
        verseKey: '1:6',
        startMs: 29433,
        endMs: 32036,
        segments: [
          WordSegment(wordPosition: 1, startMs: 29533, endMs: 30174),
          WordSegment(wordPosition: 2, startMs: 30174, endMs: 30995),
          WordSegment(wordPosition: 3, startMs: 31015, endMs: 32036),
        ],
      ),
      VerseTiming(
        verseNumber: 7,
        verseKey: '1:7',
        startMs: 32136,
        endMs: 47474,
        segments: [
          WordSegment(wordPosition: 1, startMs: 32136, endMs: 32877),
          WordSegment(wordPosition: 2, startMs: 32897, endMs: 33628),
          WordSegment(wordPosition: 3, startMs: 33628, endMs: 34459),
          WordSegment(wordPosition: 4, startMs: 34459, endMs: 36401),
          WordSegment(wordPosition: 5, startMs: 36401, endMs: 36932),
          WordSegment(wordPosition: 6, startMs: 36932, endMs: 37793),
          WordSegment(wordPosition: 7, startMs: 37793, endMs: 38844),
          WordSegment(wordPosition: 8, startMs: 38844, endMs: 39264),
          WordSegment(wordPosition: 9, startMs: 39264, endMs: 47474),
        ],
      ),
    ];

    return SyncedSurahData(
      surahNumber: 1,
      reciter: reciter,
      audioUrl: 'https://download.quranicaudio.com/qdc/yasser_ad-dussary/mp3/1.mp3',
      verses: verses,
      timings: timings,
      isOfflineFallback: true,
    );
  }
}
