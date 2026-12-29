import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/config/monetization_config.dart';
import 'package:quran_app/models/audio_models.dart';
import 'package:quran_app/services/ad_service.dart';
import 'package:quran_app/services/audio_player_service.dart';
import 'package:quran_app/services/download_access_service.dart';

import 'audio_player_service_test.dart';

void main() {
  const shortTrack = AudioTrack(
    id: 'quran:yasser-dosari:112',
    title: '112. Surah Al-Ikhlaas',
    subtitle: 'Sincerity • 4 Ayahs',
    artist: 'Yasser Al-Dosari',
    kind: AudioKind.quran,
    streamUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/112.mp3',
    accentHex: 0xFF10B981,
    surahNumber: 112,
    durationSeconds: 30,
  );

  const longTrack = AudioTrack(
    id: 'quran:yasser-dosari:18',
    title: '18. Surah Al-Kahf',
    subtitle: 'The Cave • 110 Ayahs',
    artist: 'Yasser Al-Dosari',
    kind: AudioKind.quran,
    streamUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/018.mp3',
    accentHex: 0xFF10B981,
    surahNumber: 18,
    durationSeconds: 1200,
  );

  group('AdService cadence rules', () {
    test('triggers ad immediately after 1 long track for free user', () {
      final ads = AdService(skipNativeAds: true);

      final due = ads.recordCompletedTrackAndCheckAd(
        track: longTrack,
        observedDuration: const Duration(minutes: 20),
        isSubscribed: false,
      );

      expect(due, isTrue);
      expect(ads.adsShownCount, 1);
      expect(ads.shortTracksCompleted, 0);
    });

    test('triggers ad only after 3 finished short tracks for free user', () {
      final ads = AdService(skipNativeAds: true);

      expect(
        ads.recordCompletedTrackAndCheckAd(
          track: shortTrack,
          observedDuration: const Duration(seconds: 30),
          isSubscribed: false,
        ),
        isFalse,
      );
      expect(ads.shortTracksCompleted, 1);

      expect(
        ads.recordCompletedTrackAndCheckAd(
          track: shortTrack,
          observedDuration: const Duration(seconds: 30),
          isSubscribed: false,
        ),
        isFalse,
      );
      expect(ads.shortTracksCompleted, 2);

      expect(
        ads.recordCompletedTrackAndCheckAd(
          track: shortTrack,
          observedDuration: const Duration(seconds: 30),
          isSubscribed: false,
        ),
        isTrue,
      );
      expect(ads.shortTracksCompleted, 0);
      expect(ads.adsShownCount, 1);
    });

    test('never triggers ads when user has active subscription', () {
      final ads = AdService(skipNativeAds: true);

      expect(
        ads.recordCompletedTrackAndCheckAd(
          track: longTrack,
          observedDuration: const Duration(minutes: 15),
          isSubscribed: true,
        ),
        isFalse,
      );

      for (var i = 0; i < 5; i++) {
        expect(
          ads.recordCompletedTrackAndCheckAd(
            track: shortTrack,
            observedDuration: const Duration(seconds: 25),
            isSubscribed: true,
          ),
          isFalse,
        );
      }
      expect(ads.adsShownCount, 0);
    });
  });

  group('AudioPlayerService ad break pause & resume', () {
    test('pauses queue for ad break after long track and resumes on complete',
        () async {
      final backend = FakeAudioBackend();
      final ads = AdService(skipNativeAds: true);
      final access = DownloadAccessService(
        skipInitialization: true,
        skipPrefsInit: true,
      );
      await access.init();

      final player = AudioPlayerService(
        backend: backend,
        ads: ads,
        downloadAccess: access,
        enableBackgroundService: false,
      );

      await player.playTrack(
        longTrack,
        contextQueue: const [longTrack, shortTrack],
      );
      expect(player.currentTrack?.id, longTrack.id);

      await player.handleTrackCompleteForTest();
      expect(player.pendingAdBreak, isTrue);
      expect(player.currentTrack?.id, longTrack.id);

      await player.completeAdBreak();
      expect(player.pendingAdBreak, isFalse);
      expect(player.currentTrack?.id, shortTrack.id);

      player.dispose();
      access.dispose();
      ads.dispose();
    });

    test('skips ad break after long track once subscribed', () async {
      final backend = FakeAudioBackend();
      final ads = AdService(skipNativeAds: true);
      final access = DownloadAccessService(
        skipInitialization: true,
        skipPrefsInit: true,
      );
      await access.init();
      await access.activatePreviewSubscription();

      final player = AudioPlayerService(
        backend: backend,
        ads: ads,
        downloadAccess: access,
        enableBackgroundService: false,
      );

      await player.playTrack(
        longTrack,
        contextQueue: const [longTrack, shortTrack],
      );
      await player.handleTrackCompleteForTest();

      expect(player.pendingAdBreak, isFalse);
      expect(player.currentTrack?.id, shortTrack.id);

      player.dispose();
      access.dispose();
      ads.dispose();
    });
  });

  group('MonetizationConfig', () {
    test('defines Play Console monthly/yearly IDs and safe debug AdMob routing', () {
      expect(MonetizationConfig.monthlyProductId, 'noorify_plus_monthly');
      expect(MonetizationConfig.yearlyProductId, 'noorify_plus_yearly');
      expect(
        MonetizationConfig.androidAppId,
        'ca-app-pub-3984560152362064~4730795803',
      );
      expect(MonetizationConfig.hasProductionAdUnits, isTrue);
      // Debug/test builds stay on Google's official test ad units to protect the AdMob account
      expect(MonetizationConfig.usingTestAdUnits, isTrue);
    });
  });
}
