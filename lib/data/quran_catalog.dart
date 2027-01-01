import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../models/audio_models.dart';

/// Provides famous Quran reciters, 114 Surah metadata, and live MP3Quran directory sync.
class QuranCatalog {
  QuranCatalog._();

  static const String mp3QuranApiUrl =
      'https://www.mp3quran.net/api/v3/reciters?language=en';

  /// Curated top reciters with verified direct 114-Surah CDN streams.
  static const List<Reciter> famousReciters = [
    Reciter(
      id: 'yasser-dosari',
      name: 'Yasser Al-Dosari',
      arabicName: 'ياسر الدوسري',
      style: 'Hafs an Asim • Emotional',
      country: 'Saudi Arabia (Makkah)',
      serverUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/',
      surahTotal: 114,
      accentHex: 0xFF10B981,
      tagline: 'Imam of Masjid al-Haram — deeply moving, soul-stirring cadence',
      featured: true,
      imageAsset: 'assets/images/yasser_al_dosari.jpg',
    ),
    Reciter(
      id: 'mishary-alafasy',
      name: 'Mishary Rashid Alafasy',
      arabicName: 'مشاري راشد العفاسي',
      style: 'Hafs an Asim • Melodic',
      country: 'Kuwait',
      serverUrl: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/',
      surahTotal: 114,
      accentHex: 0xFF0D9488,
      tagline: 'Crystal-clear Tajweed and serene melodic flow',
      featured: true,
      imageAsset: 'assets/images/mishary_alafasy.jpg',
    ),
    Reciter(
      id: 'abdulrahman-sudais',
      name: 'Abdul Rahman Al-Sudais',
      arabicName: 'عبدالرحمن السديس',
      style: 'Hafs an Asim • Haramain',
      country: 'Saudi Arabia (Makkah)',
      serverUrl: 'https://cdn.mp3quran.net/audio/abdulrahman-sudais/r1/',
      surahTotal: 114,
      accentHex: 0xFFD4AF37,
      tagline: 'Iconic Masjid al-Haram Taraweeh & Hajj voice',
      featured: true,
      imageAsset: 'assets/images/abdul_rahman_al_sudais.png',
    ),
    Reciter(
      id: 'maher-muaiqly',
      name: 'Maher Al-Muaiqly',
      arabicName: 'ماهر المعيقلي',
      style: 'Hafs an Asim • Peaceful',
      country: 'Saudi Arabia (Makkah)',
      serverUrl: 'https://cdn.mp3quran.net/audio/maher-muaiqly/r3/',
      surahTotal: 114,
      accentHex: 0xFF2E7D32,
      tagline: 'Calm, balanced, and deeply comforting night recitation',
      featured: true,
      imageAsset: 'assets/images/maher_al_muaiqly.png',
    ),
    Reciter(
      id: 'saad-ghamdi',
      name: 'Saad Al-Ghamdi',
      arabicName: 'سعد الغامدي',
      style: 'Hafs an Asim • Classic',
      country: 'Saudi Arabia (Madinah)',
      serverUrl: 'https://cdn.mp3quran.net/audio/saad-ghamdi/r1/',
      surahTotal: 114,
      accentHex: 0xFF059669,
      tagline: 'Beloved clarity for memorization & daily listening',
      featured: true,
      imageAsset: 'assets/images/saad_al_ghamdi.jpg',
    ),
    Reciter(
      id: 'mansour-salimi',
      name: 'Mansour Al-Salmi',
      arabicName: 'منصور السالمي',
      style: 'Hafs an Asim • Reflective',
      country: 'Saudi Arabia',
      serverUrl: 'https://cdn.mp3quran.net/audio/mansour-salimi/r1/',
      surahTotal: 114,
      accentHex: 0xFF14B8A6,
      tagline: 'Heart-softening pauses for quiet contemplation',
      imageAsset: 'assets/images/mansour_al_salmi.jpg',
    ),
    Reciter(
      id: 'nasser-qatami',
      name: 'Nasser Al-Qatami',
      arabicName: 'ناصر القطامي',
      style: 'Hafs an Asim • Khashiyah',
      country: 'Saudi Arabia (Riyadh)',
      serverUrl: 'https://cdn.mp3quran.net/audio/nasser-qatami/r1/',
      surahTotal: 114,
      accentHex: 0xFFB45309,
      tagline: 'Rich, resonant tone for deep spiritual focus',
      imageAsset: 'assets/images/nasser_al_qatami.jpg',
    ),
    Reciter(
      id: 'mahmoud-husary',
      name: 'Mahmoud Khalil Al-Husary',
      arabicName: 'محمود خليل الحصري',
      style: 'Hafs an Asim • Tajweed Master',
      country: 'Egypt',
      serverUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r5/',
      surahTotal: 114,
      accentHex: 0xFF15803D,
      tagline: 'Gold-standard classical Egyptian Tajweed precision',
      imageAsset: 'assets/images/mahmoud_al_husary.jpg',
    ),
    Reciter(
      id: 'abdulbasit-abdulsamad',
      name: 'Abdul Basit Abdulsamad',
      arabicName: 'عبدالباسط عبدالصمد',
      style: 'Hafs an Asim • Murattal',
      country: 'Egypt',
      serverUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r3/',
      surahTotal: 114,
      accentHex: 0xFFCA8A04,
      tagline: 'Timeless golden voice revered across generations',
      imageAsset: 'assets/images/abdul_basit.jpg',
    ),
    Reciter(
      id: 'saud-shuraim',
      name: 'Saud Al-Shuraim',
      arabicName: 'سعود الشريم',
      style: 'Hafs an Asim • Crisp',
      country: 'Saudi Arabia (Makkah)',
      serverUrl: 'https://cdn.mp3quran.net/audio/saud-shuraim/r1/',
      surahTotal: 114,
      accentHex: 0xFF047857,
      tagline: 'Brisk, clear, and majestic Haramain rhythm',
      imageAsset: 'assets/images/saud_al_shuraim.jpg',
    ),
  ];

