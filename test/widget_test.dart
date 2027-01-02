import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:quran_app/core/config/auth_config.dart';
import 'package:quran_app/core/l10n/app_strings.dart';
import 'package:quran_app/main.dart';
import 'package:quran_app/screens/onboarding_screen.dart';
import 'package:quran_app/screens/quran_reader_screen.dart';
import 'package:quran_app/screens/salat_screen.dart';
import 'package:quran_app/services/ad_service.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/catalog_provider.dart';
import 'package:quran_app/services/download_access_service.dart';
import 'package:quran_app/services/download_service.dart';
import 'package:quran_app/services/salat_service.dart';
import 'package:quran_app/services/settings_service.dart';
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

class _TestAppDeps {
  _TestAppDeps({
    required this.storage,
    required this.settings,
    required this.salat,
    required this.downloads,
    required this.downloadAccess,
    required this.fakeGoogleSignIn,
    required this.authSync,
    required this.ads,
    required this.catalog,
    required this.player,
  });

  final StorageService storage;
  final SettingsService settings;
  final SalatService salat;
  final DownloadService downloads;
  final DownloadAccessService downloadAccess;
  final _WidgetFakeGoogleSignIn fakeGoogleSignIn;
  final AuthSyncService authSync;
  final AdService ads;
  final CatalogProvider catalog;
  final AudioPlayerService player;

  void dispose() {
    player.dispose();
    downloads.dispose();
    downloadAccess.dispose();
    authSync.dispose();
    ads.dispose();
    salat.dispose();
    settings.dispose();
  }
}

Future<_TestAppDeps> _createTestDeps({
  bool? initialOnboardingCompleted,
}) async {
  final storage = StorageService(skipPrefsInit: true);
  await storage.init();

  final settings = SettingsService(
    skipPrefsInit: true,
    initialOnboardingCompleted: initialOnboardingCompleted,
  );
  await settings.init();

  final salat = SalatService(skipPrefsInit: true, skipPlatformChannel: true);
  await salat.init();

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

  final backend = FakeAudioBackend();
  final player = AudioPlayerService(
    backend: backend,
    storage: storage,
    downloads: downloads,
    ads: ads,
    downloadAccess: downloadAccess,
    enableBackgroundService: false,
  );

  return _TestAppDeps(
    storage: storage,
    settings: settings,
    salat: salat,
    downloads: downloads,
    downloadAccess: downloadAccess,
    fakeGoogleSignIn: fakeGoogleSignIn,
    authSync: authSync,
    ads: ads,
    catalog: catalog,
    player: player,
  );
}

