import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:quran_app/core/config/auth_config.dart';
import 'package:quran_app/main.dart';
import 'package:quran_app/services/ad_service.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/catalog_provider.dart';
import 'package:quran_app/services/download_access_service.dart';
import 'package:quran_app/services/download_service.dart';
import 'package:quran_app/services/storage_service.dart';
import 'package:quran_app/widgets/mini_player.dart';

import 'audio_player_service_test.dart';

class _WidgetFakeGoogleAccount implements GoogleSignInAccount {
  const _WidgetFakeGoogleAccount({
    required this.id,
    required this.email,
    required this.displayName,
    required this.photoUrl,
  });

  @override
  final String id;

  @override
  final String email;

  @override
  final String? displayName;

  @override
  final String? photoUrl;

  @override
  GoogleSignInAuthentication get authentication =>
      const GoogleSignInAuthentication(idToken: 'fake-id-token');

  @override
  GoogleSignInAuthorizationClient get authorizationClient =>
      throw UnimplementedError();
}

class _WidgetFakeGoogleSignIn implements GoogleSignIn {
  _WidgetFakeGoogleSignIn(this.accountToReturn);

  final GoogleSignInAccount accountToReturn;
  String? initializedServerClientId;

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {
    initializedServerClientId = serverClientId;
  }

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const <String>[],
  }) async {
    return accountToReturn;
  }

  @override
  Future<void> signOut() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'SakinahApp renders streamlined UI, Google sign-in, subscription gate, player, and tabs',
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

      final fakeGoogleSignIn = _WidgetFakeGoogleSignIn(
        const _WidgetFakeGoogleAccount(
          id: 'google-uid-1',
          email: 'yassineboujnah567@gmail.com',
          displayName: 'Yassine',
          photoUrl: 'https://lh3.googleusercontent.com/a/fake-avatar',
        ),
      );

      final authSync = AuthSyncService(
        storage: storage,
        skipPrefsInit: true,
        googleSignIn: fakeGoogleSignIn,
      );
      await authSync.init();

      final ads = AdService(skipNativeAds: true);

      final catalog = CatalogProvider();
      await catalog.init();

      expect(catalog.reciters.every((r) => r.imageAsset != null), isTrue);
      expect(
        catalog.allHalalTracks.any(
          (t) => t.id == 'halal:darbuna-darbun-tawil',
        ),
        isTrue,
      );
      expect(catalog.halalPlaylists.first.title, 'Epic & Trending Halal Hits');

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
        SakinahApp(
          storageService: storage,
          downloadService: downloads,
          downloadAccessService: downloadAccess,
          authSyncService: authSync,
          adService: ads,
          catalogProvider: catalog,
          audioPlayerService: player,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1050));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Streamlined Home screen: top Subscribe pill, compact login card, Quran & Halal cards
      expect(find.text('Subscribe'), findsOneWidget);
      expect(find.text('Sign in to Sakinah'), findsOneWidget);
      expect(find.text('Quran'), findsOneWidget);
      expect(find.text('Halal Music'), findsWidgets);

      // Open Subscription page from top button & verify real Google Play subscription UI
      await tester.tap(find.text('Subscribe'));
      await tester.pumpAndSettle();
      expect(find.text('Zero Ads. Unlimited Offline.'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Annual'), findsOneWidget);
      expect(find.text('Sign in with Google to Subscribe'), findsOneWidget);
      expect(find.text('No Ads Between Tracks'), findsOneWidget);
      expect(find.text('Unlimited Offline Downloads'), findsOneWidget);
      expect(find.textContaining('debug preview'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open AuthScreen from compact Sign-In card and test Google OAuth flow
      expect(authSync.googleOAuthConfigured, isTrue);
      await tester.tap(find.text('Sign In').first);
      await tester.pumpAndSettle();
      expect(find.text('Welcome to Sakinah'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(find.text('Connect Google Sign-In'), findsNothing);
      expect(
        fakeGoogleSignIn.initializedServerClientId,
        AuthConfig.googleServerClientId,
      );
      expect(authSync.isSignedIn, isTrue);
      expect(authSync.account?.email, 'yassineboujnah567@gmail.com');
      expect(
        authSync.account?.photoUrl,
        'https://lh3.googleusercontent.com/a/fake-avatar',
      );
      expect(find.text('Sign in to Sakinah'), findsNothing);
      expect(find.text('Salam, Yassine'), findsOneWidget);

      // Open Yasser Al-Dosari reciter page
      expect(find.text('Reciters'), findsOneWidget);
      await tester.tap(find.text('Yasser Al-Dosari').first);
      await tester.pumpAndSettle();

      // Tapping download while unsubscribed opens SubscriptionScreen with notice & plans
      await tester.tap(find.byIcon(Icons.download_for_offline_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('Subscription Required to Download'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Annual'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Play All'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(player.isPlaying, isTrue);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open FullPlayerScreen from MiniPlayer & verify all 5 HD visual themes
      await tester.tap(
        find.descendant(
          of: find.byType(MiniPlayer),
          matching: find.textContaining('Surah Al-Faatiha'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Haramain'), findsOneWidget);
      expect(find.text('Galaxy'), findsOneWidget);
      expect(find.text('Nature'), findsOneWidget);
      expect(find.text('Earth'), findsOneWidget);
      expect(find.text('Reciter'), findsOneWidget);

      await tester.tap(find.text('Earth'));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Navigate to Search & Library tabs via smooth dock
      final dock = find.byKey(const Key('bottom-dock'));
      await tester.tap(find.descendant(of: dock, matching: find.text('Search')));
      await tester.pumpAndSettle();
      expect(find.text('Browse'), findsOneWidget);

      await tester.tap(find.descendant(of: dock, matching: find.text('Library')));
      await tester.pumpAndSettle();
      expect(find.text('Your Library'), findsOneWidget);
      expect(find.text('Privacy Policy & Terms'), findsOneWidget);

      player.dispose();
      downloads.dispose();
      downloadAccess.dispose();
      authSync.dispose();
      ads.dispose();
    },
  );
}
