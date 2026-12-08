import '../data/halal_music_catalog.dart';
import '../data/quran_catalog.dart';
import '../models/audio_models.dart';

/// Intent rule mapping spiritual moods/situations to Surahs, Reciters, and Nasheeds.
class _MoodProfile {
  const _MoodProfile({
    required this.id,
    required this.label,
    required this.keywords,
    required this.headline,
    required this.spiritualNote,
    required this.surahPicks,
    required this.nasheedIds,
    required this.accentHex,
    required this.secondaryHex,
    required this.followUps,
  });

  final String id;
  final String label;
  final List<String> keywords;
  final String headline;
  final String spiritualNote;
  final List<(String reciterId, int surah)> surahPicks;
  final List<String> nasheedIds;
  final int accentHex;
  final int secondaryHex;
  final List<String> followUps;
}

/// Smart Islamic mood, topic, and reciter recommendation engine ("Noor AI").
///
/// Runs cleanly offline with spiritual heuristics and natural-language intent
/// parsing, and exposes a clean seam for adding a live Gemini API provider later.
class NoorAiService {
  const NoorAiService();

  static const List<String> quickMoodChips = [
    'Peace for Anxiety & Stress',
    'Sleep & Night Sakina',
    'Morning Energy & Barakah',
    'Gratitude & Happiness',
    'Focus & Study',
    'Heartbreak & Healing',
    'Friday & Jumu\'ah Light',
    'Halal Wedding & Joy',
  ];

