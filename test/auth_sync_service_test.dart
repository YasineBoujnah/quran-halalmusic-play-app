import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_app/models/audio_models.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/download_access_service.dart';
import 'package:quran_app/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGoogleAccount implements GoogleSignInAccount {
  _FakeGoogleAccount({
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

class _FakeGoogleSignIn implements GoogleSignIn {
  _FakeGoogleSignIn(this.accountToReturn);

  final GoogleSignInAccount accountToReturn;
  String? initializedServerClientId;
  bool signedOut = false;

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
  Future<void> signOut() async {
    signedOut = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const sampleTrack = AudioTrack(
    id: 'quran:yasser-dosari:18',
    title: '18. Surah Al-Kahf',
    subtitle: 'The Cave • 110 Ayahs',
    artist: 'Yasser Al-Dosari',
    kind: AudioKind.quran,
    streamUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/018.mp3',
    accentHex: 0xFF10B981,
  );

  group('AuthSyncService', () {
    test('exports sync code and restores onto second device storage', () async {
      final sourceStorage = StorageService(skipPrefsInit: true);
      await sourceStorage.init();
      await sourceStorage.toggleLike(sampleTrack);
      final pl = await sourceStorage.createPlaylist('Friday Reflections');
      await sourceStorage.addTrackToPlaylist(pl.id, sampleTrack.id);

      final sourceAuth = AuthSyncService(
        storage: sourceStorage,
        skipPrefsInit: true,
      );
      await sourceAuth.init();

      expect(sourceAuth.isSignedIn, isFalse);

      final code = sourceAuth.exportSyncCode();
      expect(code, startsWith('NOORIFY-SYNC:'));

      // Restore onto fresh target device
      final targetStorage = StorageService(skipPrefsInit: true);
      await targetStorage.init();
      final targetAuth = AuthSyncService(
        storage: targetStorage,
        skipPrefsInit: true,
      );
      await targetAuth.init();

      final restored = await targetAuth.importSyncCode(code);
      expect(restored, isTrue);
      expect(targetStorage.isLiked(sampleTrack.id), isTrue);
      expect(targetStorage.customPlaylists.single.name, 'Friday Reflections');
      expect(
        targetStorage.customPlaylists.single.trackIds,
        contains(sampleTrack.id),
      );
    });

    test('syncs snapshot via custom REST endpoint when configured', () async {
      String? capturedMethod;
      String? capturedAuthHeader;

      final mockClient = MockClient((request) async {
        capturedMethod = request.method;
        capturedAuthHeader = request.headers['Authorization'];
        return http.Response('{"ok":true}', 200);
      });

      final storage = StorageService(skipPrefsInit: true);
      await storage.init();
      final auth = AuthSyncService(
        storage: storage,
        client: mockClient,
        skipPrefsInit: true,
      );
      await auth.init();

      await auth.configureEndpoint(
        endpointUrl: 'https://example.com/sync/user1.json',
        apiKey: 'secret-token',
        autoSync: true,
      );
      await auth.syncNow();

      expect(capturedMethod, 'PUT');
      expect(capturedAuthHeader, 'Bearer secret-token');
      expect(auth.statusMessage, 'Synced to cloud endpoint');
      expect(auth.lastSyncedAt, isNotNull);
    });

    test(
      'supports Google OAuth sign-in importing photoUrl, displayName, and email without Firebase',
      () async {
        final fakeGoogle = _FakeGoogleSignIn(
          _FakeGoogleAccount(
            id: 'google-123',
            email: 'yassineboujnah567@gmail.com',
            displayName: 'Yassine Boujnah',
            photoUrl: 'https://lh3.googleusercontent.com/a/avatar.png',
          ),
        );

        final storage = StorageService(skipPrefsInit: true);
        await storage.init();
        final auth = AuthSyncService(
          storage: storage,
          skipPrefsInit: true,
          googleSignIn: fakeGoogle,
        );
        await auth.init();
        await auth.setGoogleServerClientId('123-abc.apps.googleusercontent.com');

        await auth.signInWithGoogle();

        expect(
          fakeGoogle.initializedServerClientId,
          '123-abc.apps.googleusercontent.com',
        );
        expect(auth.isSignedIn, isTrue);
        expect(auth.googleIdToken, 'fake-id-token');
        expect(auth.account?.displayName, 'Yassine Boujnah');
        expect(auth.account?.email, 'yassineboujnah567@gmail.com');
        expect(
          auth.account?.photoUrl,
          'https://lh3.googleusercontent.com/a/avatar.png',
        );

        await auth.signOut();
        expect(fakeGoogle.signedOut, isTrue);
        expect(auth.isSignedIn, isFalse);
        expect(auth.googleIdToken, isNull);
      },
    );

    test(
      'DownloadAccessService activates and revokes Sakinah Plus from remote /api/app/sync',
      () async {
        var activeOnServer = true;
        String? capturedToken;

        final mockClient = MockClient((request) async {
          expect(request.url.path, '/api/app/sync');
          final body = request.body;
          if (body.contains('fake-id-token')) {
            capturedToken = 'fake-id-token';
          }
          if (activeOnServer) {
            return http.Response(
              '{"ok":true,"synced":true,"suspended":false,"subscription":{"active":true,"productId":"noorify_plus_yearly","status":"SUBSCRIPTION_STATE_ACTIVE","store":"Admin Grant","renewsAt":"2027-12-31"}}',
              200,
            );
          }
          return http.Response(
            '{"ok":true,"synced":true,"suspended":false,"subscription":{"active":false}}',
            200,
          );
        });

        final access = DownloadAccessService(
          skipInitialization: true,
          skipPrefsInit: true,
          httpClient: mockClient,
        );
        await access.init();
        expect(access.hasSubscription, isFalse);

        final suspended = await access.syncRemoteEntitlement(
          email: 'yassineboujnah567@gmail.com',
          idToken: 'fake-id-token',
        );
        expect(suspended, isFalse);
        expect(capturedToken, 'fake-id-token');
        expect(access.hasSubscription, isTrue);
        expect(access.activePlanId, 'noorify_plus_yearly');
        expect(access.subscriptionSourceLabel, 'Admin Grant');
        expect(await access.authorizeDownload(), isTrue);

        // Revoking on server locks downloads again
        activeOnServer = false;
        await access.syncRemoteEntitlement(
          email: 'yassineboujnah567@gmail.com',
          idToken: 'fake-id-token',
        );
        expect(access.hasSubscription, isFalse);
        expect(await access.authorizeDownload(), isFalse);
      },
    );

    test('deletes account and clears local user library data', () async {
      final storage = StorageService(skipPrefsInit: true);
      await storage.init();
      await storage.toggleLike(sampleTrack);
      await storage.createPlaylist('My Playlist');

      final auth = AuthSyncService(storage: storage, skipPrefsInit: true);
      await auth.init();
      await auth.registerWithEmail(
        displayName: 'Yassine',
        email: 'yassine@example.com',
        password: 'password123',
      );
      expect(auth.isSignedIn, isTrue);
      expect(storage.likedIds, isNotEmpty);
      expect(storage.customPlaylists, isNotEmpty);

        await auth.deleteAccount(clearLocalLibrary: true);
        expect(auth.isSignedIn, isFalse);
        expect(auth.account, isNull);
        expect(storage.likedIds, isEmpty);
        expect(storage.customPlaylists, isEmpty);
      },
    );

    test(
      'retries Google Sign-In once after stale Android reauth [16] error',
      () async {
        final retryingGoogle = _RetryingGoogleSignIn(
          _FakeGoogleAccount(
            id: 'google-retry-1',
            email: 'yassineboujnah567@gmail.com',
            displayName: 'Yassine Boujnah',
            photoUrl: null,
          ),
        );

        final storage = StorageService(skipPrefsInit: true);
        await storage.init();
        final auth = AuthSyncService(
          storage: storage,
          skipPrefsInit: true,
          googleSignIn: retryingGoogle,
        );
        await auth.init();

        await auth.signInWithGoogle();
        expect(retryingGoogle.attempts, 2);
        expect(retryingGoogle.signedOut, isTrue);
        expect(auth.isSignedIn, isTrue);
        expect(auth.account?.email, 'yassineboujnah567@gmail.com');
      },
    );

    test(
      'restores persisted Google account session across app restarts without re-login',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage1 = StorageService(skipPrefsInit: true);
        await storage1.init();
        final fakeGoogle = _FakeGoogleSignIn(
          _FakeGoogleAccount(
            id: 'google-persist-1',
            email: 'yassineboujnah567@gmail.com',
            displayName: 'Yassine Boujnah',
            photoUrl: null,
          ),
        );
        final first = AuthSyncService(
          storage: storage1,
          googleSignIn: fakeGoogle,
        );
        await first.init();
        await first.signInWithGoogle();
        expect(first.isSignedIn, isTrue);

        // Fresh AuthSyncService instance simulates cold app restart
        final storage2 = StorageService(skipPrefsInit: true);
        await storage2.init();
        final second = AuthSyncService(
          storage: storage2,
          googleSignIn: fakeGoogle,
        );
        await second.init();
        expect(second.isSignedIn, isTrue);
        expect(second.account?.email, 'yassineboujnah567@gmail.com');
        expect(second.account?.id, 'google-google-persist-1');
      },
    );

    test(
      'restoring persisted Google account on init makes zero Credential Manager calls',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage1 = StorageService(skipPrefsInit: true);
        await storage1.init();
        final spyGoogle = _SpyGoogleSignIn(
          _FakeGoogleAccount(
            id: 'google-no-popup-1',
            email: 'yassineboujnah567@gmail.com',
            displayName: 'Yassine Boujnah',
            photoUrl: null,
          ),
        );

        final first = AuthSyncService(
          storage: storage1,
          googleSignIn: spyGoogle,
        );
        await first.init();
        await first.signInWithGoogle();
        expect(spyGoogle.authenticateCalls, 1);

        // Reset counters to simulate fresh cold launch with cached account
        spyGoogle.authenticateCalls = 0;
        spyGoogle.lightweightAuthCalls = 0;

        final storage2 = StorageService(skipPrefsInit: true);
        await storage2.init();
        final second = AuthSyncService(
          storage: storage2,
          googleSignIn: spyGoogle,
        );
        await second.init();
        final token = await second.refreshGoogleIdTokenSilently();

        expect(second.isSignedIn, isTrue);
        expect(second.account?.email, 'yassineboujnah567@gmail.com');
        expect(token, isNull);
        expect(spyGoogle.authenticateCalls, 0);
        expect(spyGoogle.lightweightAuthCalls, 0);
      },
    );
  });
}

class _SpyGoogleSignIn extends _FakeGoogleSignIn {
  _SpyGoogleSignIn(super.accountToReturn);

  int authenticateCalls = 0;
  int lightweightAuthCalls = 0;

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const <String>[],
  }) async {
    authenticateCalls++;
    return super.authenticate(scopeHint: scopeHint);
  }

  @override
  Future<GoogleSignInAccount?>? attemptLightweightAuthentication({
    bool reportAllExceptions = false,
  }) {
    lightweightAuthCalls++;
    return Future<GoogleSignInAccount?>.value(accountToReturn);
  }
}

class _RetryingGoogleSignIn extends _FakeGoogleSignIn {
  _RetryingGoogleSignIn(super.accountToReturn);

  int attempts = 0;

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const <String>[],
  }) async {
    attempts++;
    if (attempts == 1) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
        description: '[16] Account reauth failed.',
      );
    }
    return accountToReturn;
  }
}
