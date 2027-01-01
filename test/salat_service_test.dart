import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

  test('timeAdjustmentMinutes shifts all prayer times, clamps -10..+10, and persists', () async {
    final first = SalatService(skipPlatformChannel: true);
    await first.init();
    expect(first.timeAdjustmentMinutes, 0);
    expect(first.exactAlarmsAllowed, isTrue);

    final baseMaghrib = first.todayEntries
        .firstWhere((e) => e.prayer == SalatPrayer.maghrib)
        .prayerTime;

    await first.setTimeAdjustmentMinutes(4);
    expect(first.timeAdjustmentMinutes, 4);
    final shiftedPlus = first.todayEntries
        .firstWhere((e) => e.prayer == SalatPrayer.maghrib)
        .prayerTime;
    expect(shiftedPlus.difference(baseMaghrib).inMinutes, 4);

    // Clamping bounds check (-10..+10)
    await first.setTimeAdjustmentMinutes(25);
    expect(first.timeAdjustmentMinutes, 10);
    await first.setTimeAdjustmentMinutes(-25);
    expect(first.timeAdjustmentMinutes, -10);
    final shiftedMinus = first.todayEntries
        .firstWhere((e) => e.prayer == SalatPrayer.maghrib)
        .prayerTime;
    expect(shiftedMinus.difference(baseMaghrib).inMinutes, -10);

    await first.setTimeAdjustmentMinutes(-3);
    first.dispose();

    final second = SalatService(skipPlatformChannel: true);
    await second.init();
    expect(second.timeAdjustmentMinutes, -3);
    final persistedMaghrib = second.todayEntries
        .firstWhere((e) => e.prayer == SalatPrayer.maghrib)
        .prayerTime;
    expect(persistedMaghrib.difference(baseMaghrib).inMinutes, -3);
    second.dispose();
  });

  test('localized alarm payload includes metadata fields for en and ar', () async {
    final service = SalatService(skipPrefsInit: true, skipPlatformChannel: true);
    await service.init();
    expect(service.languageCode, 'en');

    final enPayload = service.buildUpcomingAlarmPayload(
      fromTime: DateTime(2027, 1, 1, 12, 0),
    );
    final enMaghrib = enPayload.firstWhere((a) => a['prayerId'] == 'maghrib');
    expect(enMaghrib['prayerNameEn'], 'Maghrib');
    expect(enMaghrib['prayerNameAr'], 'المغرب');
    expect(enMaghrib['formattedTime'], matches(RegExp(r'^\d{2}:\d{2}$')));
    expect(enMaghrib['cityName'], 'Tunis');
    expect(enMaghrib['language'], 'en');
    expect(enMaghrib['title'], contains('Maghrib'));

    service.setLanguageCode('ar');
    expect(service.languageCode, 'ar');

    final arPayload = service.buildUpcomingAlarmPayload(
      fromTime: DateTime(2027, 1, 1, 12, 0),
    );
    final arMaghrib = arPayload.firstWhere((a) => a['prayerId'] == 'maghrib');
    expect(arMaghrib['prayerNameEn'], 'Maghrib');
    expect(arMaghrib['prayerNameAr'], 'المغرب');
    expect(arMaghrib['formattedTime'], enMaghrib['formattedTime']);
    expect(arMaghrib['cityName'], 'تونس');
    expect(arMaghrib['language'], 'ar');
    expect(arMaghrib['title'], contains('أذان المغرب'));
    expect(arMaghrib['body'], contains('حان وقت المغرب'));
    service.dispose();
  });

  test('timeAdjustmentMinutes shifts live API prayer times as well', () async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'data': {
            'timings': {
              'Fajr': '05:30',
              'Dhuhr': '12:25',
              'Asr': '15:15',
              'Maghrib': '17:20',
              'Isha': '18:50',
            },
          },
        }),
        200,
      );
    });

    final service = SalatService(
      client: mockClient,
      skipPrefsInit: true,
      skipPlatformChannel: true,
    );
    await service.init();
    await service.refreshPrayerTimes();
    expect(service.usingLiveApi, isTrue);

    final rawMaghrib = service.todayEntries
        .firstWhere((e) => e.prayer == SalatPrayer.maghrib)
        .formattedPrayerTime;
    expect(rawMaghrib, '17:20');

    await service.setTimeAdjustmentMinutes(5);
    final tunedMaghrib = service.todayEntries
        .firstWhere((e) => e.prayer == SalatPrayer.maghrib)
        .formattedPrayerTime;
    expect(tunedMaghrib, '17:25');
    service.dispose();
  });

  test('detectCityViaGps resolves live reverse-geocode city and updates method', () async {
    final mockClient = MockClient((request) async {
      if (request.url.host.contains('bigdatacloud.net')) {
        return http.Response(
          jsonEncode({
            'city': 'Sousse',
            'countryName': 'Tunisia',
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'data': {
            'timings': {
              'Fajr': '05:25',
              'Dhuhr': '12:20',
              'Asr': '15:10',
              'Maghrib': '17:15',
              'Isha': '18:45',
            },
          },
        }),
        200,
      );
    });

    final service = SalatService(
      client: mockClient,
      skipPrefsInit: true,
      skipPlatformChannel: true,
      locationProvider: () async => {
        'status': 'ok',
        'latitude': 35.8256,
        'longitude': 10.6369,
      },
    );
    await service.init();

    final detected = await service.detectCityViaGps();
    expect(detected, isNotNull);
    expect(detected!.name, 'Sousse');
    expect(detected.country, 'Tunisia');
    expect(detected.arabicName, 'سوسة');
    expect(service.city.name, 'Sousse');
    expect(service.method, SalatCalculationMethod.tunisia);
    expect(service.locatingCity, isFalse);
    expect(service.locationError, isNull);
    service.dispose();
  });

  test('detectCityViaGps falls back to nearest popular city when reverse-geocode is offline', () async {
    final offlineClient = MockClient((request) async {
      throw Exception('Network unavailable');
    });

    final service = SalatService(
      client: offlineClient,
      skipPrefsInit: true,
      skipPlatformChannel: true,
      locationProvider: () async => {
        'status': 'ok',
        'latitude': 30.05,
        'longitude': 31.24,
      },
    );
    await service.init();

    final detected = await service.detectCityViaGps();
    expect(detected, isNotNull);
    expect(detected!.id, 'cairo-eg');
    expect(service.city.id, 'cairo-eg');
    expect(service.method, SalatCalculationMethod.egypt);
    expect(service.locatingCity, isFalse);
    expect(service.locationError, isNull);
    service.dispose();
  });

  test('detectCityViaGps handles denied permission and disabled GPS gracefully', () async {
    final deniedService = SalatService(
      skipPrefsInit: true,
      skipPlatformChannel: true,
      locationProvider: () async => {'status': 'denied'},
    );
    await deniedService.init();

    final deniedResult = await deniedService.detectCityViaGps();
    expect(deniedResult, isNull);
    expect(deniedService.locatingCity, isFalse);
    expect(
      deniedService.locationError,
      'Location permission denied. You can pick your city manually.',
    );
    deniedService.dispose();

    final disabledService = SalatService(
      skipPrefsInit: true,
      skipPlatformChannel: true,
      locationProvider: () async => {'status': 'disabled'},
    );
    await disabledService.init();

    final disabledResult = await disabledService.detectCityViaGps();
    expect(disabledResult, isNull);
    expect(disabledService.locatingCity, isFalse);
    expect(
      disabledService.locationError,
      'Turn on GPS/Location or pick your city manually.',
    );
    disabledService.dispose();
  });
}