  /// Minimal offline fallback list in case asset loading fails in isolated tests.
  static const List<SurahInfo> fallbackSurahs = [
    SurahInfo(
      number: 1,
      arabicName: 'سُورَةُ ٱلْفَاتِحَةِ',
      englishName: 'Al-Faatiha',
      meaning: 'The Opening',
      ayahCount: 7,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 2,
      arabicName: 'سُورَةُ البَقَرَةِ',
      englishName: 'Al-Baqara',
      meaning: 'The Cow',
      ayahCount: 286,
      revelationType: 'Medinan',
    ),
    SurahInfo(
      number: 12,
      arabicName: 'سُورَةُ يُوسُفَ',
      englishName: 'Yusuf',
      meaning: 'Joseph',
      ayahCount: 111,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 18,
      arabicName: 'سُورَةُ الكَهۡفِ',
      englishName: 'Al-Kahf',
      meaning: 'The Cave',
      ayahCount: 110,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 19,
      arabicName: 'سُورَةُ مَرۡيَمَ',
      englishName: 'Maryam',
      meaning: 'Mary',
      ayahCount: 98,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 36,
      arabicName: 'سُورَةُ يسٓ',
      englishName: 'Yaseen',
      meaning: 'Yaseen',
      ayahCount: 83,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 55,
      arabicName: 'سُورَةُ الرَّحۡمَٰن',
      englishName: 'Ar-Rahmaan',
      meaning: 'The Beneficent',
      ayahCount: 78,
      revelationType: 'Medinan',
    ),
    SurahInfo(
      number: 56,
      arabicName: 'سُورَةُ الوَاقِعَةِ',
      englishName: 'Al-Waaqia',
      meaning: 'The Inevitable',
      ayahCount: 96,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 67,
      arabicName: 'سُورَةُ المُلۡكِ',
      englishName: 'Al-Mulk',
      meaning: 'The Sovereignty',
      ayahCount: 30,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 78,
      arabicName: 'سُورَةُ النَّبَإِ',
      englishName: 'An-Naba',
      meaning: 'The Announcement',
      ayahCount: 40,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 87,
      arabicName: 'سُورَةُ الأَعۡلَىٰ',
      englishName: 'Al-A\'laa',
      meaning: 'The Most High',
      ayahCount: 19,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 93,
      arabicName: 'سُورَةُ الضُّحَىٰ',
      englishName: 'Ad-Dhuhaa',
      meaning: 'The Morning Hours',
      ayahCount: 11,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 94,
      arabicName: 'سُورَةُ الشَّرۡحِ',
      englishName: 'Ash-Sharh',
      meaning: 'The Consolation',
      ayahCount: 8,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 97,
      arabicName: 'سُورَةُ القَدۡرِ',
      englishName: 'Al-Qadr',
      meaning: 'The Power, Fate',
      ayahCount: 5,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 112,
      arabicName: 'سُورَةُ الإِخۡلَاصِ',
      englishName: 'Al-Ikhlaas',
      meaning: 'Sincerity',
      ayahCount: 4,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 113,
      arabicName: 'سُورَةُ الفَلَقِ',
      englishName: 'Al-Falaq',
      meaning: 'The Dawn',
      ayahCount: 5,
      revelationType: 'Meccan',
    ),
    SurahInfo(
      number: 114,
      arabicName: 'سُورَةُ النَّاسِ',
      englishName: 'An-Naas',
      meaning: 'Mankind',
      ayahCount: 6,
      revelationType: 'Meccan',
    ),
  ];

