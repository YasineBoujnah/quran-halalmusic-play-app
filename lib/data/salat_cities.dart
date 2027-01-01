import '../models/salat_models.dart';

/// Curated list of popular cities worldwide with tuned default calculation methods.
class SalatCities {
  SalatCities._();

  static const SalatCity defaultCity = SalatCity(
    id: 'tunis-tn',
    name: 'Tunis',
    arabicName: 'تونس',
    country: 'Tunisia',
    latitude: 36.8065,
    longitude: 10.1815,
    defaultMethod: SalatCalculationMethod.tunisia,
  );

  static const List<SalatCity> popular = [
    defaultCity,
    SalatCity(
      id: 'sfax-tn',
      name: 'Sfax',
      arabicName: 'صفاقس',
      country: 'Tunisia',
      latitude: 34.7406,
      longitude: 10.7603,
      defaultMethod: SalatCalculationMethod.tunisia,
    ),
    SalatCity(
      id: 'sousse-tn',
      name: 'Sousse',
      arabicName: 'سوسة',
      country: 'Tunisia',
      latitude: 35.8256,
      longitude: 10.6369,
      defaultMethod: SalatCalculationMethod.tunisia,
    ),
    SalatCity(
      id: 'monastir-tn',
      name: 'Monastir',
      arabicName: 'المنستير',
      country: 'Tunisia',
      latitude: 35.7643,
      longitude: 10.8113,
      defaultMethod: SalatCalculationMethod.tunisia,
    ),
    SalatCity(
      id: 'bizerte-tn',
      name: 'Bizerte',
      arabicName: 'بنزرت',
      country: 'Tunisia',
      latitude: 37.2744,
      longitude: 9.8739,
      defaultMethod: SalatCalculationMethod.tunisia,
    ),
    SalatCity(
      id: 'kairouan-tn',
      name: 'Kairouan',
      arabicName: 'القيروان',
      country: 'Tunisia',
      latitude: 35.6781,
      longitude: 10.0963,
      defaultMethod: SalatCalculationMethod.tunisia,
    ),
    SalatCity(
      id: 'makkah-sa',
      name: 'Makkah',
      arabicName: 'مكة المكرمة',
      country: 'Saudi Arabia',
      latitude: 21.3891,
      longitude: 39.8579,
      defaultMethod: SalatCalculationMethod.makkah,
    ),
    SalatCity(
      id: 'madinah-sa',
      name: 'Madinah',
      arabicName: 'المدينة المنورة',
      country: 'Saudi Arabia',
      latitude: 24.5247,
      longitude: 39.5692,
      defaultMethod: SalatCalculationMethod.makkah,
    ),
    SalatCity(
      id: 'riyadh-sa',
      name: 'Riyadh',
      arabicName: 'الرياض',
      country: 'Saudi Arabia',
      latitude: 24.7136,
      longitude: 46.6753,
      defaultMethod: SalatCalculationMethod.makkah,
    ),
    SalatCity(
      id: 'cairo-eg',
      name: 'Cairo',
      arabicName: 'القاهرة',
      country: 'Egypt',
      latitude: 30.0444,
      longitude: 31.2357,
      defaultMethod: SalatCalculationMethod.egypt,
    ),
    SalatCity(
      id: 'casablanca-ma',
      name: 'Casablanca',
      arabicName: 'الدار البيضاء',
      country: 'Morocco',
      latitude: 33.5731,
      longitude: -7.5898,
      defaultMethod: SalatCalculationMethod.morocco,
    ),
    SalatCity(
      id: 'algiers-dz',
      name: 'Algiers',
      arabicName: 'الجزائر',
      country: 'Algeria',
      latitude: 36.7538,
      longitude: 3.0588,
      defaultMethod: SalatCalculationMethod.algeria,
    ),
    SalatCity(
      id: 'tripoli-ly',
      name: 'Tripoli',
      arabicName: 'طرابلس',
      country: 'Libya',
      latitude: 32.8872,
      longitude: 13.1913,
      defaultMethod: SalatCalculationMethod.egypt,
    ),
    SalatCity(
      id: 'istanbul-tr',
      name: 'Istanbul',
      arabicName: 'إسطنبول',
      country: 'Turkey',
      latitude: 41.0082,
      longitude: 28.9784,
      defaultMethod: SalatCalculationMethod.turkey,
    ),
    SalatCity(
      id: 'paris-fr',
      name: 'Paris',
      arabicName: 'باريس',
      country: 'France',
      latitude: 48.8566,
      longitude: 2.3522,
      defaultMethod: SalatCalculationMethod.france,
    ),
    SalatCity(
      id: 'london-gb',
      name: 'London',
      arabicName: 'لندن',
      country: 'United Kingdom',
      latitude: 51.5072,
      longitude: -0.1276,
      defaultMethod: SalatCalculationMethod.mwl,
    ),
    SalatCity(
      id: 'dubai-ae',
      name: 'Dubai',
      arabicName: 'دبي',
      country: 'UAE',
      latitude: 25.2048,
      longitude: 55.2708,
      defaultMethod: SalatCalculationMethod.makkah,
    ),
    SalatCity(
      id: 'doha-qa',
      name: 'Doha',
      arabicName: 'الدوحة',
      country: 'Qatar',
      latitude: 25.2854,
      longitude: 51.5310,
      defaultMethod: SalatCalculationMethod.makkah,
    ),
    SalatCity(
      id: 'jerusalem-ps',
      name: 'Al-Quds (Jerusalem)',
      arabicName: 'القدس',
      country: 'Palestine',
      latitude: 31.7683,
      longitude: 35.2137,
      defaultMethod: SalatCalculationMethod.egypt,
    ),
    SalatCity(
      id: 'amman-jo',
      name: 'Amman',
      arabicName: 'عمّان',
      country: 'Jordan',
      latitude: 31.9454,
      longitude: 35.9284,
      defaultMethod: SalatCalculationMethod.mwl,
    ),
    SalatCity(
      id: 'kuala-lumpur-my',
      name: 'Kuala Lumpur',
      arabicName: 'كوالالمبور',
      country: 'Malaysia',
      latitude: 3.1390,
      longitude: 101.6869,
      defaultMethod: SalatCalculationMethod.mwl,
    ),
    SalatCity(
      id: 'jakarta-id',
      name: 'Jakarta',
      arabicName: 'جاكرتا',
      country: 'Indonesia',
      latitude: -6.2088,
      longitude: 106.8456,
      defaultMethod: SalatCalculationMethod.mwl,
    ),
    SalatCity(
      id: 'new-york-us',
      name: 'New York',
      arabicName: 'نيويورك',
      country: 'United States',
      latitude: 40.7128,
      longitude: -74.0060,
      defaultMethod: SalatCalculationMethod.isna,
    ),
    SalatCity(
      id: 'toronto-ca',
      name: 'Toronto',
      arabicName: 'تورونتو',
      country: 'Canada',
      latitude: 43.6532,
      longitude: -79.3832,
      defaultMethod: SalatCalculationMethod.isna,
    ),
  ];

  static SalatCalculationMethod inferMethodForCountry(String country) {
    final lower = country.toLowerCase();
    if (lower.contains('tunisia') || lower.contains('تونس')) {
      return SalatCalculationMethod.tunisia;
    }
    if (lower.contains('saudi') ||
        lower.contains('qatar') ||
        lower.contains('emirates') ||
        lower.contains('uae')) {
      return SalatCalculationMethod.makkah;
    }
    if (lower.contains('egypt') || lower.contains('libya')) {
      return SalatCalculationMethod.egypt;
    }
    if (lower.contains('morocco')) return SalatCalculationMethod.morocco;
    if (lower.contains('algeria')) return SalatCalculationMethod.algeria;
    if (lower.contains('france')) return SalatCalculationMethod.france;
    if (lower.contains('turkey') || lower.contains('türkiye')) {
      return SalatCalculationMethod.turkey;
    }
    if (lower.contains('united states') || lower.contains('canada')) {
      return SalatCalculationMethod.isna;
    }
    return SalatCalculationMethod.mwl;
  }
}
