import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quran_app/screens/custom_mix_builder_screen.dart';
import 'package:quran_app/screens/subscription_screen.dart';
import 'package:quran_app/services/ad_service.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/catalog_provider.dart';
import 'package:quran_app/services/download_access_service.dart';
import 'package:quran_app/services/download_service.dart';
import 'package:quran_app/services/settings_service.dart';
import 'package:quran_app/services/storage_service.dart';

import 'audio_player_service_test.dart';

Future<
  ({
    Widget app,
    StorageService storage,
    AudioPlayerService player,
    DownloadService downloads,
    DownloadAccessService access,
    AuthSyncService auth,
    AdService ads,
    SettingsService settings,
  })
>
_buildTestApp() async {
  final storage = StorageService(skipPrefsInit: true);
  await storage.init();
  final settings = SettingsService(skipPrefsInit: true);
  await settings.init();
  final access = DownloadAccessService(
    skipInitialization: true,
    skipPrefsInit: true,
  );
  await access.init();
  final downloads = DownloadService(skipPrefsInit: true, access: access);
  await downloads.init();
  final auth = AuthSyncService(storage: storage, skipPrefsInit: true);
  await auth.init();
  final ads = AdService(skipNativeAds: true);
  final catalog = CatalogProvider();
  await catalog.init();
  final player = AudioPlayerService(
    backend: FakeAudioBackend(),
    storage: storage,
    downloads: downloads,
    ads: ads,
    downloadAccess: access,
    enableBackgroundService: false,
  );

  final app = MultiProvider(
    providers: [
      ChangeNotifierProvider<StorageService>.value(value: storage),
      ChangeNotifierProvider<SettingsService>.value(value: settings),
      ChangeNotifierProvider<DownloadAccessService>.value(value: access),
      ChangeNotifierProvider<DownloadService>.value(value: downloads),
      ChangeNotifierProvider<AuthSyncService>.value(value: auth),
      ChangeNotifierProvider<AdService>.value(value: ads),
      ChangeNotifierProvider<CatalogProvider>.value(value: catalog),
      ChangeNotifierProvider<AudioPlayerService>.value(value: player),
    ],
    child: const MaterialApp(home: CustomMixBuilderScreen()),
  );

  return (
    app: app,
    storage: storage,
    player: player,
    downloads: downloads,
    access: access,
    auth: auth,
    ads: ads,
    settings: settings,
  );
}

void main() {
  testWidgets(
    'CustomMixBuilderScreen saves Halal + Quran mix and gates offline download for free users',
    (tester) async {
      final env = await _buildTestApp();
      await tester.pumpWidget(env.app);
      await tester.pumpAndSettle();

      // Name the custom pack
      await tester.enterText(
        find.byKey(const Key('mix-name-field')),
        'My Gym & Quran Pack',
      );
      await tester.pumpAndSettle();

      // Select first Halal track
      final firstHalal = find.byIcon(Icons.graphic_eq_rounded).at(1);
      await tester.ensureVisible(firstHalal);
      await tester.tap(firstHalal);
      await tester.pumpAndSettle();
      expect(find.text('1 tracks selected'), findsOneWidget);

      // Switch to Quran Surahs tab and select first Surah
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      final quranTab = find.byKey(const Key('mix-tab-quran'));
      await tester.ensureVisible(quranTab);
      await tester.tap(quranTab);
      await tester.pumpAndSettle();

      final firstSurah = find.byIcon(Icons.menu_book_rounded).at(1);
      await tester.ensureVisible(firstSurah);
      await tester.tap(firstSurah);
      await tester.pumpAndSettle();
      expect(find.text('2 tracks selected'), findsOneWidget);

      // Save Mix -> persists into StorageService and appears in Saved Packs
      await tester.tap(find.byKey(const Key('mix-save-btn')));
      await tester.pumpAndSettle();

      expect(env.storage.customPlaylists.length, 1);
      expect(env.storage.customPlaylists.first.name, 'My Gym & Quran Pack');
      expect(env.storage.customPlaylists.first.trackIds.length, 2);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.text('Saved Packs'), findsOneWidget);
      expect(find.text('My Gym & Quran Pack'), findsOneWidget);

      // Select a track and tap Save & Download Offline while unsubscribed -> SubscriptionScreen
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -360));
      await tester.pumpAndSettle();
      final anotherSurah = find.byIcon(Icons.menu_book_rounded).at(1);
      await tester.ensureVisible(anotherSurah);
      await tester.tap(anotherSurah);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
      await tester.pumpAndSettle();
      final nameField = find.byKey(const Key('mix-name-field'));
      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Offline Travel Pack');
      // Dismiss the previous SnackBar before tapping the sticky bottom button
      ScaffoldMessenger.of(
        tester.element(find.byType(CustomMixBuilderScreen)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('mix-save-download-btn')));
      await tester.pumpAndSettle();

      expect(find.byType(SubscriptionScreen), findsOneWidget);
      expect(find.text('Subscription Required to Download'), findsOneWidget);
      expect(env.storage.customPlaylists.length, 2);
      expect(tester.takeException(), isNull);

      env.player.dispose();
      env.downloads.dispose();
      env.access.dispose();
      env.auth.dispose();
      env.ads.dispose();
      env.settings.dispose();
      env.storage.dispose();
    },
  );
}