  /// Mood/topic tags mapped to well-known Surahs for AI and smart search.
  static List<String> tagsForSurah(int number) {
    return switch (number) {
      1 => ['prayer', 'opening', 'guidance', 'healing', 'daily', 'focus'],
      2 => ['protection', 'peace', 'kursi', 'home', 'morning', 'evening'],
      12 => ['patience', 'heartbreak', 'hope', 'sad', 'story', 'comfort'],
      18 => ['friday', 'jumuah', 'protection', 'light', 'kahf', 'reflection'],
      19 => ['mercy', 'family', 'calm', 'emotional', 'peace'],
      20 => ['calm', 'stress', 'anxiety', 'courage', 'musa'],
      36 => ['heart', 'morning', 'healing', 'blessing', 'yasin'],
      55 => ['gratitude', 'shukr', 'mercy', 'calm', 'beauty', 'sleep'],
      56 => ['rizq', 'evening', 'gratitude', 'provision', 'night'],
      67 => ['sleep', 'night', 'protection', 'bedtime', 'calm'],
      73 => ['night', 'tahajjud', 'ramadan', 'worship', 'calm'],
      78 => ['reflection', 'short', 'commute', 'focus'],
      87 => ['prayer', 'morning', 'peace', 'short'],
      93 => ['sad', 'anxious', 'hope', 'comfort', 'stress', 'healing'],
      94 => ['relief', 'stress', 'anxious', 'study', 'focus', 'hope'],
      97 => ['ramadan', 'night', 'peace', 'blessing', 'sleep'],
      103 => ['time', 'focus', 'work', 'patience', 'short'],
      112 ||
      113 ||
      114 => ['sleep', 'protection', 'morning', 'evening', 'anxiety', 'dhikr'],
      _ => ['quran', 'reflection', 'tilawah'],
    };
  }

  static List<SurahInfo>? _cachedSurahs;

