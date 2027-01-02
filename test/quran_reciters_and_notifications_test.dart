import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:quran_app/models/app_notification.dart';
import 'package:quran_app/screens/notifications_screen.dart';
import 'package:quran_app/screens/quran_reciters_screen.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/catalog_provider.dart';
import 'package:quran_app/services/download_access_service.dart';
import 'package:quran_app/services/download_service.dart';
import 'package:quran_app/services/khatmah_streak_service.dart';
import 'package:quran_app/services/notification_center_service.dart';
import 'package:quran_app/services/settings_service.dart';
import 'package:quran_app/services/storage_service.dart';

void main() {
  test('Khatmah tracks read vs listen separately and unlocks 7-day & 30-day medals', () async {
    var now = DateTime(2027, 1, 1, 10, 0);
    final unlocked = <String>[];
    var goalNotified = 0;

    final service = KhatmahStreakService(
      skipPrefsInit: true,
      clock: () => now,
    );
    service.onMedalUnlocked = (m) => unlocked.add(m.id);
    service.onDailyGoalReached = () => goalNotified++;
    await service.init();
    await service.setDailyGoal(type: KhatmahGoalType.minutes, minutes: 5);

    // Record 3 minutes listening + 2 minutes reading on Day 1
    await service.recordActivitySeconds(
      180,
      source: KhatmahActivitySource.listen,
    );
    await service.recordActivitySeconds(
      120,
      versesRead: 10,
      source: KhatmahActivitySource.read,
    );

    expect(service.todayListenSeconds, 180);
    expect(service.todayReadSeconds, 120);
    expect(service.totalListenSeconds, 180);
    expect(service.totalReadSeconds, 120);
    expect(service.dailyGoalMet, isTrue);
    expect(goalNotified, 1);
    expect(unlocked, contains('streak_1'));

    // Simulate a 30-day streak
    for (var d = 1; d < 30; d++) {
      now = DateTime(2027, 1, 1, 10, 0).add(Duration(days: d));
      await service.recordActivitySeconds(
        60,
        source: d.isEven
            ? KhatmahActivitySource.listen
            : KhatmahActivitySource.read,
      );
    }

    expect(service.currentStreakDays, 30);
    expect(unlocked, containsAll(['streak_1', 'streak_3', 'streak_7', 'streak_14', 'streak_30']));
    expect(service.isMedalUnlocked(KhatmahMedal.catalog.firstWhere((m) => m.id == 'streak_7')), isTrue);
    expect(service.isMedalUnlocked(KhatmahMedal.catalog.firstWhere((m) => m.id == 'streak_30')), isTrue);
    expect(service.last7DaysBreakdown.length, 7);

    // Merge remote stats preserves max
    await service.mergeRemoteJson({
      'totalListenSeconds': 9999,
      'totalReadSeconds': 50,
      'unlockedMedals': ['juz_1'],
      'updatedAt': DateTime(2027, 2, 1).toUtc().toIso8601String(),
    });
    expect(service.totalListenSeconds, 9999);
    expect(service.totalReadSeconds, greaterThanOrEqualTo(120));
    expect(service.unlockedMedalIds, contains('juz_1'));
    service.dispose();
  });

  test('NotificationCenterService manages CRUD and cloud sync for important items', () async {
    final mockClient = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final sent = body['importantNotifications'] as List<dynamic>;
      expect(sent.length, 1);
      return http.Response(
        jsonEncode({
          'ok': true,
          'importantNotifications': [
            {
              'id': 'cloud_1',
              'title': 'Cloud Announcement',
              'body': 'Ramadan schedule updated.',
              'category': 'cloud',
              'isImportant': true,
              'isRead': false,
              'source': 'cloud',
              'createdAt': DateTime(2027, 1, 2, 12, 0).toUtc().toIso8601String(),
            },
          ],
        }),
        200,
      );
    });

    final service = NotificationCenterService(
      client: mockClient,
      skipPrefsInit: true,
      skipPlatformChannel: true,
      clock: () => DateTime(2027, 1, 2, 10, 0),
    );
    await service.init();

    final regular = await service.sendNotification(
      title: 'Reading Reminder',
      body: 'Read Surah Al-Mulk tonight.',
      category: NotificationCategory.reminder,
      isImportant: false,
      showSystemBanner: false,
    );
    final important = await service.sendNotification(
      title: '7-Day Medal Unlocked',
      body: 'MashaAllah!',
      category: NotificationCategory.medal,
      isImportant: true,
      showSystemBanner: false,
    );

    expect(service.notifications.length, 2);
    expect(service.unreadCount, 2);
    expect(service.importantCount, 1);

    await service.markAsRead(regular.id);
    expect(service.unreadCount, 1);

    final synced = await service.syncImportantWithCloud(
      email: 'test@example.com',
      idToken: 'fake-id-token-value-1234567890',
    );
    expect(synced, isTrue);
    expect(service.notifications.any((n) => n.id == 'cloud_1'), isTrue);
    expect(
      service.notifications.firstWhere((n) => n.id == important.id).synced,
      isTrue,
    );

    await service.markAllRead();
    expect(service.unreadCount, 0);

    await service.deleteNotification(regular.id);
    expect(service.notifications.any((n) => n.id == regular.id), isFalse);
    service.dispose();
  });

  testWidgets('QuranRecitersScreen displays a 3-column vertical grid', (tester) async {
    final storage = StorageService(skipPrefsInit: true);
    final settings = SettingsService(skipPrefsInit: true);
    final catalog = CatalogProvider();
    await catalog.init();
    final downloads = DownloadService(
      access: DownloadAccessService(skipPrefsInit: true),
      skipPrefsInit: true,
    );
    final player = AudioPlayerService(
      storage: storage,
      downloads: downloads,
      enableBackgroundService: false,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<StorageService>.value(value: storage),
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<CatalogProvider>.value(value: catalog),
          ChangeNotifierProvider<AudioPlayerService>.value(value: player),
        ],
        child: const MaterialApp(home: QuranRecitersScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(
      find.byKey(const Key('reciters-grid-3col')),
    );
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 3);
    expect(find.text('Quran Reciters'), findsOneWidget);
    expect(catalog.reciters.isNotEmpty, isTrue);
    expect(
      find.byKey(Key('reciter-card-${catalog.reciters.first.id}')),
      findsOneWidget,
    );

    player.dispose();
    downloads.dispose();
    catalog.dispose();
    settings.dispose();
    storage.dispose();
  });

  testWidgets('NotificationsScreen renders items and sends a new notification', (tester) async {
    final storage = StorageService(skipPrefsInit: true);
    final settings = SettingsService(skipPrefsInit: true);
    final auth = AuthSyncService(storage: storage, skipPrefsInit: true);
    final notif = NotificationCenterService(
      skipPrefsInit: true,
      skipPlatformChannel: true,
    );
    await notif.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<AuthSyncService>.value(value: auth),
          ChangeNotifierProvider<NotificationCenterService>.value(value: notif),
        ],
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    await tester.tap(find.byKey(const Key('notif-send-fab')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('notif-compose-title')),
      'Morning Adhkar',
    );
    await tester.enterText(
      find.byKey(const Key('notif-compose-body')),
      'Remember your morning remembrance.',
    );
    await tester.tap(find.byKey(const Key('notif-compose-send-btn')));
    await tester.pumpAndSettle();

    expect(find.text('Morning Adhkar'), findsOneWidget);
    expect(notif.notifications.length, 1);

    notif.dispose();
    auth.dispose();
    settings.dispose();
    storage.dispose();
  });
}
