/// Standard 30-Juz Mushaf mapping (Surah ranges per Juz) used to compute
/// automatic Juz completion progress from completed Surahs (1..114).
class QuranJuzInfo {
  const QuranJuzInfo({
    required this.juzNumber,
    required this.startSurah,
    required this.endSurah,
    required this.nameEn,
    required this.nameAr,
  });

  final int juzNumber;
  final int startSurah;
  final int endSurah;
  final String nameEn;
  final String nameAr;

  List<int> get surahNumbers => [
    for (var s = startSurah; s <= endSurah; s++) s,
  ];
}

class QuranJuzCatalog {
  QuranJuzCatalog._();

  /// Total verses in the Holy Quran (6,236) -> ~104 verses per Hizb (60 Hizbs).
  static const int totalSurahs = 114;
  static const int totalJuz = 30;
  static const int totalHizbs = 60;
  static const int approxVersesPerHizb = 104;
  static const int approxSecondsPerHizb = 600; // ~10 min calm recitation per Hizb

  /// The 30 Juz divisions of the Quran with their primary Surah spans.
  static const List<QuranJuzInfo> allJuz = [
    QuranJuzInfo(juzNumber: 1, startSurah: 1, endSurah: 2, nameEn: 'Alif-Lam-Meem', nameAr: 'الم'),
    QuranJuzInfo(juzNumber: 2, startSurah: 2, endSurah: 2, nameEn: 'Sayaqool', nameAr: 'سيقول'),
    QuranJuzInfo(juzNumber: 3, startSurah: 2, endSurah: 3, nameEn: 'Tilkal Rusul', nameAr: 'تلك الرسل'),
    QuranJuzInfo(juzNumber: 4, startSurah: 3, endSurah: 4, nameEn: 'Lan Tana Loo', nameAr: 'لن تنالوا'),
    QuranJuzInfo(juzNumber: 5, startSurah: 4, endSurah: 4, nameEn: 'Wal Mohsanat', nameAr: 'والمحصنات'),
    QuranJuzInfo(juzNumber: 6, startSurah: 4, endSurah: 5, nameEn: 'La Yuhibbullah', nameAr: 'لا يحب الله'),
    QuranJuzInfo(juzNumber: 7, startSurah: 5, endSurah: 6, nameEn: 'Wa Iza Samiu', nameAr: 'وإذا سمعوا'),
    QuranJuzInfo(juzNumber: 8, startSurah: 6, endSurah: 7, nameEn: 'Wa Lau Annana', nameAr: 'ولو أننا'),
    QuranJuzInfo(juzNumber: 9, startSurah: 7, endSurah: 8, nameEn: 'Qalal Malao', nameAr: 'قال الملأ'),
    QuranJuzInfo(juzNumber: 10, startSurah: 8, endSurah: 9, nameEn: 'Wa A\'lamu', nameAr: 'واعلموا'),
    QuranJuzInfo(juzNumber: 11, startSurah: 9, endSurah: 11, nameEn: 'Yatazeroon', nameAr: 'يعتذرون'),
    QuranJuzInfo(juzNumber: 12, startSurah: 11, endSurah: 12, nameEn: 'Wa Mamin Da\'abat', nameAr: 'وما من دابة'),
    QuranJuzInfo(juzNumber: 13, startSurah: 12, endSurah: 14, nameEn: 'Wa Ma Ubrioo', nameAr: 'وما أبرئ'),
    QuranJuzInfo(juzNumber: 14, startSurah: 15, endSurah: 16, nameEn: 'Rubama', nameAr: 'ربما'),
    QuranJuzInfo(juzNumber: 15, startSurah: 17, endSurah: 18, nameEn: 'Subhanallazi', nameAr: 'سبحان الذي'),
    QuranJuzInfo(juzNumber: 16, startSurah: 18, endSurah: 20, nameEn: 'Qal Alam', nameAr: 'قال ألم'),
    QuranJuzInfo(juzNumber: 17, startSurah: 21, endSurah: 22, nameEn: 'Aqtarabo', nameAr: 'اقترب'),
    QuranJuzInfo(juzNumber: 18, startSurah: 23, endSurah: 25, nameEn: 'Qadd Aflaha', nameAr: 'قد أفلح'),
    QuranJuzInfo(juzNumber: 19, startSurah: 25, endSurah: 27, nameEn: 'Wa Qalallazina', nameAr: 'وقال الذين'),
    QuranJuzInfo(juzNumber: 20, startSurah: 27, endSurah: 29, nameEn: 'A\'man Khalaq', nameAr: 'أمن خلق'),
    QuranJuzInfo(juzNumber: 21, startSurah: 29, endSurah: 33, nameEn: 'Utlu Ma Oohi', nameAr: 'اتل ما أوحي'),
    QuranJuzInfo(juzNumber: 22, startSurah: 33, endSurah: 36, nameEn: 'Wa Manyaqnut', nameAr: 'ومن يقنت'),
    QuranJuzInfo(juzNumber: 23, startSurah: 36, endSurah: 39, nameEn: 'Wa Mali', nameAr: 'وما لي'),
    QuranJuzInfo(juzNumber: 24, startSurah: 39, endSurah: 41, nameEn: 'Faman Azlam', nameAr: 'فمن أظلم'),
    QuranJuzInfo(juzNumber: 25, startSurah: 41, endSurah: 45, nameEn: 'Elahe Yuruddo', nameAr: 'إليه يرد'),
    QuranJuzInfo(juzNumber: 26, startSurah: 46, endSurah: 51, nameEn: 'Ha\'a Meem', nameAr: 'حم'),
    QuranJuzInfo(juzNumber: 27, startSurah: 51, endSurah: 57, nameEn: 'Qala Fama Khatbukum', nameAr: 'قال فما خطبكم'),
    QuranJuzInfo(juzNumber: 28, startSurah: 58, endSurah: 66, nameEn: 'Qadd Sami Allah', nameAr: 'قد سمع الله'),
    QuranJuzInfo(juzNumber: 29, startSurah: 67, endSurah: 77, nameEn: 'Tabarakallazi', nameAr: 'تبارك الذي'),
    QuranJuzInfo(juzNumber: 30, startSurah: 78, endSurah: 114, nameEn: 'Amma Yatasa\'aloon', nameAr: 'عم يتساءلون'),
  ];

