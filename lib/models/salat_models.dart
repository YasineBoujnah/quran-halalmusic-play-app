/// The 5 daily obligatory Islamic prayers (Salat).
enum SalatPrayer {
  fajr(id: 'fajr', nameEn: 'Fajr', nameAr: 'الفجر'),
  dhuhr(id: 'dhuhr', nameEn: 'Dhuhr', nameAr: 'الظهر'),
  asr(id: 'asr', nameEn: 'Asr', nameAr: 'العصر'),
  maghrib(id: 'maghrib', nameEn: 'Maghrib', nameAr: 'المغرب'),
  isha(id: 'isha', nameEn: 'Isha', nameAr: 'العشاء');

  const SalatPrayer({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  final String id;
  final String nameEn;
  final String nameAr;
}

/// Supported prayer time calculation conventions matching Aladhan API IDs.
enum SalatCalculationMethod {
  mwl(id: 3, label: 'Muslim World League (MWL)', fajrAngle: 18.0, ishaAngle: 17.0),
  tunisia(id: 18, label: 'Tunisia (Ministry of Religious Affairs)', fajrAngle: 18.0, ishaAngle: 18.0),
  makkah(id: 4, label: 'Umm Al-Qura (Makkah)', fajrAngle: 18.5, ishaOffsetMinutes: 90),
  egypt(id: 5, label: 'Egyptian General Authority', fajrAngle: 19.5, ishaAngle: 17.5),
  morocco(id: 21, label: 'Morocco', fajrAngle: 19.0, ishaAngle: 17.0),
  algeria(id: 19, label: 'Algeria', fajrAngle: 18.0, ishaAngle: 17.0),
  france(id: 12, label: 'UOIF (France)', fajrAngle: 12.0, ishaAngle: 12.0),
  isna(id: 2, label: 'ISNA (North America)', fajrAngle: 15.0, ishaAngle: 15.0),
  turkey(id: 13, label: 'Diyanet (Turkey)', fajrAngle: 18.0, ishaAngle: 17.0);

  const SalatCalculationMethod({
    required this.id,
    required this.label,
    required this.fajrAngle,
    this.ishaAngle,
    this.ishaOffsetMinutes,
  });

  final int id;
  final String label;
  final double fajrAngle;
  final double? ishaAngle;
  final int? ishaOffsetMinutes;

  static SalatCalculationMethod fromId(int id) => values.firstWhere(
    (m) => m.id == id,
    orElse: () => SalatCalculationMethod.mwl,
  );
}

/// City coordinates and metadata used for prayer time calculation & API lookup.
class SalatCity {
  const SalatCity({
    required this.id,
    required this.name,
    required this.country,
    required this.latitude,
    required this.longitude,
    this.arabicName = '',
    this.defaultMethod = SalatCalculationMethod.mwl,
  });

  final String id;
  final String name;
  final String country;
  final double latitude;
  final double longitude;
  final String arabicName;
  final SalatCalculationMethod defaultMethod;

  String get displayLabel => '$name, $country';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'country': country,
    'latitude': latitude,
    'longitude': longitude,
    'arabicName': arabicName,
    'defaultMethodId': defaultMethod.id,
  };

  factory SalatCity.fromJson(Map<String, dynamic> json) => SalatCity(
    id: (json['id'] as String?) ?? 'custom',
    name: (json['name'] as String?) ?? 'Tunis',
    country: (json['country'] as String?) ?? 'Tunisia',
    latitude: (json['latitude'] as num?)?.toDouble() ?? 36.8065,
    longitude: (json['longitude'] as num?)?.toDouble() ?? 10.1815,
    arabicName: (json['arabicName'] as String?) ?? '',
    defaultMethod: SalatCalculationMethod.fromId(
      (json['defaultMethodId'] as int?) ?? SalatCalculationMethod.mwl.id,
    ),
  );
}

/// Supported Muezzin voices for native Adhan alarms with offline caching.
enum AdhanMuezzin {
  makkah(
    id: 'makkah',
    nameEn: 'Makkah (Al-Haram)',
    nameAr: 'أذان مكة المكرمة',
    subtitleEn: 'Masjid Al-Haram • Classic',
    subtitleAr: 'المسجد الحرام • كلاسيكي',
    audioUrl: 'https://www.islamcan.com/audio/adhan/azan1.mp3',
    fileName: 'adhan_makkah.mp3',
  ),
  madinah(
    id: 'madinah',
    nameEn: 'Madinah (Al-Nabawi)',
    nameAr: 'أذان المدينة المنورة',
    subtitleEn: 'Al-Masjid an-Nabawi',
    subtitleAr: 'المسجد النبوي الشريف',
    audioUrl: 'https://www.islamcan.com/audio/adhan/azan2.mp3',
    fileName: 'adhan_madinah.mp3',
  ),
  alAqsa(
    id: 'al_aqsa',
    nameEn: 'Al-Aqsa (Jerusalem)',
    nameAr: 'أذان المسجد الأقصى',
    subtitleEn: 'Al-Quds • Serene Call',
    subtitleAr: 'القدس الشريف • نداء خاشع',
    audioUrl: 'https://www.islamcan.com/audio/adhan/azan3.mp3',
    fileName: 'adhan_alaqsa.mp3',
  ),
  mishary(
    id: 'mishary',
    nameEn: 'Mishary Alafasy',
    nameAr: 'مشاري راشد العفاسي',
    subtitleEn: 'Kuwait • Melodic',
    subtitleAr: 'الكويت • صوت عذب',
    audioUrl: 'https://cdn.aladhan.com/audio/adhans/a9.mp3',
    fileName: 'adhan_mishary.mp3',
  );

