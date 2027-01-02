import 'package:flutter/foundation.dart';

/// Immutable model representing a curated daily Quran verse for reflection and sharing.
@immutable
class DailyVerse {
  const DailyVerse({
    required this.surahNumber,
    required this.ayahNumber,
    required this.surahNameEn,
    required this.surahNameAr,
    required this.arabicText,
    required this.englishTranslation,
    required this.themeEn,
    required this.themeAr,
  });

  final int surahNumber;
  final String ayahNumber;
  final String surahNameEn;
  final String surahNameAr;
  final String arabicText;
  final String englishTranslation;
  final String themeEn;
  final String themeAr;

  String get referenceEn => 'Surah $surahNameEn ($surahNumber:$ayahNumber)';
  String get referenceAr => 'سورة $surahNameAr • $surahNumber:$ayahNumber';
}

/// Curated catalog of 20 authentic, inspiring Quran verses with deterministic
/// date-based rotation and cyclic offset navigation.
class DailyVersesCatalog {
  DailyVersesCatalog._();

  static const List<DailyVerse> verses = [
    DailyVerse(
      surahNumber: 94,
      ayahNumber: '5–6',
      surahNameEn: 'Ash-Sharh',
      surahNameAr: 'الشرح',
      arabicText: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا',
      englishTranslation:
          'For indeed, with hardship comes ease. Indeed, with hardship comes ease.',
      themeEn: 'Hope & Relief',
      themeAr: 'الأمل والفرج',
    ),
    DailyVerse(
      surahNumber: 13,
      ayahNumber: '28',
      surahNameEn: 'Ar-Ra\'d',
      surahNameAr: 'الرعد',
      arabicText: 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
      englishTranslation:
          'Unquestionably, by the remembrance of Allah hearts are assured.',
      themeEn: 'Peace & Dhikr',
      themeAr: 'السكينة والذكر',
    ),
    DailyVerse(
      surahNumber: 2,
      ayahNumber: '286',
      surahNameEn: 'Al-Baqarah',
      surahNameAr: 'البقرة',
      arabicText: 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
      englishTranslation:
          'Allah does not burden a soul beyond that it can bear.',
      themeEn: 'Mercy & Strength',
      themeAr: 'الرحمة والقوة',
    ),
    DailyVerse(
      surahNumber: 65,
      ayahNumber: '3',
      surahNameEn: 'At-Talaq',
      surahNameAr: 'الطلاق',
      arabicText: 'وَمَن يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ',
      englishTranslation:
          'And whoever relies upon Allah — then He is sufficient for him.',
      themeEn: 'Trust in Allah',
      themeAr: 'التوكل على الله',
    ),
    DailyVerse(
      surahNumber: 2,
      ayahNumber: '152',
      surahNameEn: 'Al-Baqarah',
      surahNameAr: 'البقرة',
      arabicText: 'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ',
      englishTranslation:
          'So remember Me; I will remember you. And be grateful to Me and do not deny Me.',
      themeEn: 'Gratitude',
      themeAr: 'الشكر والذكر',
    ),
    DailyVerse(
      surahNumber: 39,
      ayahNumber: '53',
      surahNameEn: 'Az-Zumar',
      surahNameAr: 'الزمر',
      arabicText: 'لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ ۚ إِنَّ اللَّهَ يَغْفِرُ الذُّنُوبَ جَمِيعًا',
      englishTranslation:
          'Do not despair of the mercy of Allah. Indeed, Allah forgives all sins.',
      themeEn: 'Forgiveness',
      themeAr: 'المغفرة والرجاء',
    ),
    DailyVerse(
      surahNumber: 3,
      ayahNumber: '139',
      surahNameEn: 'Aal-E-Imran',
      surahNameAr: 'آل عمران',
      arabicText: 'وَلَا تَهِنُوا وَلَا تَحْزَنُوا وَأَنتُمُ الْأَعْلَوْنَ إِن كُنتُم مُّؤْمِنِينَ',
      englishTranslation:
          'Do not weaken and do not grieve, and you will be superior if you are truly believers.',
      themeEn: 'Courage',
      themeAr: 'الثبات والعزيمة',
    ),
    DailyVerse(
      surahNumber: 93,
      ayahNumber: '3',
      surahNameEn: 'Ad-Duhaa',
      surahNameAr: 'الضحى',
      arabicText: 'مَا وَدَّعَكَ رَبُّكَ وَمَا قَلَىٰ',
      englishTranslation:
          'Your Lord has not taken leave of you, nor has He detested you.',
      themeEn: 'Comfort',
      themeAr: 'الطمأنينة',
    ),
    DailyVerse(
      surahNumber: 2,
      ayahNumber: '186',
      surahNameEn: 'Al-Baqarah',
      surahNameAr: 'البقرة',
      arabicText: 'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ',
      englishTranslation:
          'And when My servants ask you concerning Me — indeed I am near. I respond to the call of the supplicant when he calls upon Me.',
      themeEn: 'Dua & Nearness',
      themeAr: 'الدعاء والقرب',
    ),
    DailyVerse(
      surahNumber: 14,
      ayahNumber: '7',
      surahNameEn: 'Ibrahim',
      surahNameAr: 'إبراهيم',
      arabicText: 'لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
      englishTranslation:
          'If you are grateful, I will surely increase you in favor.',
      themeEn: 'Barakah',
      themeAr: 'البركة والزيادة',
    ),
    DailyVerse(
      surahNumber: 29,
      ayahNumber: '69',
      surahNameEn: 'Al-Ankabut',
      surahNameAr: 'العنكبوت',
      arabicText: 'وَالَّذِينَ جَاهَدُوا فِينَا لَنَهْدِيَنَّهُمْ سُبُلَنَا',
      englishTranslation:
          'And those who strive for Us — We will surely guide them to Our ways.',
      themeEn: 'Guidance',
      themeAr: 'الهداية والسعي',
    ),
    DailyVerse(
      surahNumber: 64,
      ayahNumber: '11',
      surahNameEn: 'At-Taghabun',
      surahNameAr: 'التغابن',
      arabicText: 'وَمَن يُؤْمِن بِاللَّهِ يَهْدِ قَلْبَهُ',
      englishTranslation:
          'And whoever believes in Allah — He will guide his heart.',
      themeEn: 'Heart Guidance',
      themeAr: 'هداية القلب',
    ),
    DailyVerse(
      surahNumber: 20,
      ayahNumber: '46',
      surahNameEn: 'Ta-Ha',
      surahNameAr: 'طه',
      arabicText: 'لَا تَخَافَا ۖ إِنَّنِي مَعَكُمَا أَسْمَعُ وَأَرَىٰ',
      englishTranslation:
          'Fear not. Indeed, I am with you both; I hear and I see.',
      themeEn: 'Reassurance',
      themeAr: 'الأمان والمعيّة',
    ),
    DailyVerse(
      surahNumber: 12,
      ayahNumber: '87',
      surahNameEn: 'Yusuf',
      surahNameAr: 'يوسف',
      arabicText: 'إِنَّهُ لَا يَيْأَسُ مِن رَّوْحِ اللَّهِ إِلَّا الْقَوْمُ الْكَافِرُونَ',
      englishTranslation:
          'Indeed, no one despairs of relief from Allah except the disbelieving people.',
      themeEn: 'Never Despair',
      themeAr: 'عدم اليأس',
    ),
    DailyVerse(
      surahNumber: 3,
      ayahNumber: '173',
      surahNameEn: 'Aal-E-Imran',
      surahNameAr: 'آل عمران',
      arabicText: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
      englishTranslation:
          'Sufficient for us is Allah, and He is the best Disposer of affairs.',
      themeEn: 'Reliance',
      themeAr: 'التوكل والثقة',
    ),
    DailyVerse(
      surahNumber: 55,
      ayahNumber: '13',
      surahNameEn: 'Ar-Rahman',
      surahNameAr: 'الرحمن',
      arabicText: 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
      englishTranslation:
          'So which of the favors of your Lord would you deny?',
      themeEn: 'Blessings',
      themeAr: 'النعم والشكر',
    ),
    DailyVerse(
      surahNumber: 16,
      ayahNumber: '97',
      surahNameEn: 'An-Nahl',
      surahNameAr: 'النحل',
      arabicText: 'مَنْ عَمِلَ صَالِحًا مِّن ذَكَرٍ أَوْ أُنثَىٰ وَهُوَ مُؤْمِنٌ فَلَنُحْيِيَنَّهُ حَيَاةً طَيِّبَةً',
      englishTranslation:
          'Whoever does righteousness, whether male or female, while being a believer — We will surely cause them to live a good life.',
      themeEn: 'A Good Life',
      themeAr: 'الحياة الطيبة',
    ),
    DailyVerse(
      surahNumber: 8,
      ayahNumber: '46',
      surahNameEn: 'Al-Anfal',
      surahNameAr: 'الأنفال',
      arabicText: 'وَاصْبِرُوا ۚ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ',
      englishTranslation:
          'And be patient. Indeed, Allah is with the patient.',
      themeEn: 'Patience',
      themeAr: 'الصبر واليقين',
    ),
    DailyVerse(
      surahNumber: 40,
      ayahNumber: '60',
      surahNameEn: 'Ghafir',
      surahNameAr: 'غافر',
      arabicText: 'ادْعُونِي أَسْتَجِبْ لَكُمْ',
      englishTranslation: 'Call upon Me; I will respond to you.',
      themeEn: 'Answered Prayer',
      themeAr: 'استجابة الدعاء',
    ),
    DailyVerse(
      surahNumber: 2,
      ayahNumber: '153',
      surahNameEn: 'Al-Baqarah',
      surahNameAr: 'البقرة',
      arabicText: 'إِنَّ اللَّهَ مَعَ الصَّابِرِينَ',
      englishTranslation: 'Indeed, Allah is with the patient.',
      themeEn: 'Steadfastness',
      themeAr: 'الصبر والثبات',
    ),
  ];

  static int _dayOfYear(DateTime date) {
    final start = DateTime(date.year, 1, 1);
    return date.difference(start).inDays;
  }

  /// Deterministically selects the daily verse for [date] using day-of-year.
  static DailyVerse verseForDate(DateTime date) => verseAtOffset(date, 0);

  /// Returns the verse shifted by [offset] days/steps relative to [date],
  /// wrapping smoothly in both positive and negative directions.
  static DailyVerse verseAtOffset(DateTime date, int offset) {
    final len = verses.length;
    final raw = _dayOfYear(date) + offset;
    final index = ((raw % len) + len) % len;
    return verses[index];
  }
}
