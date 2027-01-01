import 'package:flutter/foundation.dart';

import '../data/halal_music_catalog.dart';
import '../data/quran_catalog.dart';
import '../models/audio_models.dart';

/// Filters which entity types [CatalogProvider.searchIntelligent] returns.
enum SearchScope { all, surahs, reciters, halal, playlists }

/// Multi-entity ranked result produced by [CatalogProvider.searchIntelligent].
class IntelligentSearchResult {
  const IntelligentSearchResult({
    required this.query,
    required this.normalizedQuery,
    this.reciters = const [],
    this.playlists = const [],
    this.tracks = const [],
    this.intentLabel,
  });

  final String query;
  final String normalizedQuery;
  final List<Reciter> reciters;
  final List<AudioPlaylist> playlists;
  final List<AudioTrack> tracks;
  final String? intentLabel;

  bool get isEmpty => reciters.isEmpty && playlists.isEmpty && tracks.isEmpty;

  int get totalCount => reciters.length + playlists.length + tracks.length;
}

class _SearchIntent {
  const _SearchIntent({
    required this.label,
    required this.triggers,
    this.surahNumbers = const [],
    this.playlistIds = const [],
    this.halalTrackIds = const [],
    this.reciterIds = const [],
    this.tags = const [],
  });

  final String label;
  final List<String> triggers;
  final List<int> surahNumbers;
  final List<String> playlistIds;
  final List<String> halalTrackIds;
  final List<String> reciterIds;
  final List<String> tags;
}