  /// Loads all 114 Surahs from `assets/data/surahs.json`.
  static Future<List<SurahInfo>> loadSurahs() async {
    final cached = _cachedSurahs;
    if (cached != null) return cached;
    try {
      final raw = await rootBundle.loadString(
        'assets/data/surahs.json',
        cache: false,
      );
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = decoded['data'] as List<dynamic>;
      final surahs = list
          .map((item) => SurahInfo.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
      _cachedSurahs = surahs;
      return surahs;
    } catch (_) {
      return fallbackSurahs;
    }
  }

  /// Converts a reciter + list of Surahs into playable [AudioTrack] objects.
  static List<AudioTrack> buildReciterTracks(
    Reciter reciter,
    List<SurahInfo> surahs,
  ) {
    final allowed = reciter.availableSurahs?.toSet();
    final filtered = allowed == null
        ? surahs
        : surahs.where((s) => allowed.contains(s.number)).toList();

    return filtered
        .map(
          (surah) => AudioTrack(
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
            moodTags: tagsForSurah(surah.number),
            imageAsset: reciter.imageAsset ?? 'assets/images/quran_cover.jpg',
          ),
        )
        .toList();
  }

  /// Builds curated Spotify-style Quran playlists across famous reciters.
  static List<AudioPlaylist> buildCuratedQuranPlaylists(
    List<SurahInfo> surahs,
  ) {
    SurahInfo? byNum(int num) {
      for (final s in surahs) {
        if (s.number == num) return s;
      }
      return null;
    }

    Reciter byId(String id) {
      return famousReciters.firstWhere(
        (r) => r.id == id,
        orElse: () => famousReciters.first,
      );
    }

    AudioTrack? trackFor(String reciterId, int surahNum) {
      final surah = byNum(surahNum);
      if (surah == null) return null;
      final reciter = byId(reciterId);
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
        moodTags: tagsForSurah(surah.number),
        imageAsset: reciter.imageAsset ?? 'assets/images/quran_cover.jpg',
      );
    }

    List<AudioTrack> pickTracks(List<(String, int)> pairs) {
      return [for (final pair in pairs) ?trackFor(pair.$1, pair.$2)];
    }

    return [
      AudioPlaylist(
        id: 'pl-yasser-gems',
        title: 'Yasser Al-Dosari Essentials',
        subtitle: 'Heart-softening Haramain gems',
        description: 'Sheikh Yasser Al-Dosari\'s most beloved emotional recitations — from Ad-Duha and Maryam to Al-Mulk and Yusuf.',
        kind: AudioKind.quran,
        accentHex: 0xFF10B981,
        secondaryHex: 0xFF064E3B,
        badge: 'FEATURED RECITER',
        imageAsset: 'assets/images/yasser_al_dosari.jpg',
        tracks: pickTracks([
          ('yasser-dosari', 1),
          ('yasser-dosari', 93),
          ('yasser-dosari', 94),
          ('yasser-dosari', 19),
          ('yasser-dosari', 67),
          ('yasser-dosari', 55),
          ('yasser-dosari', 12),
          ('yasser-dosari', 36),
        ]),
      ),
      AudioPlaylist(
        id: 'pl-night-sakina',
        title: 'Night Tranquility & Sleep',
        subtitle: 'Al-Mulk, Ar-Rahman & soothing Qira\'ah',
        description: 'Calming night recitations curated for winding down before sleep and inviting sakina (serenity) into the heart.',
        kind: AudioKind.quran,
        accentHex: 0xFF0D9488,
        secondaryHex: 0xFF134E4A,
        badge: 'SLEEP & PEACE',
        imageAsset: 'assets/images/nasheed_peace.jpg',
        tracks: pickTracks([
          ('yasser-dosari', 67),
          ('maher-muaiqly', 55),
          ('mansour-salimi', 93),
          ('mishary-alafasy', 112),
          ('mishary-alafasy', 113),
          ('mishary-alafasy', 114),
          ('saad-ghamdi', 56),
          ('maher-muaiqly', 97),
        ]),
      ),
      AudioPlaylist(
        id: 'pl-friday-kahf',
        title: 'Jumu\'ah & Friday Light',
        subtitle: 'Surah Al-Kahf across iconic voices',
        description: 'Illuminate your Friday between the two Fridays with Surah Al-Kahf, Al-Jumu\'a, and Friday blessings.',
        kind: AudioKind.quran,
        accentHex: 0xFFD4AF37,
        secondaryHex: 0xFF78350F,
        badge: 'FRIDAY SUNNAH',
        imageAsset: 'assets/images/reciter_madinah.jpg',
        tracks: pickTracks([
          ('yasser-dosari', 18),
          ('mishary-alafasy', 18),
          ('abdulrahman-sudais', 62),
          ('maher-muaiqly', 18),
          ('saad-ghamdi', 87),
          ('nasser-qatami', 18),
        ]),
      ),
      AudioPlaylist(
        id: 'pl-morning-barakah',
        title: 'Morning Barakah & Protection',
        subtitle: 'Fajr clarity, Yasin & Al-Mu\'awwidhat',
        description: 'Begin your morning with energy, gratitude, and protection from top Madinah and Makkah reciters.',
        kind: AudioKind.quran,
        accentHex: 0xFF059669,
        secondaryHex: 0xFF065F46,
        badge: 'MORNING DHIKR',
        imageAsset: 'assets/images/reciter_madinah.jpg',
        tracks: pickTracks([
          ('mishary-alafasy', 1),
          ('saad-ghamdi', 36),
          ('yasser-dosari', 94),
          ('abdulrahman-sudais', 112),
          ('abdulrahman-sudais', 113),
          ('abdulrahman-sudais', 114),
          ('maher-muaiqly', 103),
        ]),
      ),
      AudioPlaylist(
        id: 'pl-haramain-legends',
        title: 'Haramain & Classical Masters',
        subtitle: 'Sudais, Al-Husary, Abdul Basit & Shuraim',
        description: 'Timeless voices from Makkah, Madinah, and classic Egyptian Tajweed masters.',
        kind: AudioKind.quran,
        accentHex: 0xFFCA8A04,
        secondaryHex: 0xFF422006,
        badge: 'HERITAGE',
        imageAsset: 'assets/images/reciter_classical.jpg',
        tracks: pickTracks([
          ('abdulrahman-sudais', 1),
          ('abdulbasit-abdulsamad', 55),
          ('mahmoud-husary', 1),
          ('saud-shuraim', 78),
          ('nasser-qatami', 12),
          ('mansour-salimi', 73),
        ]),
      ),
    ];
  }

