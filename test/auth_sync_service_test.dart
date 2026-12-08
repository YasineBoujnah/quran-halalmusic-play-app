import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_app/models/audio_models.dart';
import 'package:quran_app/services/auth_sync_service.dart';
import 'package:quran_app/services/storage_service.dart';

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
    test('signs in, exports sync code, and restores onto second device storage',
        () async {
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
      await sourceAuth.signIn(displayName: 'Yassine', email: 'y@example.com');

      expect(sourceAuth.isSignedIn, isTrue);
      expect(sourceAuth.account?.displayName, 'Yassine');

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
  });
}
