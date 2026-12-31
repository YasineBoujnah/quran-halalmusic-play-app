import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_app/models/audio_models.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/download_access_service.dart';
import 'package:quran_app/services/download_service.dart';
import 'package:quran_app/services/storage_service.dart';

class FakeAudioBackend implements AudioBackend {
  final positionController = StreamController<Duration>.broadcast();
  final durationController = StreamController<Duration>.broadcast();
  final stateController = StreamController<PlayerState>.broadcast();
  final completeController = StreamController<void>.broadcast();

  final List<String> playedUrls = [];
  final List<String> playedFiles = [];
  final List<Duration> seekPositions = [];
  bool throwOnPlay = false;
  bool paused = false;
  bool stopped = false;
  double lastRate = 1.0;

  @override
  Stream<Duration> get onPositionChanged => positionController.stream;

  @override
  Stream<Duration> get onDurationChanged => durationController.stream;

  @override
  Stream<PlayerState> get onPlayerStateChanged => stateController.stream;

  @override
  Stream<void> get onPlayerComplete => completeController.stream;

  @override
  Future<void> playUrl(String url) async {
    if (throwOnPlay) throw Exception('network offline');
    paused = false;
    stopped = false;
    playedUrls.add(url);
    stateController.add(PlayerState.playing);
  }

  @override
  Future<void> playFile(String filePath) async {
    if (throwOnPlay) throw Exception('file unreadable');
    paused = false;
    stopped = false;
    playedFiles.add(filePath);
    stateController.add(PlayerState.playing);
  }

  @override
  Future<void> pause() async {
    paused = true;
    stateController.add(PlayerState.paused);
  }

  @override
  Future<void> resume() async {
    paused = false;
    stateController.add(PlayerState.playing);
  }

  @override
  Future<void> stop() async {
    stopped = true;
    stateController.add(PlayerState.stopped);
  }

  @override
  Future<void> seek(Duration position) async {
    seekPositions.add(position);
    positionController.add(position);
  }

  @override
  Future<void> setPlaybackRate(double rate) async {
    lastRate = rate;
  }

  @override
  Future<void> dispose() async {
    await positionController.close();
    await durationController.close();
    await stateController.close();
    await completeController.close();
  }
}

