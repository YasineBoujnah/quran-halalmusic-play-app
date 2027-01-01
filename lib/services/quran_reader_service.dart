import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/quran_reader_models.dart';

/// Fetches and caches Uthmani Quran words + word-level reciter audio timestamps
/// from the public Quran.com v4 API, with built-in offline Al-Fatihah fallback.
class QuranReaderService {
  QuranReaderService({
    http.Client? httpClient,
    this.skipPrefs = false,
  }) : _http = httpClient ?? http.Client();

  static const String _baseUrl = 'https://api.quran.com/api/v4';
  static const String _reciterPrefKey = 'sakinah_reader_reciter_id_v1';
  static const String _surahPrefKey = 'sakinah_reader_surah_v1';
  static const String _fontSizePrefKey = 'sakinah_reader_font_size_v1';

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

  // Shared in-memory caches across screen opens for instant Surah switching.
  static final Map<int, List<QuranVerse>> _versesCache = {};
  static final Map<String, ({String audioUrl, List<VerseTiming> timings})>
      _audioCache = {};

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
  }

  Future<({String reciterId, int surahNumber, double fontSize})>
      loadPreferences() async {
    if (skipPrefs) {
      return (reciterId: reciters.first.id, surahNumber: 1, fontSize: 27.0);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final reciterId = prefs.getString(_reciterPrefKey) ?? reciters.first.id;
      final surah = (prefs.getInt(_surahPrefKey) ?? 1).clamp(1, 114);
      final font = (prefs.getDouble(_fontSizePrefKey) ?? 27.0).clamp(20.0, 38.0);
      return (
        reciterId: reciterById(reciterId).id,
        surahNumber: surah,
        fontSize: font,
      );
    } catch (_) {
      return (reciterId: reciters.first.id, surahNumber: 1, fontSize: 27.0);
    }
  }

  Future<void> savePreferences({
    String? reciterId,
    int? surahNumber,
    double? fontSize,
  }) async {
    if (skipPrefs) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (reciterId != null) await prefs.setString(_reciterPrefKey, reciterId);
      if (surahNumber != null) {
        await prefs.setInt(_surahPrefKey, surahNumber.clamp(1, 114));
      }
      if (fontSize != null) {
        await prefs.setDouble(_fontSizePrefKey, fontSize.clamp(20.0, 38.0));
      }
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
              translation: transMap is Map ? (transMap['text']?.toString() ?? '') : '',
              transliteration:
                  translitMap is Map ? (translitMap['text']?.toString() ?? '') : '',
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

  /// Authentic built-in Surah Al-Fatihah Uthmani text + Yasser ad-Dossari timings
  /// so first launch and offline/test environments always show real Quran script.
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
