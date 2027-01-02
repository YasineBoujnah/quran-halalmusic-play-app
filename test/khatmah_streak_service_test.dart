import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:quran_app/data/quran_juz_catalog.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/catalog_provider.dart';
import 'package:quran_app/services/khatmah_streak_service.dart';
import 'package:quran_app/services/settings_service.dart';
import 'package:quran_app/services/storage_service.dart';
import 'package:quran_app/widgets/khatmah_streak_card.dart';

void main() {
  test('KhatmahStreakService tracks daily minutes/Hizb goal, streaks, and automatic Juz completion', () async {
    var fakeNow = DateTime(2027, 1, 1, 9, 0);
    final service = KhatmahStreakService(
      skipPrefsInit: true,
      clock: () => fakeNow,
    );
    await service.init();

    expect(service.currentStreakDays, 0);
    expect(service.dailyGoalProgress, 0.0);

    // Day 1: 5 minutes out of 10-minute goal -> 50% progress + 1-day streak.
    await service.recordActivitySeconds(300);
    expect(service.todayMinutes, 5);
    expect(service.dailyGoalProgress, closeTo(0.5, 0.001));
    expect(service.currentStreakDays, 1);

    // Day 2: advance clock by 1 day, record 600s -> 100% goal met + 2-day streak.
    fakeNow = DateTime(2027, 1, 2, 10, 0);
    await service.recordActivitySeconds(600);
    expect(service.dailyGoalMet, isTrue);
    expect(service.currentStreakDays, 2);
    expect(service.longestStreakDays, 2);

    // Completing Surahs 78..114 automatically completes Juz 30 (Amma).
    for (var s = 78; s <= 114; s++) {
      await service.markSurahCompleted(s);
    }
    expect(service.completedJuzCount, 1);
    expect(QuranJuzCatalog.parseSurahNumberFromTrackId('quran-yasser-dosari-036'), 36);

    // Switch goal to 1 Hizb/day.
    await service.setDailyGoal(type: KhatmahGoalType.hizb, hizb: 1);
    expect(service.goalType, KhatmahGoalType.hizb);
    expect(service.dailyGoalProgress, greaterThanOrEqualTo(1.0));

    service.dispose();
  });

  test('KhatmahStreakService syncs & merges remote Firebase progress via /api/app/sync', () async {
    Map<String, dynamic>? sentBody;
    final mockClient = MockClient((request) async {
      sentBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'ok': true,
          'synced': true,
          'suspended': false,
          'subscription': {'active': false},
          'khatmah': {
            'goalType': 'minutes',
            'dailyMinutesGoal': 15,
            'dailyHizbGoal': 1,
            'todayDateKey': '2027-01-02',
            'todaySeconds': 720,
            'todayVersesRead': 20,
            'longestStreakDays': 7,
            'khatmahCount': 1,
            'completedSurahs': [1, 2, 36],
            'activeDateKeys': ['2027-01-01', '2027-01-02'],
            'updatedAt': '2027-01-02T12:00:00.000Z',
          },
        }),
        200,
      );
    });

    final service = KhatmahStreakService(
      client: mockClient,
      skipPrefsInit: true,
      clock: () => DateTime(2027, 1, 2, 13, 0),
    );
    await service.init();
    await service.markSurahCompleted(67);

    final ok = await service.syncWithFirebaseBackend(
      email: 'yassine@example.com',
      idToken: 'fake-google-id-token-12345678901234567890',
    );
    expect(ok, isTrue);
    expect(sentBody?['khatmah'], isNotNull);
    // Merged union preserves local Surah 67 AND remote Surahs 1, 2, 36.
    expect(service.completedSurahs, containsAll([1, 2, 36, 67]));
    expect(service.longestStreakDays, 7);
    expect(service.khatmahCount, 1);

    service.dispose();
  });

  testWidgets('KhatmahStreakCard renders streak, progress, and opens goal sheet', (tester) async {
    final storage = StorageService(skipPrefsInit: true);
    final auth = AuthSyncService(storage: storage, skipPrefsInit: true);
    final settings = SettingsService(skipPrefsInit: true);
    final catalog = CatalogProvider();
    final khatmah = KhatmahStreakService(
      skipPrefsInit: true,
      clock: () => DateTime(2027, 1, 2, 11, 0),
    );
    await Future.wait([
      storage.init(),
      auth.init(),
      settings.init(),
      catalog.init(),
      khatmah.init(),
    ]);
    await khatmah.recordActivitySeconds(300);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<StorageService>.value(value: storage),
          ChangeNotifierProvider<AuthSyncService>.value(value: auth),
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<CatalogProvider>.value(value: catalog),
          ChangeNotifierProvider<KhatmahStreakService>.value(value: khatmah),
        ],
        child: const MaterialApp(home: Scaffold(body: KhatmahStreakCard())),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('home-khatmah-card')), findsOneWidget);
    expect(find.text('1 day streak'), findsOneWidget);

    await tester.tap(find.byKey(const Key('home-khatmah-card')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('khatmah-goal-1hizb')), findsOneWidget);
    await tester.tap(find.byKey(const Key('khatmah-goal-1hizb')));
    await tester.pump();
    expect(khatmah.goalType, KhatmahGoalType.hizb);

    storage.dispose();
    auth.dispose();
    settings.dispose();
    catalog.dispose();
    khatmah.dispose();
  });
}
