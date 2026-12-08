import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/main.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/catalog_provider.dart';
import 'package:quran_app/services/download_access_service.dart';
import 'package:quran_app/services/download_service.dart';
import 'package:quran_app/services/storage_service.dart';

import 'audio_player_service_test.dart';

void main() {
  testWidgets(
    'NoorifyApp renders Home chooser, plays Yasser Al-Dosari, and navigates tabs',
    (WidgetTester tester) async {
      final storage = StorageService(skipPrefsInit: true);
      await storage.init();

      final downloads = DownloadService(skipPrefsInit: true);
      await downloads.init();

      final downloadAccess = DownloadAccessService(skipInitialization: true);
      await downloadAccess.init();

      final authSync = AuthSyncService(storage: storage, skipPrefsInit: true);
      await authSync.init();

      final catalog = CatalogProvider();
      await catalog.init();

      final backend = FakeAudioBackend();
      final player = AudioPlayerService(
        backend: backend,
        storage: storage,
        downloads: downloads,
        enableBackgroundService: false,
      );

      await tester.pumpWidget(
        NoorifyApp(
          storageService: storage,
          downloadService: downloads,
          downloadAccessService: downloadAccess,
          authSyncService: authSync,
          catalogProvider: catalog,
          audioPlayerService: player,
        ),
      );
      await tester.pumpAndSettle();

      // Main Home page shows both Quran Playlists and Halal Music options
      expect(find.text('Quran Playlists'), findsOneWidget);
      expect(find.text('Halal Music'), findsOneWidget);

      // Scroll down to Famous Quran Reciters section
      final recitersTitle = find.text('Famous Quran Reciters');
      await tester.scrollUntilVisible(
        recitersTitle,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(recitersTitle, findsOneWidget);
      expect(find.text('Yasser Al-Dosari'), findsWidgets);

      // Tap Yasser Al-Dosari reciter card to open his Surah playlist
      await tester.tap(find.text('Yasser Al-Dosari').first);
      await tester.pumpAndSettle();

      expect(find.text('Play All'), findsOneWidget);
      expect(find.textContaining('Surah Al-Faatiha'), findsWidgets);

      // Play all starts streaming into the Mini-Player
      await tester.tap(find.text('Play All'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(player.isPlaying, isTrue);
      expect(
        backend.playedUrls.last,
        'https://cdn.mp3quran.net/audio/yasser-dosari/r1/001.mp3',
      );

      // Pop back to Home shell
      await tester.pageBack();
      await tester.pumpAndSettle();

      // MiniPlayer is visible on main shell; tap it to open FullPlayerScreen
      expect(find.textContaining('Surah Al-Faatiha'), findsOneWidget);
      await tester.tap(find.textContaining('Surah Al-Faatiha'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('PLAYING QURAN'), findsOneWidget);
      expect(find.text('Queue (114)'), findsOneWidget);

      // Dismiss FullPlayerScreen
      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Scroll back up to tap Halal Music path card and verify Halal filtering
      final halalCard = find.text('Halal Music');
      await tester.scrollUntilVisible(
        halalCard,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(halalCard.first);
      await tester.pumpAndSettle();
      expect(find.text('Halal Music & Nasheed Playlists'), findsOneWidget);
      expect(find.text('Famous Quran Reciters'), findsNothing);

      // Navigate to Search tab
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Browse Playlists & Vibes'), findsOneWidget);

      // Navigate to Library tab and check Account & Cloud Sync + Downloaded Audio
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('Your Library'), findsOneWidget);
      expect(find.text('Account & Cloud Sync'), findsOneWidget);
      expect(find.text('Downloaded Audio (Offline)'), findsOneWidget);
      expect(find.text('Liked Surahs & Nasheeds'), findsOneWidget);

      // Open Account & Cloud Sync screen
      await tester.tap(find.text('Account & Cloud Sync'));
      await tester.pumpAndSettle();
      expect(find.text('Guest Listener'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Copy Sync Code'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Copy Sync Code'), findsOneWidget);
      expect(find.text('Noor AI'), findsNothing);

      player.dispose();
      downloads.dispose();
      downloadAccess.dispose();
      authSync.dispose();
    },
  );
}
