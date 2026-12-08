import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../models/audio_models.dart';

/// Tracks playback completion counts and enforces the ad cadence for free users:
/// - Long track (>= 3 minutes): show an ad immediately after 1 finished track.
/// - Short track (< 3 minutes): show an ad after 3 finished short tracks.
/// - Subscribed users: zero ads.
class AdService extends ChangeNotifier {
  AdService({this.skipNativeAds = false});

  static const int longTrackThresholdSeconds = 180;
  static const int shortTracksPerAd = 3;

  static const _androidTestInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const _iosTestInterstitialId =
      'ca-app-pub-3940256099942544/4411468910';

  final bool skipNativeAds;
  int _shortTracksCompleted = 0;
  int _adsShownCount = 0;
  InterstitialAd? _preloadedInterstitial;
  bool _loadingAd = false;

  int get shortTracksCompleted => _shortTracksCompleted;
  int get adsShownCount => _adsShownCount;
  int get shortTracksRemainingBeforeAd =>
      (shortTracksPerAd - _shortTracksCompleted).clamp(1, shortTracksPerAd);

  bool get _supportsNativeAds =>
      !skipNativeAds &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Determines whether [track] is treated as a long track (>= 180 seconds).
  bool isLongTrack(AudioTrack track, Duration observedDuration) {
    final effectiveSecs = observedDuration.inSeconds > 0
        ? observedDuration.inSeconds
        : track.durationSeconds;
    if (effectiveSecs > 0) {
      return effectiveSecs >= longTrackThresholdSeconds;
    }
    if (track.kind == AudioKind.quran && track.surahNumber != null) {
      final num = track.surahNumber!;
      // Al-Fatiha (1) and Juz Amma short Surahs (87..114) are typically < 3 mins.
      final isTypicallyShort = num == 1 || num >= 87;
      return !isTypicallyShort;
    }
    return false;
  }

  /// Updates counters after a track finishes and returns `true` if an ad is due.
  bool recordCompletedTrackAndCheckAd({
    required AudioTrack track,
    required Duration observedDuration,
    required bool isSubscribed,
  }) {
    if (isSubscribed) {
      _shortTracksCompleted = 0;
      notifyListeners();
      return false;
    }

    if (isLongTrack(track, observedDuration)) {
      _shortTracksCompleted = 0;
      _adsShownCount++;
      notifyListeners();
      return true;
    }

    _shortTracksCompleted++;
    if (_shortTracksCompleted >= shortTracksPerAd) {
      _shortTracksCompleted = 0;
      _adsShownCount++;
      notifyListeners();
      return true;
    }

    notifyListeners();
    return false;
  }

  void resetCounters() {
    _shortTracksCompleted = 0;
    notifyListeners();
  }

  /// Preloads an AdMob interstitial on mobile platforms so playback stays snappy.
  void preloadInterstitial() {
    if (!_supportsNativeAds || _preloadedInterstitial != null || _loadingAd) {
      return;
    }
    final unitId = defaultTargetPlatform == TargetPlatform.iOS
        ? const String.fromEnvironment(
            'ADMOB_IOS_INTERSTITIAL_ID',
            defaultValue: _iosTestInterstitialId,
          )
        : const String.fromEnvironment(
            'ADMOB_ANDROID_INTERSTITIAL_ID',
            defaultValue: _androidTestInterstitialId,
          );

    _loadingAd = true;
    InterstitialAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _preloadedInterstitial = ad;
          _loadingAd = false;
        },
        onAdFailedToLoad: (_) {
          _preloadedInterstitial = null;
          _loadingAd = false;
        },
      ),
    );
  }

  /// Attempts to display a preloaded native AdMob interstitial.
  /// Returns `true` if native ad was presented and dismissed, `false` to use in-app overlay.
  Future<bool> showNativeInterstitialIfReady() async {
    final ad = _preloadedInterstitial;
    if (!_supportsNativeAds || ad == null) {
      preloadInterstitial();
      return false;
    }
    _preloadedInterstitial = null;
    final completer = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (closed) {
        closed.dispose();
        preloadInterstitial();
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (failed, _) {
        failed.dispose();
        preloadInterstitial();
        if (!completer.isCompleted) completer.complete(false);
      },
    );
    await ad.show();
    return completer.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () => true,
    );
  }

  @override
  void dispose() {
    _preloadedInterstitial?.dispose();
    super.dispose();
  }
}
