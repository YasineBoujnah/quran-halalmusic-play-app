import '../models/audio_models.dart';

/// Verified Vocal-Only & Duff Halal Nasheeds (zero string/wind instrumentation).
class HalalMusicCatalog {
  HalalMusicCatalog._();

  static const String _maherBase =
      'https://archive.org/download/Maher_Zain_-_Forgive_Me_-_Vocal_Only_Version_2012_-_lagubebass.blogspot.com/';

  static const List<AudioTrack> tracks = [
    AudioTrack(
      id: 'halal:assalamu-alayka-ar',
      title: 'Assalamu Alayka (Arabic Vocal)',
      subtitle: 'Vocal-Only Nasheed • Peace upon the Prophet ﷺ',
      arabicTitle: 'السلام عليك يا رسول الله',
      artist: 'Maher Zain',
      kind: AudioKind.halalMusic,
      streamUrl:
          '${_maherBase}16%20Assalamu%20Alayka%20(%20Arabic%20Version%20_%20Bonus%20Track%20).mp3',
      accentHex: 0xFF10B981,
      durationSeconds: 199,
      moodTags: ['peace', 'love', 'salawat', 'morning', 'happy', 'friday'],
    ),
    AudioTrack(
      id: 'halal:mawlaya-ar',
      title: 'Mawlaya (Arabic Vocal)',
      subtitle: 'Vocal-Only Nasheed • Salawat & Serenity',
      arabicTitle: 'مولاي صل وسلم دائماً أبداً',
      artist: 'Maher Zain',
      kind: AudioKind.halalMusic,
      streamUrl:
          '${_maherBase}15%20Mawlaya%20(%20Arabic%20Version%20_%20Bonus%20Track%20).mp3',
      accentHex: 0xFFD4AF37,
      durationSeconds: 263,
      moodTags: ['calm', 'sleep', 'salawat', 'peace', 'ramadan', 'night'],
    ),
    AudioTrack(
      id: 'halal:hal-laka-serrun',
      title: 'Hal Laka Serrun (Secret With Allah)',
      subtitle: 'Vocal-Only Duet • Deep Spiritual Reflection',
      arabicTitle: 'هل لك سر عند الله',
      artist: 'Mohamad Kendo & Mishary Alafasy',
      kind: AudioKind.halalMusic,
      streamUrl:
          'https://archive.org/download/hal-laka-serrun/Hal%20Laka%20Serrun%20-%20Mohamad%20Kendo%20(feat.%20Mishary%20Alafasy).mp3',
      accentHex: 0xFF0D9488,
      durationSeconds: 75,
      moodTags: ['reflection', 'ramadan', 'night', 'emotional', 'calm'],
    ),
    AudioTrack(
      id: 'halal:tala-al-badru',
      title: 'Tala Al Badru Alayna',
      subtitle: 'Classic Madinan Nasheed • Vocal & Duff',
      arabicTitle: 'طلع البدر علينا',
      artist: 'Mishary Rashid Alafasy',
      kind: AudioKind.halalMusic,
      streamUrl:
          'https://archive.org/download/MisharyBinRashidAlAfasy-TalaAlBadru/MisharyBinRashidAlAfasy-TalaAlBadru.mp3',
      accentHex: 0xFF059669,
      durationSeconds: 445,
      moodTags: ['joy', 'celebration', 'wedding', 'friday', 'morning', 'classic'],
    ),
    AudioTrack(
      id: 'halal:agheebo',
      title: 'Agheebo (Arabic Vocal)',
      subtitle: 'Serene Acapella Nasheed',
      arabicTitle: 'أغيب وذو اللطائف لا يغيب',
      artist: 'Mishary Rashid Alafasy',
      kind: AudioKind.halalMusic,
      streamUrl:
          'https://archive.org/download/BeautifullArabicNasheedagheeboByMisharyAlafasyByMuminBih/BeautifullArabicNasheedagheeboByMisharyAlafasy.mp3',
      accentHex: 0xFF14B8A6,
      durationSeconds: 388,
      moodTags: ['sleep', 'calm', 'anxiety', 'stress', 'heartbreak', 'night'],
    ),
    AudioTrack(
      id: 'halal:ya-rajai',
      title: 'Ya Rajai (O My Hope)',
      subtitle: 'Classic Duff & Vocal Nasheed',
      arabicTitle: 'يا رجائي',
      artist: 'Mishary Al-Aradah',
      kind: AudioKind.halalMusic,
      streamUrl:
          'https://archive.org/download/ya-rajai-nasheed-single/Ya%20Rajai%203.mp3',
      accentHex: 0xFFB45309,
      durationSeconds: 314,
      moodTags: ['hope', 'stress', 'sad', 'emotional', 'focus', 'patience'],
    ),
    AudioTrack(
      id: 'halal:farshy-attorab',
      title: 'Farshy Al-Turab',
      subtitle: 'Reflective Classic Vocal Nasheed',
      arabicTitle: 'فرشي التراب',
      artist: 'Mishary Al-Aradah',
      kind: AudioKind.halalMusic,
      streamUrl:
          'https://archive.org/download/04FarshyAttorab/04FarshyAttorab.mp3',
      accentHex: 0xFF334155,
      durationSeconds: 462,
      moodTags: ['reflection', 'emotional', 'night', 'repentance', 'istighfar'],
    ),
    AudioTrack(
      id: 'halal:sejadt',
      title: 'Sajadtu (I Prostrated)',
      subtitle: 'Vocal & Duff • Humility in Sujood',
      arabicTitle: 'سجدت',
      artist: 'Ahmed Bukhatir',
      kind: AudioKind.halalMusic,
      streamUrl: 'https://archive.org/download/sejadto-besmak/Sejadt.mp3',
      accentHex: 0xFF15803D,
      durationSeconds: 310,
      moodTags: ['prayer', 'ramadan', 'gratitude', 'calm', 'peace'],
    ),
    AudioTrack(
      id: 'halal:wedding-muqit',
      title: 'Wedding Nasheed (Halal Joy)',
      subtitle: 'Uplifting Vocal-Only Celebration Track',
      arabicTitle: 'نشيد الفرح',
      artist: 'Muhammad Al-Muqit',
      kind: AudioKind.halalMusic,
      streamUrl:
          'https://archive.org/download/wedding-nasheed-muhammad-al-muqit-english-lyrics/Wedding%20Nasheed%20_%20Muhammad%20Al%20Muqit%20(English%20Lyrics).mp3',
      accentHex: 0xFFD97706,
      durationSeconds: 164,
      moodTags: ['wedding', 'happy', 'joy', 'celebration', 'family'],
    ),
    AudioTrack(
      id: 'halal:paradise-vocal',
      title: 'Paradise (Vocal Only)',
      subtitle: 'Uplifting English Vocal Nasheed',
      artist: 'Maher Zain',
      kind: AudioKind.halalMusic,
      streamUrl: '${_maherBase}08%20Paradise.mp3',
      accentHex: 0xFF10B981,
      durationSeconds: 239,
      moodTags: ['hope', 'happy', 'morning', 'motivation', 'gratitude'],
    ),
    AudioTrack(
      id: 'halal:forgive-me-vocal',
      title: 'Forgive Me (Vocal Only)',
      subtitle: 'Istighfar & Repentance • Vocal Only',
      artist: 'Maher Zain',
      kind: AudioKind.halalMusic,
      streamUrl: '${_maherBase}05%20Forgive%20Me.mp3',
      accentHex: 0xFF0F766E,
      durationSeconds: 212,
      moodTags: ['istighfar', 'repentance', 'anxiety', 'healing', 'sad'],
    ),
    AudioTrack(
      id: 'halal:radhitu-ar',
      title: 'Radhitu Billahi Rabba (Arabic Vocal)',
      subtitle: 'Contentment With Allah • Vocal Only',
      arabicTitle: 'رضيت بالله رباً',
      artist: 'Maher Zain',
      kind: AudioKind.halalMusic,
      streamUrl:
          '${_maherBase}17%20Radhitu%20Billahi%20Rabba%20(%20Arabic%20Version%20_%20Bonus%20Track%20).mp3',
      accentHex: 0xFF16A34A,
      durationSeconds: 249,
      moodTags: ['morning', 'gratitude', 'shukr', 'faith', 'peace', 'happy'],
    ),
    AudioTrack(
      id: 'halal:guide-me-vocal',
      title: 'Guide Me All The Way (Vocal Only)',
      subtitle: 'Dua & Motivation • Vocal Only',
      artist: 'Maher Zain',
      kind: AudioKind.halalMusic,
      streamUrl: '${_maherBase}14%20Guide%20Me%20All%20The%20Way.mp3',
      accentHex: 0xFF0284C7,
      durationSeconds: 269,
      moodTags: ['focus', 'study', 'guidance', 'stress', 'motivation'],
    ),
    AudioTrack(
      id: 'halal:muhammad-vocal',
      title: 'Muhammad (PBUH) (Vocal Only)',
      subtitle: 'Peace & Mercy • Vocal Only',
      artist: 'Maher Zain',
      kind: AudioKind.halalMusic,
      streamUrl: '${_maherBase}13%20Muhammad%20(PBUH).mp3',
      accentHex: 0xFFD4AF37,
      durationSeconds: 239,
      moodTags: ['friday', 'salawat', 'peace', 'love', 'calm'],
    ),
    AudioTrack(
      id: 'halal:mashallah-vocal',
      title: 'Mashallah (Vocal Only)',
      subtitle: 'Celebration & Joy • Vocal Only',
      artist: 'Maher Zain',
      kind: AudioKind.halalMusic,
      streamUrl: '${_maherBase}09%20Mashallah.mp3',
      accentHex: 0xFFEAB308,
      durationSeconds: 204,
      moodTags: ['wedding', 'happy', 'joy', 'celebration', 'gratitude'],
    ),
    AudioTrack(
      id: 'halal:asma-ul-husna',
      title: 'Asma Ul Husna (99 Names of Allah)',
      subtitle: 'Meditative Dhikr • Vocal Chant',
      arabicTitle: 'أسماء الله الحسنى',
      artist: 'Islamic Vocal Ensemble',
      kind: AudioKind.halalMusic,
      streamUrl:
          'https://archive.org/download/asma-ul-husna-64kbps-1/Asma%20ul%20husna%2064kbps~1.mp3',
      accentHex: 0xFF047857,
      durationSeconds: 187,
      moodTags: ['dhikr', 'sleep', 'focus', 'study', 'calm', 'anxiety'],
    ),
  ];