  static const List<_MoodProfile> _profiles = [
    _MoodProfile(
      id: 'sleep',
      label: 'Sleep & Night Sakina',
      keywords: [
        'sleep',
        'insomnia',
        'night',
        'bed',
        'tired',
        'rest',
        'dormir',
        'nuit',
        'mulk',
        'نوم',
      ],
      headline: 'Night Tranquility Mix',
      spiritualNote:
          'Surah Al-Mulk brings nightly protection, paired with calming, unhurried recitations from Yasser Al-Dosari & Maher Al-Muaiqly plus soft vocal dhikr.',
      surahPicks: [
        ('yasser-dosari', 67),
        ('maher-muaiqly', 55),
        ('mishary-alafasy', 112),
        ('mishary-alafasy', 113),
        ('mishary-alafasy', 114),
      ],
      nasheedIds: ['halal:agheebo', 'halal:asma-ul-husna'],
      accentHex: 0xFF0D9488,
      secondaryHex: 0xFF0F172A,
      followUps: [
        'Only Yasser Al-Dosari for sleep',
        'Soft vocal nasheeds for night',
        'Surah Ar-Rahman & Al-Mulk',
      ],
    ),
    _MoodProfile(
      id: 'anxiety',
      label: 'Peace for Anxiety',
      keywords: [
        'anxious',
        'anxiety',
        'stress',
        'stressed',
        'worry',
        'panic',
        'fear',
        'calm',
        'peace',
        'relax',
        'sakina',
        'قلق',
      ],
      headline: 'Sakina — Ease After Hardship',
      spiritualNote:
          '“Verily, with hardship comes ease” (94:6). Surah Ad-Duha and Ash-Sharh remind the heart that Allah has never forsaken you, balanced with soothing acapella remembrance.',
      surahPicks: [
        ('yasser-dosari', 93),
        ('yasser-dosari', 94),
        ('mansour-salimi', 20),
        ('saad-ghamdi', 55),
      ],
      nasheedIds: [
        'halal:ya-rajai',
        'halal:forgive-me-vocal',
        'halal:asma-ul-husna',
      ],
      accentHex: 0xFF10B981,
      secondaryHex: 0xFF064E3B,
      followUps: [
        'Quran only for anxiety',
        'Halal nasheeds for stress relief',
        'Surah Yusuf for patience',
      ],
    ),
    _MoodProfile(
      id: 'morning',
      label: 'Morning Barakah',
      keywords: [
        'morning',
        'fajr',
        'wake',
        'energy',
        'start',
        'day',
        'work',
        'barakah',
        'matin',
        'صباح',
      ],
      headline: 'Fajr & Morning Barakah',
      spiritualNote:
          'Start your day anchored in gratitude and protection with Al-Fatiha, Yasin, and uplifting vocal-only morning praises.',
      surahPicks: [
        ('mishary-alafasy', 1),
        ('saad-ghamdi', 36),
        ('yasser-dosari', 94),
        ('abdulrahman-sudais', 112),
      ],
      nasheedIds: [
        'halal:radhitu-ar',
        'halal:assalamu-alayka-ar',
        'halal:paradise-vocal',
      ],
      accentHex: 0xFF059669,
      secondaryHex: 0xFF065F46,
      followUps: [
        'Uplifting Halal Nasheeds only',
        'Morning Quran with Mishary Alafasy',
        'Protection Surahs (3 Quls)',
      ],
    ),
    _MoodProfile(
      id: 'gratitude',
      label: 'Gratitude & Joy',
      keywords: [
        'gratitude',
        'grateful',
        'happy',
        'thankful',
        'shukr',
        'joy',
        'blessed',
        'alhamdulillah',
        'شكر',
      ],
      headline: 'Shukr & Radiant Gratitude',
      spiritualNote:
          'Surah Ar-Rahman echoes “Which of the favors of your Lord will you deny?” — uplifting the heart in thankfulness.',
      surahPicks: [
        ('yasser-dosari', 55),
        ('mishary-alafasy', 1),
        ('saad-ghamdi', 108),
      ],
      nasheedIds: [
        'halal:radhitu-ar',
        'halal:mashallah-vocal',
        'halal:paradise-vocal',
        'halal:sejadt',
      ],
      accentHex: 0xFFD4AF37,
      secondaryHex: 0xFF78350F,
      followUps: [
        'Halal joy & celebration mix',
        'Surah Ar-Rahman by Abdul Basit',
        'Play thankful nasheeds',
      ],
    ),
    _MoodProfile(
      id: 'focus',
      label: 'Focus & Study',
      keywords: [
        'focus',
        'study',
        'reading',
        'concentrate',
        'coding',
        'deep',
        'lofi',
        'ambient',
        'concentration',
      ],
      headline: 'Deep Focus & Mindful Flow',
      spiritualNote:
          'Steady, rhythmic Tajweed from Al-Husary and Maher Al-Muaiqly paired with gentle vocal dhikr to keep your mind clear.',
      surahPicks: [
        ('mahmoud-husary', 1),
        ('maher-muaiqly', 103),
        ('saad-ghamdi', 78),
        ('mishary-alafasy', 87),
      ],
      nasheedIds: [
        'halal:asma-ul-husna',
        'halal:guide-me-vocal',
        'halal:mawlaya-ar',
      ],
      accentHex: 0xFF14B8A6,
      secondaryHex: 0xFF134E4A,
      followUps: [
        'Classic Tajweed by Al-Husary',
        'Vocal dhikr only for studying',
        'Short Surahs mix',
      ],
    ),
    _MoodProfile(
      id: 'healing',
      label: 'Heartbreak & Healing',
      keywords: [
        'sad',
        'cry',
        'heartbreak',
        'lonely',
        'grief',
        'broken',
        'forgive',
        'istighfar',
        'repent',
        'hope',
        'healing',
        'حزن',
      ],
      headline: 'Comfort for a Heavy Heart',
      spiritualNote:
          'Surah Yusuf reminds us that pain transforms into triumph by Allah\'s plan, alongside gentle songs of hope and tawbah.',
      surahPicks: [
        ('yasser-dosari', 12),
        ('nasser-qatami', 19),
        ('yasser-dosari', 93),
        ('mansour-salimi', 39),
      ],
      nasheedIds: [
        'halal:forgive-me-vocal',
        'halal:ya-rajai',
        'halal:hal-laka-serrun',
      ],
      accentHex: 0xFF0F766E,
      secondaryHex: 0xFF1E293B,
      followUps: [
        'Yasser Al-Dosari Surah Yusuf & Maryam',
        'Emotional Arabic nasheeds',
        'Istighfar & forgiveness mix',
      ],
    ),
    _MoodProfile(
      id: 'friday',
      label: 'Friday & Salawat',
      keywords: [
        'friday',
        'jumuah',
        'jummah',
        'kahf',
        'salawat',
        'prophet',
        'muhammad',
        'vendredi',
        'الجمعة',
      ],
      headline: 'Jumu\'ah Light & Salawat',
      spiritualNote:
          'Illuminating your Friday with Surah Al-Kahf and pure vocal salawat upon the Messenger of Allah ﷺ.',
      surahPicks: [
        ('yasser-dosari', 18),
        ('abdulrahman-sudais', 62),
        ('mishary-alafasy', 18),
      ],
      nasheedIds: [
        'halal:assalamu-alayka-ar',
        'halal:muhammad-vocal',
        'halal:mawlaya-ar',
        'halal:tala-al-badru',
      ],
      accentHex: 0xFFD4AF37,
      secondaryHex: 0xFF422006,
      followUps: [
        'Surah Al-Kahf by Yasser Al-Dosari',
        'Vocal Salawat nasheeds',
        'Sudais Makkah recitations',
      ],
    ),
    _MoodProfile(
      id: 'wedding',
      label: 'Halal Celebration',
      keywords: [
        'wedding',
        'nikah',
        'eid',
        'party',
        'celebrate',
        'celebration',
        'mariage',
        'fete',
      ],
      headline: 'Halal Joy & Nikah Vibes',
      spiritualNote:
          'Instrument-free vocal & duff nasheeds bringing barakah and joy to weddings, Eid, and family celebrations.',
      surahPicks: [
        ('mishary-alafasy', 1),
        ('yasser-dosari', 55),
      ],
      nasheedIds: [
        'halal:wedding-muqit',
        'halal:mashallah-vocal',
        'halal:tala-al-badru',
        'halal:assalamu-alayka-ar',
        'halal:paradise-vocal',
      ],
      accentHex: 0xFFEAB308,
      secondaryHex: 0xFF713F12,
      followUps: [
        'Halal Music only (no Quran)',
        'Arabic vocal classics',
        'Maher Zain vocal-only hits',
      ],
    ),
  ];

