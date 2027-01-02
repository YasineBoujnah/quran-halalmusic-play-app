import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quran_app/models/salat_models.dart';
import 'package:quran_app/screens/salat_screen.dart';
import 'package:quran_app/services/salat_service.dart';
import 'package:quran_app/services/settings_service.dart';

void main() {
  test(
    'SalatService selects Muezzin voice, applies softer Fajr Adhan, and builds home widget payload',
    () async {
      final salat = SalatService(
        skipPrefsInit: true,
        skipPlatformChannel: true,
      );
      await salat.init();

      expect(salat.muezzin, AdhanMuezzin.makkah);
      expect(salat.softFajrAdhan, isTrue);

      await salat.setMuezzin(AdhanMuezzin.mishary);
      expect(salat.muezzin, AdhanMuezzin.mishary);

      final alarms = salat.buildUpcomingAlarmPayload();
      expect(alarms.length, 5);

      final fajrAlarm = alarms.firstWhere((a) => a['prayerId'] == 'fajr');
      final dhuhrAlarm = alarms.firstWhere((a) => a['prayerId'] == 'dhuhr');

      expect(fajrAlarm['adhanFile'], AdhanMuezzin.fajrSoftFileName);
      expect(fajrAlarm['softVolume'], isTrue);
      expect(dhuhrAlarm['adhanFile'], AdhanMuezzin.mishary.fileName);
      expect(dhuhrAlarm['adhanUrl'], AdhanMuezzin.mishary.audioUrl);
      expect(dhuhrAlarm['softVolume'], isFalse);

      // Disabling soft Fajr switches Fajr to the selected Muezzin voice.
      await salat.setSoftFajrAdhan(false);
      final updatedFajr = salat
          .buildUpcomingAlarmPayload()
          .firstWhere((a) => a['prayerId'] == 'fajr');
      expect(updatedFajr['adhanFile'], AdhanMuezzin.mishary.fileName);
      expect(updatedFajr['softVolume'], isFalse);

      // Android Home-Screen Prayer Widget payload contains 5 prayers + active Muezzin label.
      final widgetPayload = salat.buildHomeWidgetPayload();
      expect(widgetPayload['cityName'], isNotEmpty);
      expect(widgetPayload['muezzinLabel'], AdhanMuezzin.mishary.nameEn);
      final entries = widgetPayload['entries'] as List<dynamic>;
      expect(entries.length, 5);
      expect((entries.first as Map)['formattedTime'], matches(r'^\d{2}:\d{2}$'));

      salat.dispose();
    },
  );

  testWidgets(
    'SalatScreen displays all 4 Muezzin voices and toggles Softer Fajr Adhan',
    (tester) async {
      final salat = SalatService(
        skipPrefsInit: true,
        skipPlatformChannel: true,
      );
      final settings = SettingsService(skipPrefsInit: true);
      await Future.wait([salat.init(), settings.init()]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SalatService>.value(value: salat),
            ChangeNotifierProvider<SettingsService>.value(value: settings),
          ],
          child: const MaterialApp(home: SalatScreen()),
        ),
      );
      await tester.pump();

      await tester.scrollUntilVisible(
        find.byKey(const Key('muezzin-tile-mishary')),
        300,
      );
      expect(find.byKey(const Key('salat-muezzin-card')), findsOneWidget);
      expect(find.byKey(const Key('muezzin-tile-makkah')), findsOneWidget);
      expect(find.byKey(const Key('muezzin-tile-madinah')), findsOneWidget);
      expect(find.byKey(const Key('muezzin-tile-al_aqsa')), findsOneWidget);
      expect(find.byKey(const Key('muezzin-tile-mishary')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('muezzin-tile-al_aqsa')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('muezzin-tile-al_aqsa')));
      await tester.pump();
      expect(salat.muezzin, AdhanMuezzin.alAqsa);

      await tester.scrollUntilVisible(
        find.byKey(const Key('salat-soft-fajr-switch')),
        200,
      );
      expect(find.byKey(const Key('salat-soft-fajr-switch')), findsOneWidget);

      salat.dispose();
      settings.dispose();
    },
  );
}