  static AudioTrack _byId(String id) =>
      tracks.firstWhere((t) => t.id == id, orElse: () => tracks.first);

  static List<AudioPlaylist> buildPlaylists() {
    return [
      AudioPlaylist(
        id: 'pl-halal-vocal-top',
        title: 'Pure Vocal Nasheeds',
        subtitle: 'Maher Zain Vocal-Only & Duff hits',
        description:
            'Uplifting instrument-free Islamic songs celebrating faith, gratitude, and love for the Prophet ﷺ.',
        kind: AudioKind.halalMusic,
        accentHex: 0xFF1DB954,
        secondaryHex: 0xFF064E3B,
        badge: 'VOCAL ONLY',
        tracks: [
          _byId('halal:assalamu-alayka-ar'),
          _byId('halal:radhitu-ar'),
          _byId('halal:paradise-vocal'),
          _byId('halal:muhammad-vocal'),
          _byId('halal:guide-me-vocal'),
          _byId('halal:forgive-me-vocal'),
        ],
      ),
      AudioPlaylist(
        id: 'pl-halal-arabic-classics',
        title: 'Peaceful Arabic Nasheeds',
        subtitle: 'Mishary Alafasy, Al-Aradah & Bukhatir',
        description:
            'Soothing Arabic acapella and duff nasheeds for late nights, reflection, and quiet commutes.',
        kind: AudioKind.halalMusic,
        accentHex: 0xFF0D9488,
        secondaryHex: 0xFF115E59,
        badge: 'ARABIC CLASSICS',
        tracks: [
          _byId('halal:hal-laka-serrun'),
          _byId('halal:agheebo'),
          _byId('halal:ya-rajai'),
          _byId('halal:sejadt'),
          _byId('halal:mawlaya-ar'),
          _byId('halal:farshy-attorab'),
        ],
      ),
      AudioPlaylist(
        id: 'pl-halal-joy-wedding',
        title: 'Halal Joy & Celebration',
        subtitle: 'Wedding & family nasheeds (Duff & Vocals)',
        description:
            'Bright, joyful halal tracks crafted for Eid mornings, Nikah celebrations, and family gatherings.',
        kind: AudioKind.halalMusic,
        accentHex: 0xFFD4AF37,
        secondaryHex: 0xFF713F12,
        badge: 'CELEBRATION',
        tracks: [
          _byId('halal:wedding-muqit'),
          _byId('halal:mashallah-vocal'),
          _byId('halal:tala-al-badru'),
          _byId('halal:assalamu-alayka-ar'),
          _byId('halal:radhitu-ar'),
        ],
      ),
      AudioPlaylist(
        id: 'pl-halal-dhikr-focus',
        title: 'Dhikr, Focus & Calm',
        subtitle: 'Asma Ul Husna & meditative vocals',
        description:
            'Gentle vocal dhikr and peaceful rhythms to steady your heart while studying, working, or resting.',
        kind: AudioKind.halalMusic,
        accentHex: 0xFF059669,
        secondaryHex: 0xFF022C22,
        badge: 'MINDFUL FOCUS',
        tracks: [
          _byId('halal:asma-ul-husna'),
          _byId('halal:mawlaya-ar'),
          _byId('halal:guide-me-vocal'),
          _byId('halal:agheebo'),
          _byId('halal:sejadt'),
        ],
      ),
    ];
  }
}