  /// Recommends a personalized playlist from any user prompt or mood chip.
  AiRecommendationResult recommend({
    required String prompt,
    required List<SurahInfo> surahs,
  }) {
    final normalized = prompt.trim().toLowerCase();

    final wantsQuranOnly = normalized.contains('quran only') ||
        (normalized.contains('quran') &&
            !normalized.contains('halal') &&
            !normalized.contains('nasheed') &&
            !normalized.contains('music'));
    final wantsHalalOnly = normalized.contains('halal') ||
        normalized.contains('nasheed') ||
        normalized.contains('music') ||
        normalized.contains('song') ||
        normalized.contains('vocal');

    // Check if the user specifically asked for a reciter by name.
    final matchedReciter = _matchReciter(normalized);
    final matchedProfile = _matchProfile(normalized);

    final tracks = <AudioTrack>[];

    if (matchedReciter != null && !wantsHalalOnly) {
      final preferredNums = matchedProfile.surahPicks.map((p) => p.$2).toList();
      final fallbackNums = [1, 18, 36, 55, 67, 93, 94];
      final chosenNums = {...preferredNums, ...fallbackNums}.take(6);
      for (final num in chosenNums) {
        final surah = _findSurah(surahs, num);
        if (surah != null) {
          tracks.add(_buildQuranTrack(matchedReciter, surah));
        }
      }
      if (!wantsQuranOnly) {
        for (final id in matchedProfile.nasheedIds.take(2)) {
          tracks.add(_findNasheed(id));
        }
      }

      return AiRecommendationResult(
        query: prompt,
        headline: '${matchedReciter.name} • ${matchedProfile.label}',
        spiritualNote:
            'Curated around ${matchedReciter.name}\'s recitation (${matchedReciter.tagline}). ${matchedProfile.spiritualNote}',
        moodLabel: matchedProfile.label,
        playlist: AudioPlaylist(
          id: 'ai-${matchedReciter.id}-${matchedProfile.id}',
          title: 'Noor AI: ${matchedReciter.name}',
          subtitle: matchedProfile.headline,
          description: matchedProfile.spiritualNote,
          kind: AudioKind.quran,
          accentHex: matchedReciter.accentHex,
          secondaryHex: matchedProfile.secondaryHex,
          badge: 'AI CURATED MIX',
          imageAsset:
              matchedReciter.imageAsset ?? 'assets/images/quran_cover.jpg',
          tracks: tracks,
          isAiGenerated: true,
        ),
        followUpChips: matchedProfile.followUps,
      );
    }

    if (!wantsHalalOnly) {
      for (final pick in matchedProfile.surahPicks) {
        final reciter = QuranCatalog.famousReciters.firstWhere(
          (r) => r.id == pick.$1,
          orElse: () => QuranCatalog.famousReciters.first,
        );
        final surah = _findSurah(surahs, pick.$2);
        if (surah != null) {
          tracks.add(_buildQuranTrack(reciter, surah));
        }
      }
    }

    if (!wantsQuranOnly) {
      for (final id in matchedProfile.nasheedIds) {
        tracks.add(_findNasheed(id));
      }
    }

    // Ensure non-empty queue even on narrow queries.
    if (tracks.isEmpty) {
      final fatiha = _findSurah(surahs, 1);
      if (fatiha != null) {
        tracks.add(_buildQuranTrack(QuranCatalog.famousReciters.first, fatiha));
      }
      tracks.add(HalalMusicCatalog.tracks.first);
    }

    final playlistKind =
        wantsHalalOnly ? AudioKind.halalMusic : AudioKind.quran;

    return AiRecommendationResult(
      query: prompt,
      headline: matchedProfile.headline,
      spiritualNote: matchedProfile.spiritualNote,
      moodLabel: matchedProfile.label,
      playlist: AudioPlaylist(
        id: 'ai-${matchedProfile.id}-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Noor AI: ${matchedProfile.headline}',
        subtitle: wantsHalalOnly
            ? 'Vocal-only Halal Nasheed Mix'
            : wantsQuranOnly
                ? 'Curated Quran Mix'
                : 'Quran + Halal Nasheed Blend',
        description: matchedProfile.spiritualNote,
        kind: playlistKind,
        accentHex: matchedProfile.accentHex,
        secondaryHex: matchedProfile.secondaryHex,
        badge: 'NOOR AI MIX',
        imageAsset: wantsHalalOnly
            ? 'assets/images/halal_music_cover.jpg'
            : 'assets/images/nasheed_peace.jpg',
        tracks: tracks,
        isAiGenerated: true,
      ),
      followUpChips: matchedProfile.followUps,
    );
  }