  /// Returns true when every Surah belonging to [juz] is in [completedSurahs].
  static bool isJuzCompleted(QuranJuzInfo juz, Set<int> completedSurahs) {
    for (var s = juz.startSurah; s <= juz.endSurah; s++) {
      if (!completedSurahs.contains(s)) return false;
    }
    return true;
  }

  /// Fraction (0.0..1.0) of a Juz completed based on [completedSurahs].
  static double juzProgress(QuranJuzInfo juz, Set<int> completedSurahs) {
    final total = juz.endSurah - juz.startSurah + 1;
    if (total <= 0) return 0.0;
    var done = 0;
    for (var s = juz.startSurah; s <= juz.endSurah; s++) {
      if (completedSurahs.contains(s)) done++;
    }
    return (done / total).clamp(0.0, 1.0);
  }

  /// Counts how many of the 30 Juz are fully completed.
  static int completedJuzCount(Set<int> completedSurahs) {
    var count = 0;
    for (final juz in allJuz) {
      if (isJuzCompleted(juz, completedSurahs)) count++;
    }
    return count;
  }

  /// Extracts a Surah number (1..114) from a Sakinah Quran track ID like `quran-yasser-dosari-036`.
  static int? parseSurahNumberFromTrackId(String trackId) {
    if (!trackId.startsWith('quran-')) return null;
    final lastDash = trackId.lastIndexOf('-');
    if (lastDash == -1 || lastDash + 1 >= trackId.length) return null;
    final parsed = int.tryParse(trackId.substring(lastDash + 1));
    if (parsed == null || parsed < 1 || parsed > 114) return null;
    return parsed;
  }
}