  const AdhanMuezzin({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.subtitleEn,
    required this.subtitleAr,
    required this.audioUrl,
    required this.fileName,
  });

  /// Dedicated softer Fajr Adhan stream & offline filename.
  static const String fajrSoftAudioUrl =
      'https://www.islamcan.com/audio/adhan/azan15.mp3';
  static const String fajrSoftFileName = 'adhan_fajr_soft.mp3';

  final String id;
  final String nameEn;
  final String nameAr;
  final String subtitleEn;
  final String subtitleAr;
  final String audioUrl;
  final String fileName;

  static AdhanMuezzin fromId(String? id) {
    if (id == null || id.isEmpty) return AdhanMuezzin.makkah;
    return values.firstWhere(
      (m) => m.id == id,
      orElse: () => AdhanMuezzin.makkah,
    );
  }
}

/// Per-prayer alarm entry passed to the UI and native Android AlarmManager.
class SalatScheduleEntry {
  const SalatScheduleEntry({
    required this.prayer,
    required this.prayerTime,
    required this.enabled,
    required this.minutesBefore,
  });

  final SalatPrayer prayer;
  final DateTime prayerTime;
  final bool enabled;
  final int minutesBefore;

  DateTime get triggerTime =>
      prayerTime.subtract(Duration(minutes: minutesBefore));

  String get formattedPrayerTime {
    final h = prayerTime.hour.toString().padLeft(2, '0');
    final m = prayerTime.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get offsetLabel =>
      minutesBefore <= 0 ? 'At Adhan' : '${minutesBefore}m before';

  Map<String, dynamic> toAlarmJson({
    required String cityName,
    required bool playAdhan,
    String language = 'en',
    AdhanMuezzin muezzin = AdhanMuezzin.makkah,
    bool softFajrAdhan = true,
  }) {
    final isArabic = language == 'ar';
    final useSoftFajr = prayer == SalatPrayer.fajr && softFajrAdhan;
    final title = isArabic
        ? (minutesBefore <= 0
              ? 'أذان ${prayer.nameAr} • ${prayer.nameEn}'
              : 'تذكير ${prayer.nameAr} بعد $minutesBefore د')
        : (minutesBefore <= 0
              ? '${prayer.nameEn} • ${prayer.nameAr}'
              : '${prayer.nameEn} in $minutesBefore min • ${prayer.nameAr}');
    final body = isArabic
        ? (minutesBefore <= 0
              ? 'حيّ على الصلاة — حان وقت ${prayer.nameAr} في $cityName ($formattedPrayerTime)'
              : 'صلاة ${prayer.nameAr} الساعة $formattedPrayerTime في $cityName')
        : (minutesBefore <= 0
              ? 'حيّ على الصلاة — Time for ${prayer.nameEn} in $cityName ($formattedPrayerTime)'
              : '${prayer.nameEn} at $formattedPrayerTime in $cityName');
    return {
      'id': 4100 + prayer.index,
      'prayerId': prayer.id,
      'prayerNameEn': prayer.nameEn,
      'prayerNameAr': prayer.nameAr,
      'formattedTime': formattedPrayerTime,
      'cityName': cityName,
      'language': isArabic ? 'ar' : 'en',
      'triggerAtMillis': triggerTime.millisecondsSinceEpoch,
      'title': title,
      'body': body,
      'playAdhan': playAdhan,
      'isPreAlert': minutesBefore > 0,
      'muezzinId': muezzin.id,
      'adhanUrl': useSoftFajr
          ? AdhanMuezzin.fajrSoftAudioUrl
          : muezzin.audioUrl,
      'adhanFile': useSoftFajr
          ? AdhanMuezzin.fajrSoftFileName
          : muezzin.fileName,
      'softVolume': useSoftFajr,
    };
  }
}