  Reciter? _matchReciter(String normalized) {
    final hints = <String, String>{
      'yasser': 'yasser-dosari',
      'dosari': 'yasser-dosari',
      'dossari': 'yasser-dosari',
      'alafasy': 'mishary-alafasy',
      'mishary': 'mishary-alafasy',
      'afasy': 'mishary-alafasy',
      'sudais': 'abdulrahman-sudais',
      'maher': 'maher-muaiqly',
      'muaiqly': 'maher-muaiqly',
      'ghamdi': 'saad-ghamdi',
      'saad': 'saad-ghamdi',
      'salmi': 'mansour-salimi',
      'mansour': 'mansour-salimi',
      'qatami': 'nasser-qatami',
      'husary': 'mahmoud-husary',
      'hussary': 'mahmoud-husary',
      'basit': 'abdulbasit-abdulsamad',
      'shuraim': 'saud-shuraim',
    };
    for (final entry in hints.entries) {
      if (normalized.contains(entry.key)) {
        return QuranCatalog.famousReciters.firstWhere(
          (r) => r.id == entry.value,
          orElse: () => QuranCatalog.famousReciters.first,
        );
      }
    }
    return null;
  }

  _MoodProfile _matchProfile(String normalized) {
    if (normalized.isEmpty) return _profiles[1]; // Peace / Sakina default
    var bestProfile = _profiles[1];
    var bestScore = 0;
    for (final profile in _profiles) {
      var score = 0;
      for (final kw in profile.keywords) {
        if (normalized.contains(kw)) score++;
      }
      if (score > bestScore) {
        bestScore = score;
        bestProfile = profile;
      }
    }
    return bestProfile;
  }

  SurahInfo? _findSurah(List<SurahInfo> surahs, int number) {
    for (final s in surahs) {
      if (s.number == number) return s;
    }
    return null;
  }

  AudioTrack _buildQuranTrack(Reciter reciter, SurahInfo surah) {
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

  AudioTrack _findNasheed(String id) {
    return HalalMusicCatalog.tracks.firstWhere(
      (t) => t.id == id,
      orElse: () => HalalMusicCatalog.tracks.first,
    );
  }
}