/// Manages Surah metadata, Quran reciters/playlists, and Halal Nasheed catalogs.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider();

  static final RegExp _arabicDiacritics = RegExp(
    r'[\u064B-\u065F\u0670\u0640\u06D6-\u06ED]',
  );
  static final RegExp _whitespace = RegExp(r'\s+');
  static final RegExp _nonWord = RegExp(r'[^a-z0-9\u0600-\u06FF\s]');
  static final RegExp _apostrophes = RegExp("['’`]");
  static final RegExp _pureNumber = RegExp(r'^\d{1,3}$');
  static final RegExp _surahNumberQuery = RegExp(
    r'^(?:surah|sura|سورة|سوره)\s*(\d{1,3})$',
    caseSensitive: false,
  );
  static final RegExp _latinPrefixHyphen = RegExp(
    r'^(?:al|ar|as|ash|an|at|ad|az|el)-',
  );
  static final RegExp _latinPrefixJoined = RegExp(
    r'^(?:ash|al|ar|as|an|at|ad|az|el)(?=[a-z]{3,})',
  );
  static final RegExp _repeatedConsonants = RegExp(
    r'([bcdfghjklmnpqrstvwxz])\1+',
  );
  static final RegExp _arabicTokenRegex = RegExp(r'[\u0600-\u06FF]');

  static const List<_SearchIntent> _searchIntents = [
    _SearchIntent(
      label: 'Night & Sleep Recommendations',
      triggers: [
        'sleep',
        'night',
        'bedtime',
        'rest',
        'insomnia',
        'tired',
        'lullaby',
        'tahajjud',
        'نوم',
        'ليل',
        'سكينه',
      ],
      surahNumbers: [67, 55, 56, 73, 97, 112, 113, 114, 19],
      playlistIds: [
        'pl-halal-sleep-mix',
        'pl-night-sakina',
        'pl-halal-dhikr-focus',
        'pl-halal-arabic-classics',
      ],
      halalTrackIds: [
        'halal:al-jabiri-slow-sleep',
        'halal:agheebo',
        'halal:rabbi-ya-rahman-sleep',
        'halal:mawlaya-ar',
        'halal:asma-ul-husna',
        'halal:hal-laka-serrun',
      ],
      tags: ['sleep', 'night', 'bedtime', 'calm'],
    ),
    _SearchIntent(
      label: 'Calm, Dhikr & Focus',
      triggers: [
        'calm',
        'peace',
        'peaceful',
        'serene',
        'serenity',
        'relax',
        'stress',
        'anxiety',
        'anxious',
        'dhikr',
        'focus',
        'study',
        'meditate',
        'quiet',
        'healing',
        'sad',
        'heartbreak',
        'comfort',
        'هدوء',
        'راحه',
        'طمانينه',
        'ذكر',
        'تركيز',
        'قلق',
        'حزن',
      ],
      surahNumbers: [67, 55, 56, 93, 94, 12, 20, 19, 103, 1],
      playlistIds: [
        'pl-halal-dhikr-focus',
        'pl-night-sakina',
        'pl-halal-arabic-classics',
      ],
      halalTrackIds: [
        'halal:asma-ul-husna',
        'halal:agheebo',
        'halal:guide-me-vocal',
        'halal:ya-rajai',
        'halal:forgive-me-vocal',
        'halal:sejadt',
      ],
      tags: ['calm', 'peace', 'dhikr', 'focus', 'study', 'anxiety', 'stress'],
    ),
    _SearchIntent(
      label: 'Friday & Jumu\'ah Sunnah',
      triggers: [
        'friday',
        'jumuah',
        'jumma',
        'juma',
        'jummah',
        'salawat',
        'جمعه',
        'الجمعه',
      ],
      surahNumbers: [18, 62, 87, 1],
      playlistIds: ['pl-friday-kahf'],
      halalTrackIds: [
        'halal:qamarun-sidnan-nabi',
        'halal:assalamu-alayka-ar',
        'halal:muhammad-vocal',
        'halal:rahmatun-lil-alameen-vocal',
        'halal:ya-taiba-classic',
      ],
      tags: ['friday', 'jumuah', 'salawat'],
    ),
    _SearchIntent(
      label: 'Morning Barakah & Protection',
      triggers: [
        'morning',
        'fajr',
        'sunrise',
        'dawn',
        'barakah',
        'protection',
        'protect',
        'ruqyah',
        'muawwidhat',
        'evening',
        'adhkar',
        'ayat',
        'صباح',
        'فجر',
        'تحصين',
        'رقيه',
        'بركه',
      ],
      surahNumbers: [36, 113, 114, 112, 2, 1, 87, 94],
      playlistIds: ['pl-morning-barakah'],
      halalTrackIds: [
        'halal:radhitu-ar',
        'halal:salamun-salamun-mashup',
        'halal:assalamu-alayka-ar',
        'halal:paradise-vocal',
      ],
      tags: ['morning', 'protection', 'kursi', 'daily'],
    ),
    _SearchIntent(
      label: 'Halal Joy & Celebration',
      triggers: [
        'wedding',
        'happy',
        'joy',
        'celebration',
        'celebrate',
        'eid',
        'nikah',
        'family',
        'upbeat',
        'فرح',
        'زواج',
        'عيد',
        'سعاده',
      ],
      surahNumbers: [55, 19],
      playlistIds: ['pl-halal-joy-wedding'],
      halalTrackIds: [
        'halal:wedding-muqit',
        'halal:mashallah-vocal',
        'halal:tala-al-badru',
        'halal:qamarun-sidnan-nabi',
        'halal:assalamu-alayka-ar',
      ],
      tags: ['wedding', 'happy', 'joy', 'celebration'],
    ),
    _SearchIntent(
      label: 'Halal Gym & Motivation Mix',
      triggers: [
        'gym',
        'workout',
        'training',
        'fitness',
        'sport',
        'run',
        'running',
        'motivation',
        'motivational',
        'hustle',
        'ambition',
        'megamix',
        'جيم',
        'تمارين',
        'رياضه',
        'تحفيز',
        'همه',
        'ميكس',
      ],
      playlistIds: [
        'pl-halal-gym-mix',
        'pl-halal-gym-megamix',
        'pl-halal-motivation-mix',
      ],
      halalTrackIds: [
        'halal:darbuna-darbun-tawil',
        'halal:hibi-ansar-al-huda',
        'halal:my-dream-gym-cut',
        'halal:tomoh-arabic-anthem',
        'halal:ya-rajaee-muqit',
        'halal:ana-muslimun-epic',
        'halal:bismillah-rise-vocal',
      ],
      tags: ['gym', 'workout', 'motivation', 'mix', 'epic'],
    ),
    _SearchIntent(
      label: 'Epic & Trending Halal Hits',
      triggers: [
        'epic',
        'trending',
        'spotify',
        'duff',
        'viral',
        'hits',
        'anthem',
        'nasheed',
        'nasheeds',
        'music',
        'halal',
        'vocal',
        'حماس',
        'اناشيد',
        'نشيد',
        'دف',
      ],
      playlistIds: [
        'pl-halal-epic-spotify',
        'pl-halal-gym-mix',
        'pl-halal-vocal-top',
      ],
      halalTrackIds: [
        'halal:darbuna-darbun-tawil',
        'halal:hibi-ansar-al-huda',
        'halal:rahmatun-lil-alameen-vocal',
        'halal:salamun-salamun-mashup',
        'halal:qamarun-sidnan-nabi',
        'halal:tomoh-arabic-anthem',
        'halal:ana-muslimun-epic',
        'halal:hasbi-rabbi-sami',
      ],
      tags: ['epic', 'trending', 'motivation', 'workout', 'modern'],
    ),
    _SearchIntent(
      label: 'Tajweed & Haramain Masters',
      triggers: [
        'tajweed',
        'classic',
        'classical',
        'masters',
        'legend',
        'legends',
        'haramain',
        'makkah',
        'madinah',
        'egypt',
        'murattal',
        'تجويد',
        'ترتيل',
        'الحرم',
      ],
      surahNumbers: [1, 2, 18, 36, 55, 67],
      playlistIds: ['pl-haramain-legends', 'pl-yasser-gems'],
      reciterIds: [
        'mahmoud-husary',
        'abdulbasit-abdulsamad',
        'abdulrahman-sudais',
        'yasser-dosari',
        'saud-shuraim',
        'saad-ghamdi',
      ],
      tags: ['classic', 'haramain'],
    ),
  ];

  List<SurahInfo> _surahs = QuranCatalog.fallbackSurahs;
  List<Reciter> _reciters = List<Reciter>.from(QuranCatalog.famousReciters);
  List<AudioPlaylist> _quranPlaylists = [];
  List<AudioPlaylist> _halalPlaylists = [];
  bool _loaded = false;
  bool _loadingMoreReciters = false;
  bool _fetchedMoreReciters = false;

  List<SurahInfo> get surahs => _surahs;
  List<Reciter> get reciters => _reciters;
  List<AudioPlaylist> get quranPlaylists => _quranPlaylists;
  List<AudioPlaylist> get halalPlaylists => _halalPlaylists;

  /// Flagship curated Halal mood mixes (Gym, Sleep, Motivation, Mega-Mix).
  List<AudioPlaylist> get halalMoodMixes {
    const ids = [
      'pl-halal-gym-mix',
      'pl-halal-sleep-mix',
      'pl-halal-motivation-mix',
      'pl-halal-gym-megamix',
    ];
    return ids
        .map(
          (id) => _halalPlaylists
              .where((p) => p.id == id)
              .cast<AudioPlaylist?>()
              .firstWhere((_) => true, orElse: () => null),
        )
        .whereType<AudioPlaylist>()
        .toList(growable: false);
  }

  List<AudioTrack> get allHalalTracks => HalalMusicCatalog.tracks;
  bool get loaded => _loaded;
  bool get loadingMoreReciters => _loadingMoreReciters;
  bool get fetchedMoreReciters => _fetchedMoreReciters;

  Future<void> init() async {
    if (_loaded) return;
    _surahs = await QuranCatalog.loadSurahs();
    _quranPlaylists = QuranCatalog.buildCuratedQuranPlaylists(_surahs);
    _halalPlaylists = HalalMusicCatalog.buildPlaylists();
    _loaded = true;
    notifyListeners();
  }

  /// Synchronizes additional reciters from MP3Quran v3 API on demand.
  Future<void> loadMoreOnlineReciters() async {
    if (_loadingMoreReciters || _fetchedMoreReciters) return;
    _loadingMoreReciters = true;
    notifyListeners();

    final extras = await QuranCatalog.fetchAdditionalReciters();
    if (extras.isNotEmpty) {
      _reciters = [...QuranCatalog.famousReciters, ...extras];
      _fetchedMoreReciters = true;
    }
    _loadingMoreReciters = false;
    notifyListeners();
  }

  List<AudioTrack> tracksForReciter(Reciter reciter) {
    return QuranCatalog.buildReciterTracks(reciter, _surahs);
  }

  /// Builds an [AudioPlaylist] representation for a reciter's full Surah library.
  AudioPlaylist playlistForReciter(Reciter reciter) {
    return AudioPlaylist(
      id: 'reciter-${reciter.id}',
      title: reciter.name,
      subtitle: reciter.arabicName.isNotEmpty
          ? '${reciter.arabicName} • ${reciter.style}'
          : reciter.style,
      description: '${reciter.tagline} (${reciter.country}).',
      kind: AudioKind.quran,
      accentHex: reciter.accentHex,
      secondaryHex: 0xFF0A1F17,
      badge: 'QURAN RECITER',
      imageAsset: reciter.imageAsset ?? 'assets/images/quran_cover.jpg',
      tracks: tracksForReciter(reciter),
    );
  }

  /// Resolves any track ID (`halal:...` or `quran:<reciterId>:<surahNum>`) back into an [AudioTrack].
  AudioTrack? resolveTrackById(String id) {
    if (id.startsWith('halal:')) {
      for (final t in HalalMusicCatalog.tracks) {
        if (t.id == id) return t;
      }
      return null;
    }
    if (id.startsWith('quran:')) {
      final parts = id.split(':');
      if (parts.length == 3) {
        final reciterId = parts[1];
        final surahNum = int.tryParse(parts[2]);
        if (surahNum == null) return null;
        final reciter = _reciters.firstWhere(
          (r) => r.id == reciterId,
          orElse: () => QuranCatalog.famousReciters.first,
        );
        final surah = _surahs.firstWhere(
          (s) => s.number == surahNum,
          orElse: () => _surahs.first,
        );
        return AudioTrack(
          id: id,
          title: '${surah.number}. Surah ${surah.englishName}',
          subtitle: '${surah.meaning} • ${surah.ayahCount} Ayahs',
          arabicTitle: surah.arabicName,
          artist: reciter.name,
          kind: AudioKind.quran,
          streamUrl: reciter.surahStreamUrl(surah.number),
          accentHex: reciter.accentHex,
          surahNumber: surah.number,
          reciterId: reciter.id,
          moodTags: QuranCatalog.tagsForSurah(surah.number),
          imageAsset: reciter.imageAsset ?? 'assets/images/quran_cover.jpg',
        );
      }
    }
    return null;
  }

  /// Normalizes Arabic diacritics/hamzas, apostrophes, punctuation, and spacing.
  static String normalizeSearchText(String input) {
    if (input.isEmpty) return '';
    var text = input.toLowerCase();
    text = text.replaceAll(_arabicDiacritics, '');
    text = text
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    text = text.replaceAll(_apostrophes, '');
    text = text.replaceAll(_nonWord, ' ');
    return text.replaceAll(_whitespace, ' ').trim();
  }

  static String _stripArabicArticle(String token) {
    if (token.startsWith('ال') && token.length >= 4) {
      return token.substring(2);
    }
    return token;
  }

  static String _foldLatinPhonetics(String raw) {
    var s = raw.toLowerCase().replaceAll(_apostrophes, '');
    s = s.replaceAll('ph', 'f').replaceAll('dj', 'j');
    s = s
        .replaceAll('aa', 'a')
        .replaceAll('ee', 'i')
        .replaceAll('oo', 'u')
        .replaceAll('uu', 'u')
        .replaceAll('ou', 'u')
        .replaceAll('ei', 'i');
    s = s.replaceAll('o', 'u');
    if (s.length >= 4 && s.endsWith('ah')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.length > 1) {
      s = s[0] + s.substring(1).replaceAll('y', 'i');
    }
    s = s.replaceAllMapped(_repeatedConsonants, (m) => m.group(1)!);
    return s;
  }

  static Set<String> _tokenVariants(String rawToken) {
    final normalized = normalizeSearchText(rawToken);
    if (normalized.isEmpty) return const {};
    final variants = <String>{normalized};

    if (_arabicTokenRegex.hasMatch(normalized)) {
      final strippedAr = _stripArabicArticle(normalized);
      if (strippedAr != normalized) variants.add(strippedAr);
      return variants;
    }

    final foldedFull = _foldLatinPhonetics(rawToken);
    if (foldedFull.isNotEmpty) variants.add(foldedFull);

    final lower = rawToken.toLowerCase().replaceAll(_apostrophes, '');
    if (_latinPrefixHyphen.hasMatch(lower)) {
      final stripped = lower.replaceFirst(_latinPrefixHyphen, '');
      if (stripped.length >= 2) {
        variants.add(normalizeSearchText(stripped));
        variants.add(_foldLatinPhonetics(stripped));
      }
    } else if (_latinPrefixJoined.hasMatch(lower) &&
        lower != 'allah' &&
        lower != 'allahu') {
      final stripped = lower.replaceFirst(_latinPrefixJoined, '');
      if (stripped.length >= 3) {
        variants.add(normalizeSearchText(stripped));
        variants.add(_foldLatinPhonetics(stripped));
      }
    }

    return variants;
  }

  static List<String> _extractRawTokens(String text) {
    if (text.isEmpty) return const [];
    final cleaned = text
        .toLowerCase()
        .replaceAll(_arabicDiacritics, '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(_apostrophes, '')
        .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF\-\s]'), ' ');
    return cleaned
        .split(_whitespace)
        .map((t) => t.replaceAll(RegExp(r'^-+|-+$'), ''))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  static int _boundedLevenshtein(String a, String b, int maxDist) {
    if (a == b) return 0;
    final lenA = a.length;
    final lenB = b.length;
    if ((lenA - lenB).abs() > maxDist) return maxDist + 1;

    var prev = List<int>.generate(lenB + 1, (j) => j);
    var curr = List<int>.filled(lenB + 1, 0);

    for (var i = 1; i <= lenA; i++) {
      curr[0] = i;
      var rowMin = curr[0];
      final charA = a.codeUnitAt(i - 1);
      for (var j = 1; j <= lenB; j++) {
        final cost = charA == b.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        final best = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
        curr[j] = best;
        if (best < rowMin) rowMin = best;
      }
      if (rowMin > maxDist) return maxDist + 1;
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[lenB];
  }

  static int _scoreTokenAgainstField(
    Set<String> queryVariants,
    List<String> fieldRawTokens,
    bool isPrimary,
  ) {
    final weight = isPrimary ? 1.0 : 0.78;
    var best = 0;

    for (final fieldRaw in fieldRawTokens) {
      final fieldNorm = normalizeSearchText(fieldRaw);
      final fieldVariants = _tokenVariants(fieldRaw);

      for (final qv in queryVariants) {
        if (qv.isEmpty) continue;
        final isArabic = _arabicTokenRegex.hasMatch(qv);

        // Exact token match
        if (qv == fieldNorm) {
          final s = (520 * weight).round();
          if (s > best) best = s;
          continue;
        }

        // Arabic normalized match (including stripping ال)
        if (isArabic && fieldVariants.contains(qv)) {
          final s = (480 * weight).round();
          if (s > best) best = s;
          continue;
        }

        // Transliteration / phonetic token exact match
        if (fieldVariants.contains(qv)) {
          final s = (430 * weight).round();
          if (s > best) best = s;
          continue;
        }

        // Prefix match (skip ultra-short Latin prefix noise)
        if (qv.length >= 2) {
          for (final fv in fieldVariants) {
            if (fv.startsWith(qv) && fv.length > qv.length) {
              final s = ((isArabic ? 450 : 380) * weight).round();
              if (s > best) best = s;
              break;
            }
          }
        }

        // Substring match for length >= 3
        if (qv.length >= 3) {
          for (final fv in fieldVariants) {
            if (fv.contains(qv)) {
              final s = (320 * weight).round();
              if (s > best) best = s;
              break;
            }
          }
        }

        // Bounded Levenshtein fuzzy match (Latin tokens len >= 4)
        if (!isArabic && qv.length >= 4) {
          for (final fv in fieldVariants) {
            if (fv.length < 4 || _arabicTokenRegex.hasMatch(fv)) continue;
            final minLen = qv.length < fv.length ? qv.length : fv.length;
            final maxDist = minLen >= 6 ? 2 : 1;
            final dist = _boundedLevenshtein(qv, fv, maxDist);
            if (dist <= maxDist) {
              final base = dist == 1 ? 210 : 145;
              final s = (base * weight).round();
              if (s > best) best = s;
            }
          }
        }
      }
    }
    return best;
  }

  static int _scoreTextMatch({
    required String rawQuery,
    required String normalizedQuery,
    required List<Set<String>> queryTokenVariants,
    required String primaryText,
    required String secondaryText,
    String arabicText = '',
    List<String> tags = const [],
  }) {
    final normPrimary = normalizeSearchText(primaryText);
    final normSecondary = normalizeSearchText(secondaryText);
    final normArabic = normalizeSearchText(arabicText);
    final rawLower = rawQuery.trim().toLowerCase();
    final primaryLower = primaryText.trim().toLowerCase();

    var phraseBonus = 0;
    if (primaryLower == rawLower) {
      phraseBonus = 1000;
    } else if (normPrimary == normalizedQuery ||
        (normArabic.isNotEmpty && normArabic == normalizedQuery)) {
      phraseBonus = 900;
    } else if (normPrimary.startsWith(normalizedQuery) ||
        (normArabic.isNotEmpty && normArabic.startsWith(normalizedQuery))) {
      phraseBonus = 700;
    } else if (normalizedQuery.length >= 3 &&
        (normPrimary.contains(normalizedQuery) ||
            (normArabic.isNotEmpty && normArabic.contains(normalizedQuery)))) {
      phraseBonus = 520;
    } else if (normalizedQuery.length >= 3 &&
        normSecondary.contains(normalizedQuery)) {
      phraseBonus = 340;
    }

    final primaryTokens = [
      ..._extractRawTokens(primaryText),
      if (arabicText.isNotEmpty) ..._extractRawTokens(arabicText),
    ];
    final secondaryTokens = _extractRawTokens(secondaryText);
    final tagTokens = tags.expand(_extractRawTokens).toList();

    var totalTokenScore = 0;
    var matchedCount = 0;
    for (final qv in queryTokenVariants) {
      var bestForToken = _scoreTokenAgainstField(qv, primaryTokens, true);
      final secScore = _scoreTokenAgainstField(qv, secondaryTokens, false);
      if (secScore > bestForToken) bestForToken = secScore;
      final tagScore = _scoreTokenAgainstField(qv, tagTokens, false);
      if (tagScore > bestForToken) bestForToken = (tagScore * 0.92).round();

      if (bestForToken > 0) {
        matchedCount++;
        totalTokenScore += bestForToken;
      }
    }

    if (matchedCount == 0 && phraseBonus == 0) return 0;
    if (queryTokenVariants.length > 1 &&
        matchedCount < queryTokenVariants.length &&
        phraseBonus == 0) {
      // Allow partial multi-token match only if majority matched
      if (matchedCount * 2 < queryTokenVariants.length) return 0;
      return (totalTokenScore * 0.55).round();
    }

    final allMatchedBonus =
        queryTokenVariants.length > 1 &&
            matchedCount == queryTokenVariants.length
        ? 180
        : 0;
    return phraseBonus + totalTokenScore + allMatchedBonus;
  }

  /// Parses pure Surah number queries (`"36"`, `"surah 18"`, `"سورة 1"`).
  static int? _parseSurahNumber(String rawQuery) {
    final trimmed = rawQuery.trim();
    if (_pureNumber.hasMatch(trimmed)) {
      final n = int.tryParse(trimmed);
      if (n != null && n >= 1 && n <= 114) return n;
      return null;
    }
    final m = _surahNumberQuery.firstMatch(trimmed);
    if (m != null) {
      final n = int.tryParse(m.group(1)!);
      if (n != null && n >= 1 && n <= 114) return n;
    }
    return null;
  }

  static List<_SearchIntent> _detectIntents(
    String normalizedQuery,
    List<Set<String>> queryTokenVariants,
  ) {
    final matched = <_SearchIntent>[];
    for (final intent in _searchIntents) {
      final hit = intent.triggers.any((trigger) {
        final normTrig = normalizeSearchText(trigger);
        if (normalizedQuery == normTrig) return true;
        final trigVariants = _tokenVariants(trigger);
        for (final qv in queryTokenVariants) {
          for (final v in qv) {
            if (v == normTrig || trigVariants.contains(v)) return true;
          }
        }
        return false;
      });
      if (hit) matched.add(intent);
    }
    return matched;
  }

  AudioTrack _buildSurahTrack(Reciter reciter, SurahInfo surah) {
    return AudioTrack(
      id: 'quran:${reciter.id}:${surah.number}',
      title: '${surah.number}. Surah ${surah.englishName}',
      subtitle: '${surah.meaning} • ${surah.ayahCount} Ayahs',
      arabicTitle: surah.arabicName,
      artist: reciter.name,
      kind: AudioKind.quran,
      streamUrl: reciter.surahStreamUrl(surah.number),
      accentHex: reciter.accentHex,
      surahNumber: surah.number,
      reciterId: reciter.id,
      moodTags: QuranCatalog.tagsForSurah(surah.number),
      imageAsset: reciter.imageAsset ?? 'assets/images/quran_cover.jpg',
    );
  }

  /// Performs an intelligent multi-entity search across reciters, playlists, Surahs, and Halal tracks.
  IntelligentSearchResult searchIntelligent(
    String query, {
    String preferredReciterId = 'yasser-dosari',
    SearchScope scope = SearchScope.all,
  }) {
    final trimmed = query.trim();
    final normalizedQuery = normalizeSearchText(trimmed);
    if (trimmed.isEmpty || normalizedQuery.isEmpty) {
      return IntelligentSearchResult(
        query: trimmed,
        normalizedQuery: normalizedQuery,
      );
    }

    final rawTokens = _extractRawTokens(trimmed);
    final queryTokenVariants = rawTokens
        .map(_tokenVariants)
        .where((s) => s.isNotEmpty)
        .toList();
    final targetSurahNum = _parseSurahNumber(trimmed);
    final isPureNumeric = _pureNumber.hasMatch(trimmed);
    final intents = targetSurahNum != null
        ? const <_SearchIntent>[]
        : _detectIntents(normalizedQuery, queryTokenVariants);
    final intentLabel = intents.isNotEmpty ? intents.first.label : null;

    final preferredReciter = _reciters.firstWhere(
      (r) => r.id == preferredReciterId,
      orElse: () => _reciters.isNotEmpty
          ? _reciters.first
          : QuranCatalog.famousReciters.first,
    );

    final includeReciters =
        scope == SearchScope.all || scope == SearchScope.reciters;
    final includePlaylists =
        scope == SearchScope.all || scope == SearchScope.playlists;
    final includeSurahs =
        scope == SearchScope.all || scope == SearchScope.surahs;
    final includeHalal = scope == SearchScope.all || scope == SearchScope.halal;

    // 1. Score Reciters
    final scoredReciters = <(Reciter, int)>[];
    if (includeReciters || includeSurahs) {
      for (final reciter in _reciters) {
        var score = isPureNumeric
            ? 0
            : _scoreTextMatch(
                rawQuery: trimmed,
                normalizedQuery: normalizedQuery,
                queryTokenVariants: queryTokenVariants,
                primaryText: reciter.name,
                secondaryText:
                    '${reciter.style} ${reciter.country} ${reciter.tagline}',
                arabicText: reciter.arabicName,
              );
        for (var i = 0; i < intents.length; i++) {
          final idx = intents[i].reciterIds.indexOf(reciter.id);
          if (idx >= 0) {
            score += 240 - (idx * 10);
          }
        }
        if (score > 0) {
          if (reciter.featured) score += 12;
          if (reciter.id == preferredReciterId) score += 16;
          scoredReciters.add((reciter, score));
        }
      }
      scoredReciters.sort((a, b) => b.$2.compareTo(a.$2));
    }

    final matchedReciter = scoredReciters.isNotEmpty &&
            scoredReciters.first.$2 >= 320
        ? scoredReciters.first.$1
        : preferredReciter;

    // 2. Score Playlists
    final allPlaylists = <AudioPlaylist>[..._quranPlaylists, ..._halalPlaylists];
    final scoredPlaylists = <(AudioPlaylist, int)>[];
    if (includePlaylists && !isPureNumeric) {
      for (final pl in allPlaylists) {
        var score = _scoreTextMatch(
          rawQuery: trimmed,
          normalizedQuery: normalizedQuery,
          queryTokenVariants: queryTokenVariants,
          primaryText: pl.title,
          secondaryText: '${pl.subtitle} ${pl.description} ${pl.badge}',
        );
        for (final intent in intents) {
          final idx = intent.playlistIds.indexOf(pl.id);
          if (idx >= 0) {
            score += 260 - (idx * 18);
          }
        }
        if (score > 0) {
          scoredPlaylists.add((pl, score));
        }
      }
      scoredPlaylists.sort((a, b) => b.$2.compareTo(a.$2));
    }

    // 3. Score Tracks (Halal + Surahs) with deduplication by track.id
    final trackScores = <String, (AudioTrack, int)>{};
    void upsertTrack(AudioTrack track, int score) {
      if (score <= 0) return;
      final existing = trackScores[track.id];
      if (existing == null || score > existing.$2) {
        trackScores[track.id] = (track, score);
      }
    }

    if (includeHalal && !isPureNumeric) {
      for (final track in HalalMusicCatalog.tracks) {
        var score = _scoreTextMatch(
          rawQuery: trimmed,
          normalizedQuery: normalizedQuery,
          queryTokenVariants: queryTokenVariants,
          primaryText: track.title,
          secondaryText: '${track.artist} ${track.subtitle}',
          arabicText: track.arabicTitle ?? '',
          tags: track.moodTags,
        );
        for (final intent in intents) {
          final idx = intent.halalTrackIds.indexOf(track.id);
          if (idx >= 0) {
            score += 245 - (idx * 8);
          } else if (intent.tags.any((t) => track.moodTags.contains(t))) {
            score += 170;
          }
        }
        upsertTrack(track, score);
      }
    }

    if (includeSurahs) {
      for (final surah in _surahs) {
        var score = 0;
        if (targetSurahNum != null) {
          if (surah.number == targetSurahNum) {
            score = 1200;
          }
        } else {
          final surahTags = QuranCatalog.tagsForSurah(surah.number);
          score = _scoreTextMatch(
            rawQuery: trimmed,
            normalizedQuery: normalizedQuery,
            queryTokenVariants: queryTokenVariants,
            primaryText: surah.englishName,
            secondaryText: '${surah.meaning} ${surah.revelationType}',
            arabicText: surah.arabicName,
            tags: surahTags,
          );
          for (final intent in intents) {
            final idx = intent.surahNumbers.indexOf(surah.number);
            if (idx >= 0) {
              score += 260 - (idx * 10);
            } else if (intent.tags.any((t) => surahTags.contains(t))) {
              score += 160;
            }
          }
        }
        if (score > 0) {
          final track = _buildSurahTrack(matchedReciter, surah);
          upsertTrack(track, score);
        }
      }

      // If the user searched specifically for a reciter, surface signature Surahs
      if (!isPureNumeric &&
          scoredReciters.isNotEmpty &&
          scoredReciters.first.$2 >= 400) {
        const signatureSurahs = [1, 18, 36, 55, 67, 112];
        final topReciter = scoredReciters.first.$1;
        for (var i = 0; i < signatureSurahs.length; i++) {
          final num = signatureSurahs[i];
          final surah = _surahs.cast<SurahInfo?>().firstWhere(
            (s) => s?.number == num,
            orElse: () => null,
          );
          if (surah != null) {
            upsertTrack(_buildSurahTrack(topReciter, surah), 185 - (i * 4));
          }
        }
      }
    }

    final sortedTracks = trackScores.values.toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));

    final reciterLimit = scope == SearchScope.reciters ? 20 : 12;
    final playlistLimit = scope == SearchScope.playlists ? 20 : 10;

    return IntelligentSearchResult(
      query: trimmed,
      normalizedQuery: normalizedQuery,
      reciters: includeReciters
          ? scoredReciters.take(reciterLimit).map((e) => e.$1).toList()
          : const [],
      playlists: includePlaylists
          ? scoredPlaylists.take(playlistLimit).map((e) => e.$1).toList()
          : const [],
      tracks: (includeSurahs || includeHalal)
          ? sortedTracks.take(40).map((e) => e.$1).toList()
          : const [],
      intentLabel: intentLabel,
    );
  }

  /// Searches across Surahs (via featured reciter), curated tracks, reciters, and Halal Nasheeds.
  List<AudioTrack> searchTracks(
    String query, {
    String preferredReciterId = 'yasser-dosari',
  }) {
    return searchIntelligent(
      query,
      preferredReciterId: preferredReciterId,
      scope: SearchScope.all,
    ).tracks;
  }
}
