/// Represents a single authentic Dhikr entry with transliteration and meaning.
class DhikrItem {
  const DhikrItem({
    required this.id,
    required this.category,
    required this.arabic,
    required this.transliteration,
    required this.translation,
    required this.source,
    required this.targetCount,
  });

  final String id;
  final AdhkarCategory category;
  final String arabic;
  final String transliteration;
  final String translation;
  final String source;
  final int targetCount;
}

/// Curated Adhkar category for daily remembrance.
enum AdhkarCategory {
  morning('morning', 'Morning', 'أذكار الصباح'),
  evening('evening', 'Evening', 'أذكار المساء'),
  sleep('sleep', 'Sleep & Salat', 'أذكار النوم والصلاة');

  const AdhkarCategory(this.id, this.titleEn, this.titleAr);

  final String id;
  final String titleEn;
  final String titleAr;
}

/// Curated phrase for the tactile Tasbih counter.
class TasbihPhrase {
  const TasbihPhrase({
    required this.id,
    required this.arabic,
    required this.transliteration,
    required this.meaningEn,
    required this.meaningAr,
  });

  final String id;
  final String arabic;
  final String transliteration;
  final String meaningEn;
  final String meaningAr;
}

/// Authentic curated Adhkar and Tasbih phrases.
class AdhkarCatalog {
  AdhkarCatalog._();

  static const List<DhikrItem> items = [
    // --- MORNING (أذكار الصباح) ---
    DhikrItem(
      id: 'm_ayat_kursi',
      category: AdhkarCategory.morning,
      arabic:
          'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
      transliteration:
          'Allahu la ilaha illa Huwal-Hayyul-Qayyum...',
      translation:
          'Allah — there is no deity except Him, the Ever-Living, the Sustainer of all existence. Neither drowsiness overtakes Him nor sleep...',
      source: 'Surah Al-Baqarah 2:255',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'm_ikhlas',
      category: AdhkarCategory.morning,
      arabic:
          'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ',
      transliteration:
          'Qul Huwa Allahu Ahad, Allahus-Samad, lam yalid wa lam yulad, wa lam yakun lahu kufuwan ahad.',
      translation:
          'Say, "He is Allah, [who is] One, Allah, the Eternal Refuge. He neither begets nor is born, nor is there to Him any equivalent."',
      source: 'Surah Al-Ikhlas (112)',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_falaq',
      category: AdhkarCategory.morning,
      arabic:
          'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِنْ شَرِّ مَا خَلَقَ ۝ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ',
      transliteration:
          'Qul a\'udhu bi-rabbil-falaq, min sharri ma khalaq...',
      translation:
          'Say, "I seek refuge in the Lord of daybreak from the evil of that which He created..."',
      source: 'Surah Al-Falaq (113)',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_nas',
      category: AdhkarCategory.morning,
      arabic:
          'قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ',
      transliteration:
          'Qul a\'udhu bi-rabbin-nas, malikin-nas, ilahin-nas...',
      translation:
          'Say, "I seek refuge in the Lord of mankind, the Sovereign of mankind, the God of mankind..."',
      source: 'Surah An-Nas (114)',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'm_asbahna',
      category: AdhkarCategory.morning,
      arabic:
          'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
      transliteration:
          'Asbahna wa asbahal-mulku lillah, wal-hamdu lillah, la ilaha illallahu wahdahu la sharika lah...',
      translation:
          'We have reached the morning and at this very time all sovereignty belongs to Allah, and all praise is for Allah.',
      source: 'Sahih Muslim',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'm_hasbiyallah',
      category: AdhkarCategory.morning,
      arabic:
          'حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ ۖ عَلَيْهِ تَوَكَّلْتُ ۖ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
      transliteration:
          'Hasbiyallahu la ilaha illa Huwa, \'alayhi tawakkaltu wa Huwa Rabbul-\'Arshil-\'Azim.',
      translation:
          'Allah is sufficient for me; there is no deity except Him. On Him I have relied, and He is the Lord of the Great Throne.',
      source: 'Surah At-Tawbah 9:129',
      targetCount: 7,
    ),
    DhikrItem(
      id: 'm_raditu',
      category: AdhkarCategory.morning,
      arabic:
          'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا',
      transliteration:
          'Raditu billahi Rabban, wa bil-Islami dinan, wa bi-Muhammadin (peace be upon him) Nabiyyan.',
      translation:
          'I am pleased with Allah as my Lord, with Islam as my religion, and with Muhammad (peace be upon him) as my Prophet.',
      source: 'Sunan Abi Dawud',
      targetCount: 3,
    ),

    // --- EVENING (أذكار المساء) ---
    DhikrItem(
      id: 'e_amsayna',
      category: AdhkarCategory.evening,
      arabic:
          'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
      transliteration:
          'Amsayna wa amsal-mulku lillah, wal-hamdu lillah, la ilaha illallahu wahdahu la sharika lah...',
      translation:
          'We have reached the evening and at this very time all sovereignty belongs to Allah, and all praise is for Allah.',
      source: 'Sahih Muslim',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'e_sayyid_istighfar',
      category: AdhkarCategory.evening,
      arabic:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
      transliteration:
          'Allahumma Anta Rabbi la ilaha illa Ant, khalaqtani wa ana \'abduk...',
      translation:
          'O Allah, You are my Lord, none has the right to be worshipped except You. You created me and I am Your servant... forgive me, for none forgives sins except You.',
      source: 'Sahih al-Bukhari',
      targetCount: 1,
    ),
    DhikrItem(
      id: 'e_bismillah_protection',
      category: AdhkarCategory.evening,
      arabic:
          'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
      transliteration:
          'Bismillahil-ladhi la yadurru ma\'asmihi shay\'un fil-ardi wa la fis-sama\'i wa Huwas-Sami\'ul-\'Alim.',
      translation:
          'In the Name of Allah, with whose Name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing.',
      source: 'Sunan at-Tirmidhi',
      targetCount: 3,
    ),
    DhikrItem(
      id: 'e_hasbiyallah',
      category: AdhkarCategory.evening,
      arabic:
          'حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ ۖ عَلَيْهِ تَوَكَّلْتُ ۖ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
      transliteration:
          'Hasbiyallahu la ilaha illa Huwa, \'alayhi tawakkaltu wa Huwa Rabbul-\'Arshil-\'Azim.',
      translation:
          'Allah is sufficient for me; there is no deity except Him. On Him I have relied, and He is the Lord of the Great Throne.',
      source: 'Surah At-Tawbah 9:129',
      targetCount: 7,
    ),
    DhikrItem(
      id: 'e_subhanallah_bihamdihi',
      category: AdhkarCategory.evening,
      arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      transliteration: 'SubhanAllahi wa bihamdihi.',
      translation: 'Glory be to Allah and praise be to Him.',
      source: 'Sahih Muslim',
      targetCount: 33,
    ),

    // --- SLEEP & AFTER SALAT (أذكار النوم والصلاة) ---
    DhikrItem(
      id: 's_bismika_allahumma',
      category: AdhkarCategory.sleep,
      arabic: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
      transliteration: 'Bismika Allahumma amutu wa ahya.',
      translation: 'In Your Name, O Allah, I die and I live.',
      source: 'Sahih al-Bukhari',
      targetCount: 1,
    ),
    DhikrItem(
      id: 's_istighfar_salat',
      category: AdhkarCategory.sleep,
      arabic:
          'أَسْتَغْفِرُ اللَّهَ (ثَلَاثًا) اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
      transliteration:
          'Astaghfirullah (3x). Allahumma Antas-Salam wa minkas-salam, tabarakta ya Dhal-Jalali wal-Ikram.',
      translation:
          'I seek the forgiveness of Allah (3x). O Allah, You are Peace and from You comes peace. Blessed are You, O Possessor of majesty and honor.',
      source: 'Sahih Muslim',
      targetCount: 1,
    ),
    DhikrItem(
      id: 's_tasbih_33',
      category: AdhkarCategory.sleep,
      arabic: 'سُبْحَانَ اللَّهِ',
      transliteration: 'SubhanAllah.',
      translation: 'Glory be to Allah.',
      source: 'Sahih Muslim (After Salat & Before Sleep)',
      targetCount: 33,
    ),
    DhikrItem(
      id: 's_tahmid_33',
      category: AdhkarCategory.sleep,
      arabic: 'الْحَمْدُ لِلَّهِ',
      transliteration: 'Alhamdulillah.',
      translation: 'All praise is due to Allah.',
      source: 'Sahih Muslim (After Salat & Before Sleep)',
      targetCount: 33,
    ),
    DhikrItem(
      id: 's_takbir_33',
      category: AdhkarCategory.sleep,
      arabic: 'اللَّهُ أَكْبَرُ',
      transliteration: 'Allahu Akbar.',
      translation: 'Allah is the Greatest.',
      source: 'Sahih Muslim (After Salat & Before Sleep)',
      targetCount: 33,
    ),
  ];

