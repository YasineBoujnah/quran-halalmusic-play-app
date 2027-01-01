import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/salat_cities.dart';
import 'package:quran_app/models/salat_models.dart';
import 'package:quran_app/services/salat_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('offline astronomical calculation produces ordered daily prayers', () {
    final times = SalatService.calculatePrayerTimes(
      date: DateTime(2027, 1, 1),
      latitude: 36.8065,
      longitude: 10.1815,
      method: SalatCalculationMethod.tunisia,
      timezoneOffsetHours: 1,
    );

    final fajr = times[SalatPrayer.fajr]!;
    final dhuhr = times[SalatPrayer.dhuhr]!;
    final asr = times[SalatPrayer.asr]!;
    final maghrib = times[SalatPrayer.maghrib]!;
    final isha = times[SalatPrayer.isha]!;

    expect(fajr.isBefore(dhuhr), isTrue);
    expect(dhuhr.isBefore(asr), isTrue);
    expect(asr.isBefore(maghrib), isTrue);
    expect(maghrib.isBefore(isha), isTrue);
    // Tunis Jan 1 solar bounds sanity check
    expect(fajr.hour, inInclusiveRange(5, 7));
    expect(dhuhr.hour, inInclusiveRange(11, 13));
    expect(maghrib.hour, inInclusiveRange(16, 18));
    expect(isha.hour, inInclusiveRange(18, 20));
  });

  test('reminder offsets and per-prayer toggles shape alarm payload cleanly', () async {
    final service = SalatService(skipPrefsInit: true, skipPlatformChannel: true);
    await service.init();

    await service.setPrayerEnabled(SalatPrayer.fajr, false);
    await service.setMinutesBefore(SalatPrayer.maghrib, 10);

    final payload = service.buildUpcomingAlarmPayload(
      fromTime: DateTime(2027, 1, 1, 12, 0),
    );
    expect(payload.any((a) => a['prayerId'] == 'fajr'), isFalse);

    final maghrib = payload.firstWhere((a) => a['prayerId'] == 'maghrib');
    expect(maghrib['isPreAlert'], isTrue);
    expect(maghrib['title'].toString(), contains('10 min'));
    service.dispose();
  });

  test('city, method, offsets, and toggles persist across instances', () async {
    final first = SalatService(skipPlatformChannel: true);
    await first.init();
    final makkah = SalatCities.popular.firstWhere((c) => c.id == 'makkah-sa');
    await first.setCity(makkah);
    await first.setPrayerEnabled(SalatPrayer.asr, false);
    await first.setMinutesBefore(SalatPrayer.isha, 15);
    first.dispose();

    final second = SalatService(skipPlatformChannel: true);
    await second.init();
    expect(second.city.id, 'makkah-sa');
    expect(second.method, SalatCalculationMethod.makkah);
    expect(second.isEnabled(SalatPrayer.asr), isFalse);
    expect(second.minutesBefore(SalatPrayer.isha), 15);
    second.dispose();
  });
}