void main() {
  const track1 = AudioTrack(
    id: 'quran:yasser-dosari:1',
    title: '1. Surah Al-Faatiha',
    subtitle: 'The Opening • 7 Ayahs',
    artist: 'Yasser Al-Dosari',
    kind: AudioKind.quran,
    streamUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/001.mp3',
    accentHex: 0xFF10B981,
  );
  const track2 = AudioTrack(
    id: 'halal:assalamu-alayka-ar',
    title: 'Assalamu Alayka (Arabic Vocal)',
    subtitle: 'Vocal-Only Nasheed',
    artist: 'Maher Zain',
    kind: AudioKind.halalMusic,
    streamUrl: 'https://example.com/assalamu.mp3',
    accentHex: 0xFFD4AF37,
    durationSeconds: 199,
  );

  group('AudioPlayerService', () {
    test('plays track, advances queue, toggles pause and repeat', () async {
      final backend = FakeAudioBackend();
      final storage = StorageService(skipPrefsInit: true);
      await storage.init();

      final service = AudioPlayerService(
        backend: backend,
        storage: storage,
        enableBackgroundService: false,
      );
      await service.playTrack(track1, contextQueue: const [track1, track2]);

      expect(service.currentTrack?.id, track1.id);
      expect(service.isPlaying, isTrue);
      expect(backend.playedUrls.last, track1.streamUrl);
      expect(storage.recentTracks.first.id, track1.id);

      await service.togglePlayPause();
      expect(service.isPlaying, isFalse);

      await service.togglePlayPause();
      expect(service.isPlaying, isTrue);

      await service.playNext();
      expect(service.currentTrack?.id, track2.id);
      expect(service.duration.inSeconds, 199);

      service.cycleRepeatMode();
      expect(service.repeatMode, PlayerRepeatMode.all);
      await service.playNext();
      expect(service.currentTrack?.id, track1.id);

      await service.setSpeed(1.25);
      expect(backend.lastRate, 1.25);

      service.dispose();
    });

    test(
      'sets friendly error message when stream fails and recovers on retry',
      () async {
        final backend = FakeAudioBackend()..throwOnPlay = true;
        final service = AudioPlayerService(
          backend: backend,
          enableBackgroundService: false,
        );

        await service.playTrack(track1);
        expect(service.isPlaying, isFalse);
        expect(service.errorMessage, isNotNull);

        backend.throwOnPlay = false;
        await service.retryCurrent();
        expect(service.isPlaying, isTrue);
        expect(service.errorMessage, isNull);

        service.dispose();
      },
    );

    test('marks a track completed when playback reaches its end', () async {
      final backend = FakeAudioBackend();
      final storage = StorageService(skipPrefsInit: true);
      await storage.init();
      final service = AudioPlayerService(
        backend: backend,
        storage: storage,
        enableBackgroundService: false,
      );

      await service.playTrack(track1);
      backend.completeController.add(null);
      await Future<void>.delayed(Duration.zero);

      expect(storage.isCompleted(track1.id), isTrue);
      service.dispose();
    });

    test('restores the saved queue and exact playback position', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.init();
      final firstBackend = FakeAudioBackend();
      final firstSession = AudioPlayerService(
        backend: firstBackend,
        storage: storage,
        enableBackgroundService: false,
      );
      await firstSession.playTrack(
        track1,
        contextQueue: const [track1, track2],
      );
      firstBackend.positionController.add(const Duration(seconds: 43));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await storage.savePlaybackCheckpoint(
        queue: firstSession.queue,
        currentIndex: firstSession.currentIndex,
        position: firstSession.position,
      );
      firstSession.dispose();

      final restoredStorage = StorageService();
      await restoredStorage.init();
      final restoredBackend = FakeAudioBackend();
      final restoredSession = AudioPlayerService(
        backend: restoredBackend,
        storage: restoredStorage,
        enableBackgroundService: false,
      );
      await restoredSession.restoreLastSession();

      expect(restoredSession.currentTrack?.id, track1.id);
      expect(restoredSession.queue, hasLength(2));
      expect(restoredSession.position, const Duration(seconds: 43));

      await restoredSession.togglePlayPause();
      expect(restoredBackend.playedUrls.single, track1.streamUrl);
      expect(
        restoredBackend.seekPositions,
        contains(const Duration(seconds: 43)),
      );

      restoredSession.dispose();
    });

    test(
      'plays local offline file when downloaded via DownloadService',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'noorify_dl_test',
        );
        final fakeMp3 = File('${tempDir.path}${Platform.pathSeparator}001.mp3');
        await fakeMp3.writeAsBytes([1, 2, 3, 4]);

        final downloads = DownloadService(skipPrefsInit: true);
        await downloads.init();
        downloads.debugRegisterDownload(track1, fakeMp3.path);

        final backend = FakeAudioBackend();
        final service = AudioPlayerService(
          backend: backend,
          downloads: downloads,
          enableBackgroundService: false,
        );

        await service.playTrack(track1);
        expect(service.playingOfflineFile, isTrue);
        expect(backend.playedFiles.single, fakeMp3.path);
        expect(backend.playedUrls, isEmpty);

        service.dispose();
        downloads.dispose();
        await tempDir.delete(recursive: true);
      },
    );

    test(
      'requires download authorization before downloading a track',
      () async {
        final access = DownloadAccessService(
          skipInitialization: true,
          skipPrefsInit: true,
        );
        await access.init();
        final downloads = DownloadService(skipPrefsInit: true, access: access);
        await downloads.init();

        final downloaded = await downloads.downloadTrack(track1);

        expect(downloaded, isFalse);
        expect(downloads.lastError, contains('Subscribe to Sakinah Plus'));
        expect(downloads.isDownloaded(track1.id), isFalse);

        await access.activatePreviewSubscription();
        expect(await access.authorizeDownload(), isTrue);

        access.dispose();
        downloads.dispose();
      },
    );

    test(
      'position ticks update positionNotifier without firing full ChangeNotifier rebuilds',
      () async {
        final backend = FakeAudioBackend();
        final service = AudioPlayerService(
          backend: backend,
          enableBackgroundService: false,
        );
        await service.playTrack(track1);

        var listenerCalls = 0;
        service.addListener(() => listenerCalls++);

        backend.positionController.add(const Duration(seconds: 1));
        backend.positionController.add(const Duration(seconds: 2));
        backend.positionController.add(const Duration(seconds: 3));
        await Future<void>.delayed(Duration.zero);

        expect(service.position, const Duration(seconds: 3));
        expect(service.positionNotifier.value, const Duration(seconds: 3));
        expect(listenerCalls, 0);

        service.dispose();
      },
    );
  });
}