  static List<DhikrItem> forCategory(AdhkarCategory category) =>
      items.where((item) => item.category == category).toList(growable: false);

  static const List<TasbihPhrase> tasbihPhrases = [
    TasbihPhrase(
      id: 'subhanallah',
      arabic: 'سُبْحَانَ اللَّهِ',
      transliteration: 'SubhanAllah',
      meaningEn: 'Glory be to Allah',
      meaningAr: 'تنزيه الله عن كل نقص',
    ),
    TasbihPhrase(
      id: 'alhamdulillah',
      arabic: 'الْحَمْدُ لِلَّهِ',
      transliteration: 'Alhamdulillah',
      meaningEn: 'All praise is due to Allah',
      meaningAr: 'الثناء والشكر لله وحده',
    ),
    TasbihPhrase(
      id: 'allahuakbar',
      arabic: 'اللَّهُ أَكْبَرُ',
      transliteration: 'Allahu Akbar',
      meaningEn: 'Allah is the Greatest',
      meaningAr: 'الله أعظم من كل شيء',
    ),
    TasbihPhrase(
      id: 'astaghfirullah',
      arabic: 'أَسْتَغْفِرُ اللَّهَ',
      transliteration: 'Astaghfirullah',
      meaningEn: 'I seek Allah\'s forgiveness',
      meaningAr: 'طلب المغفرة من الله',
    ),
    TasbihPhrase(
      id: 'tahlil',
      arabic: 'لَا إِلَٰهَ إِلَّا اللَّهُ',
      transliteration: 'La ilaha illallah',
      meaningEn: 'There is no god worthy of worship except Allah',
      meaningAr: 'كلمة التوحيد الخالصة',
    ),
    TasbihPhrase(
      id: 'subhanallahi_wabihamdihi',
      arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      transliteration: 'SubhanAllahi wa bihamdihi',
      meaningEn: 'Glory be to Allah and praise be to Him',
      meaningAr: 'حبيبتان إلى الرحمن',
    ),
  ];
}