Future<void> _pumpAppReady(WidgetTester tester, _TestAppDeps deps) async {
  await tester.pumpWidget(
    SakinahApp(
      storageService: deps.storage,
      settingsService: deps.settings,
      salatService: deps.salat,
      downloadService: deps.downloads,
      downloadAccessService: deps.downloadAccess,
      authSyncService: deps.authSync,
      adService: deps.ads,
      catalogProvider: deps.catalog,
      audioPlayerService: deps.player,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1050));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'SakinahApp renders streamlined UI, Google sign-in, subscription gate, player, and tabs',
    (WidgetTester tester) async {
      final deps = await _createTestDeps();
      final catalog = deps.catalog;
      final authSync = deps.authSync;
      final fakeGoogleSignIn = deps.fakeGoogleSignIn;
      final player = deps.player;

      expect(catalog.reciters.every((r) => r.imageAsset != null), isTrue);
      expect(
        catalog.allHalalTracks.any(
          (t) => t.id == 'halal:darbuna-darbun-tawil',
        ),
        isTrue,
      );
      expect(catalog.halalPlaylists.first.title, 'Epic & Trending Halal Hits');

      await _pumpAppReady(tester, deps);

      // Redesigned 2x2 Home grid (Adhan & Quran Read first) + 2x2 Halal Mood Mixes
      expect(find.text('Subscribe'), findsOneWidget);
      expect(find.text('Sign in to Sakinah'), findsOneWidget);
      expect(find.byKey(const Key('home-quick-adhan')), findsOneWidget);
      expect(find.byKey(const Key('home-quick-read')), findsOneWidget);
      expect(find.byKey(const Key('home-quick-quran')), findsOneWidget);
      expect(find.byKey(const Key('home-quick-halal')), findsOneWidget);
      expect(find.byKey(const Key('home-big-adhan')), findsOneWidget);
      expect(find.byKey(const Key('home-big-quran-read')), findsOneWidget);
      expect(find.byKey(const Key('home-big-quran')), findsOneWidget);
      expect(find.byKey(const Key('home-big-halal')), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('home-big-adhan'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('home-big-quran'))).dy),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('home-big-quran-read'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('home-big-halal'))).dy),
      );
      expect(find.byKey(const Key('home-mix-gym')), findsOneWidget);
      expect(find.byKey(const Key('home-mix-sleep')), findsOneWidget);
      expect(find.byKey(const Key('home-mix-motivation')), findsOneWidget);
      expect(find.byKey(const Key('home-mix-megamix')), findsOneWidget);
      expect(find.byKey(const Key('home-daily-verse')), findsOneWidget);
      expect(find.byKey(const Key('home-tool-adhkar')), findsOneWidget);
      expect(find.byKey(const Key('home-tool-mix-builder')), findsOneWidget);
      expect(catalog.halalMoodMixes.length, 4);
      expect(find.text('Quran'), findsWidgets);
      expect(find.text('Halal Music'), findsWidgets);
      expect(find.text('Quran Read'), findsOneWidget);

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

      // Open Yasser Al-Dosari reciter page (scroll past the 4 big vertical feature cards)
      await tester.scrollUntilVisible(
        find.text('Yasser Al-Dosari'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Reciters'), findsWidgets);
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
      expect(find.text('Search'), findsWidgets);

      await tester.tap(find.descendant(of: dock, matching: find.text('Library')));
      await tester.pumpAndSettle();
      expect(find.text('Your Library'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Salat & Adhan (أذان الصلاة)'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Salat & Adhan (أذان الصلاة)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Privacy Policy & Terms'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Privacy Policy & Terms'), findsOneWidget);

      deps.dispose();
    },
  );

  testWidgets(
    'SakinahApp toggles Dark/Light theme from Settings and runs intelligent Search',
    (WidgetTester tester) async {
      final deps = await _createTestDeps();
      await _pumpAppReady(tester, deps);

      // Default theme is dark
      expect(
        Theme.of(tester.element(find.byType(MainShell))).brightness,
        Brightness.dark,
      );

      // Navigate to Library -> Settings and toggle Light theme, then back to Dark
      final dock = find.byKey(const Key('bottom-dock'));
      await tester.tap(find.descendant(of: dock, matching: find.text('Library')));
      await tester.pumpAndSettle();

      final settingsButton = find.byIcon(Icons.settings_outlined);
      if (settingsButton.evaluate().isNotEmpty) {
        await tester.tap(settingsButton.first);
      } else {
        await tester.tap(find.text('Settings').first);
      }
      await tester.pumpAndSettle();

      await tester.tap(find.text('Light').first);
      await tester.pumpAndSettle();
      expect(deps.settings.themeMode, ThemeMode.light);
      expect(
        Theme.of(
          tester.element(find.byType(MainShell, skipOffstage: false)),
        ).brightness,
        Brightness.light,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Dark').first);
      await tester.pumpAndSettle();
      expect(deps.settings.themeMode, ThemeMode.dark);
      expect(
        Theme.of(
          tester.element(find.byType(MainShell, skipOffstage: false)),
        ).brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();

      // Open Search tab and test intelligent queries ("fatiha" and "sleep")
      await tester.tap(find.descendant(of: dock, matching: find.text('Search')));
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'fatiha');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.textContaining('Faatiha'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.enterText(searchField, 'sleep');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.textContaining('Mulk'), findsWidgets);
      expect(tester.takeException(), isNull);

      deps.dispose();
    },
  );

  testWidgets(
    'SakinahApp opens Adhan screen from Home and toggles Arabic RTL / English LTR',
    (WidgetTester tester) async {
      final deps = await _createTestDeps();
      await _pumpAppReady(tester, deps);

      // Default language is English (LTR)
      expect(deps.settings.language, AppLanguage.en);
      expect(
        Directionality.of(tester.element(find.byType(MainShell))),
        TextDirection.ltr,
      );

      // Tap Home Adhan quick button -> opens SalatScreen with prayer schedule
      await tester.tap(find.byKey(const Key('home-quick-adhan')));
      await tester.pumpAndSettle();
      expect(find.byType(SalatScreen), findsOneWidget);
      expect(find.textContaining('Fajr'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();

      // Tap Home Quran Read quick button -> opens QuranReaderScreen
      await tester.tap(find.byKey(const Key('home-quick-read')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(QuranReaderScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();

      // Open Library -> Settings and toggle Arabic (RTL), then back to English (LTR)
      final dock = find.byKey(const Key('bottom-dock'));
      await tester.tap(find.descendant(of: dock, matching: find.text('Library')));
      await tester.pumpAndSettle();

      final settingsButton = find.byIcon(Icons.settings_outlined);
      if (settingsButton.evaluate().isNotEmpty) {
        await tester.tap(settingsButton.first);
      } else {
        await tester.tap(find.text('Settings').first);
      }
      await tester.pumpAndSettle();

      await tester.tap(find.text('العربية').first);
      await tester.pumpAndSettle();
      expect(deps.settings.language, AppLanguage.ar);
      expect(
        Directionality.of(
          tester.element(find.byType(MainShell, skipOffstage: false)),
        ),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('English').first);
      await tester.pumpAndSettle();
      expect(deps.settings.language, AppLanguage.en);
      expect(
        Directionality.of(
          tester.element(find.byType(MainShell, skipOffstage: false)),
        ),
        TextDirection.ltr,
      );
      expect(tester.takeException(), isNull);

      deps.dispose();
    },
  );

  testWidgets(
    'SakinahApp shows first-time onboarding (Language, City, Guest) before entering MainShell',
    (WidgetTester tester) async {
      final deps = await _createTestDeps(initialOnboardingCompleted: false);
      await _pumpAppReady(tester, deps);

      // Step 1: OnboardingScreen visible, MainShell not mounted yet
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);
      expect(deps.settings.onboardingCompleted, isFalse);

      // Switch to Arabic (RTL) then back to English (LTR)
      await tester.tap(find.text('العربية').first);
      await tester.pumpAndSettle();
      expect(deps.settings.language, AppLanguage.ar);
      expect(
        Directionality.of(tester.element(find.byType(OnboardingScreen))),
        TextDirection.rtl,
      );

      await tester.tap(find.text('English').first);
      await tester.pumpAndSettle();
      expect(deps.settings.language, AppLanguage.en);
      expect(
        Directionality.of(tester.element(find.byType(OnboardingScreen))),
        TextDirection.ltr,
      );

      // Advance to Step 2 (City & GPS)
      final continueStep1 = find.text('Continue').first;
      await tester.ensureVisible(continueStep1);
      await tester.pumpAndSettle();
      await tester.tap(continueStep1);
      await tester.pumpAndSettle();

      // Pick Makkah chip
      final makkah = find.text('Makkah').first;
      await tester.ensureVisible(makkah);
      await tester.pumpAndSettle();
      await tester.tap(makkah);
      await tester.pumpAndSettle();
      expect(deps.salat.city.id, 'makkah-sa');

      // Advance to Step 3 (Sign In / Guest)
      final continueStep2 = find.text('Continue').first;
      await tester.ensureVisible(continueStep2);
      await tester.pumpAndSettle();
      await tester.tap(continueStep2);
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue as Guest'), findsOneWidget);

      // Tap Continue as Guest -> transitions smoothly into MainShell
      final guestBtn = find.text('Continue as Guest');
      await tester.ensureVisible(guestBtn);
      await tester.pumpAndSettle();
      await tester.tap(guestBtn);
      await tester.pumpAndSettle();

      expect(deps.settings.onboardingCompleted, isTrue);
      expect(find.byType(MainShell), findsOneWidget);
      expect(tester.takeException(), isNull);

      deps.dispose();
    },
  );
}
