import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/main.dart';
import 'package:quran_app/services/ad_service.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/catalog_provider.dart';
import 'package:quran_app/services/download_access_service.dart';
import 'package:quran_app/services/download_service.dart';
import 'package:quran_app/services/storage_service.dart';

import 'audio_player_service_test.dart';

void main() {
  testWidgets(
    'NoorifyApp renders login prompt, top Subscribe, Quran videos, and tab navigation',
    (WidgetTester tester) async {
      final storage = StorageService(skipPrefsInit: true);
      await storage.init();

      final downloads = DownloadService(skipPrefsInit: true);
      await downloads.init();

      final downloadAccess = DownloadAccessService(
        skipInitialization: true,
        skipPrefsInit: true,
      );
      await downloadAccess.init();

      final authSync = AuthSyncService(storage: storage, skipPrefsInit: true);
      await authSync.init();

      final ads = AdService(skipNativeAds: true);

      final catalog = CatalogProvider();
      await catalog.init();

      final backend = FakeAudioBackend();
      final player = AudioPlayerService(
        backend: backend,
        storage: storage,
        downloads: downloads,
        ads: ads,
        downloadAccess: downloadAccess,
        enableBackgroundService: false,
      );

      await tester.pumpWidget(
        NoorifyApp(
          storageService: storage,
          downloadService: downloads,
          downloadAccessService: downloadAccess,
          authSyncService: authSync,
          adService: ads,
          catalogProvider: catalog,
          audioPlayerService: player,
        ),
      );
      await tester.pumpAndSettle();

      // Top Subscribe button & Large Login Banner visible when signed out
      expect(find.text('Subscribe'), findsOneWidget);
      expect(find.text('Sign in to Noorify'), findsOneWidget);
      expect(find.text('Quran Playlists'), findsOneWidget);
      expect(find.text('Halal Music'), findsOneWidget);

      // Open Subscription page from top button & verify optimizations listed
      await tester.tap(find.text('Subscribe'));
      await tester.pumpAndSettle();
      expect(find.text('Optimizations You Unlock'), findsOneWidget);
      expect(find.text('No Ads Between Tracks'), findsOneWidget);
      expect(find.text('Unlimited Offline Downloads'), findsOneWidget);

      // Activate Noorify Plus preview subscription
      await tester.scrollUntilVisible(
        find.textContaining('Activate Noorify Plus'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.textContaining('Activate Noorify Plus'));
      await tester.pumpAndSettle();
      expect(find.text('NOORIFY PLUS ACTIVE'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Plus'), findsOneWidget);

      // Open AuthScreen from Large Login Banner and sign in via Google flow
      await tester.tap(find.text('Sign In / Google'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to Noorify'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Continue with Google'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue as Google User'));
      await tester.pumpAndSettle();

      // Signed in: large login prompt is gone
      expect(authSync.isSignedIn, isTrue);
      expect(find.text('Sign in to Noorify'), findsNothing);

      // Scroll down to Famous Quran Reciters and open Yasser Al-Dosari
      final recitersTitle = find.text('Famous Quran Reciters');
      await tester.scrollUntilVisible(
        recitersTitle,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(recitersTitle, findsOneWidget);

      await tester.tap(find.text('Yasser Al-Dosari').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play All'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(player.isPlaying, isTrue);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open FullPlayerScreen and verify Galaxy / Nature / Earth Quran video chips
      await tester.tap(find.textContaining('Surah Al-Faatiha'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('PLAYING QURAN'), findsOneWidget);
      expect(find.text('Galaxy'), findsOneWidget);
      expect(find.text('Nature'), findsOneWidget);
      expect(find.text('Earth'), findsOneWidget);

      await tester.tap(find.text('Earth'));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Navigate to Search & Library tabs
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Browse Playlists & Vibes'), findsOneWidget);

      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('Your Library'), findsOneWidget);
      expect(find.text('Noorify Plus • Active'), findsOneWidget);

      player.dispose();
      downloads.dispose();
      downloadAccess.dispose();
      authSync.dispose();
      ads.dispose();
    },
  );
}
