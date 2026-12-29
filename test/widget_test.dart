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

      // Verify all 10 famous Quran reciters have real photos & Darbuna Darbun Tawil is present
      expect(catalog.reciters.every((r) => r.imageAsset != null), isTrue);
      expect(
        catalog.allHalalTracks.any(
          (t) => t.id == 'halal:darbuna-darbun-tawil',
        ),
        isTrue,
      );
      expect(
        catalog.halalPlaylists.first.title,
        'Epic & Trending Halal Hits',
      );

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

      // Open Subscription page from top button & verify real Google Play subscription UI
      await tester.tap(find.text('Subscribe'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Your Subscription Plan'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Annual'), findsOneWidget);
      expect(find.textContaining('debug preview'), findsNothing);

      // Signed-out Subscribe CTA requires real Google Sign-In
      await tester.scrollUntilVisible(
        find.text('Sign in with Google to Subscribe'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Sign in with Google to Subscribe'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Optimizations You Unlock'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Optimizations You Unlock'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('No Ads Between Tracks'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('No Ads Between Tracks'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Unlimited Offline Downloads'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Unlimited Offline Downloads'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open AuthScreen from Large Login Banner and test real Google OAuth flow
      expect(authSync.googleOAuthConfigured, isTrue);
      await tester.tap(find.text('Sign In / Google'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to Noorify'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Continue with Google'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      // Signed in via Google directly: setup sheet skipped, profile imported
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
      expect(find.text('Sign in to Noorify'), findsNothing);
      expect(find.text('Salam, Yassine'), findsOneWidget);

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

      // Tapping download while unsubscribed opens SubscriptionScreen with download notice & plans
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

      // Open FullPlayerScreen and verify Haramain / Galaxy / Nature / Earth / Reciter backdrops
      await tester.tap(find.textContaining('Surah Al-Faatiha'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('PLAYING QURAN'), findsOneWidget);
      expect(find.text('Haramain'), findsOneWidget);
      expect(find.text('Galaxy'), findsOneWidget);
      expect(find.text('Nature'), findsOneWidget);
      expect(find.text('Earth'), findsOneWidget);
      expect(find.text('Reciter'), findsOneWidget);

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

      // Verify Google Play compliance Privacy Policy & Terms screen is reachable
      await tester.scrollUntilVisible(
        find.text('Privacy Policy & Terms'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Privacy Policy & Terms'), findsOneWidget);

      player.dispose();
      downloads.dispose();
      downloadAccess.dispose();
      authSync.dispose();
      ads.dispose();
    },
  );
}