  /// Optionally fetches additional reciters from the live MP3Quran v3 directory.
  static Future<List<Reciter>> fetchAdditionalReciters({
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient
          .get(Uri.parse(mp3QuranApiUrl))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final rawList = (decoded['reciters'] as List<dynamic>?) ?? const [];
      final existingServers = famousReciters
          .map((r) => r.serverUrl.toLowerCase())
          .toSet();

      final extras = <Reciter>[];
      for (final item in rawList) {
        final map = item as Map<String, dynamic>;
        final moshafs = (map['moshaf'] as List<dynamic>?) ?? const [];
        if (moshafs.isEmpty) continue;

        final bestMoshaf = moshafs.cast<Map<String, dynamic>>().reduce((a, b) {
          final aTotal = (a['surah_total'] as int?) ?? 0;
          final bTotal = (b['surah_total'] as int?) ?? 0;
          return aTotal >= bTotal ? a : b;
        });

        final server = (bestMoshaf['server'] as String?) ?? '';
        if (server.isEmpty || existingServers.contains(server.toLowerCase())) {
          continue;
        }
        final surahTotal = (bestMoshaf['surah_total'] as int?) ?? 0;
        if (surahTotal < 20) continue;

        final surahListRaw = (bestMoshaf['surah_list'] as String?) ?? '';
        final available = surahListRaw
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .toList();

        extras.add(
          Reciter(
            id: 'api-${map['id']}',
            name: (map['name'] as String?) ?? 'Reciter',
            arabicName: '',
            style: (bestMoshaf['name'] as String?) ?? 'Murattal',
            country: 'MP3Quran Live Directory',
            serverUrl: server,
            surahTotal: surahTotal,
            accentHex: 0xFF0F766E,
            tagline: '$surahTotal Surahs available online',
            availableSurahs: available.isEmpty ? null : available,
          ),
        );
      }
      return extras;
    } catch (_) {
      return const [];
    } finally {
      if (client == null) httpClient.close();
    }
  }
}
