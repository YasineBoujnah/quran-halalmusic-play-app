import 'package:flutter/foundation.dart';

/// Centralized configuration for Google AdMob and Google Play / App Store Billing.
///
/// Replace the fallback unit IDs below (or pass via `--dart-define=...`)
/// with your live AdMob IDs from https://admob.google.com before publishing.
/// For Android AdMob App ID, set `admobAppId` in `android/gradle.properties`.
class MonetizationConfig {
  MonetizationConfig._();

  // Google Play Console / App Store Connect Subscription Product IDs
  static const String monthlyProductId = 'noorify_plus_monthly';
  static const String yearlyProductId = 'noorify_plus_yearly';

  // Official Google AdMob Test Unit IDs (safe for development/testing)
  static const String androidTestInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String androidTestRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String iosTestInterstitialId =
      'ca-app-pub-3940256099942544/4411468910';
  static const String iosTestRewardedId =
      'ca-app-pub-3940256099942544/1712485313';

  // Live production AdMob IDs (Noorify Android — yassineboujnah567@gmail.com).
  // Used automatically in release builds; debug builds stay on safe Google test ads
  // (preventing AdMob self-click account suspension) unless USE_LIVE_ADMOB_IN_DEBUG=true.
  static const String androidAppId = 'ca-app-pub-3984560152362064~4730795803';
  static const String _defaultAndroidInterstitialId =
      'ca-app-pub-3984560152362064/6289564687';
  static const String _defaultAndroidRewardedId =
      'ca-app-pub-3984560152362064/7530494161';
  static const String _defaultIosInterstitialId = iosTestInterstitialId;
  static const String _defaultIosRewardedId = iosTestRewardedId;

  static const bool _useLiveAdsInDebug = bool.fromEnvironment(
    'USE_LIVE_ADMOB_IN_DEBUG',
    defaultValue: false,
  );

  static bool get _serveLiveAdUnits => kReleaseMode || _useLiveAdsInDebug;

  static String get interstitialAdUnitId {
    if (kIsWeb) return '';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        _serveLiveAdUnits
            ? const String.fromEnvironment(
                'ADMOB_ANDROID_INTERSTITIAL_ID',
                defaultValue: _defaultAndroidInterstitialId,
              )
            : androidTestInterstitialId,
      TargetPlatform.iOS =>
        _serveLiveAdUnits
            ? const String.fromEnvironment(
                'ADMOB_IOS_INTERSTITIAL_ID',
                defaultValue: _defaultIosInterstitialId,
              )
            : iosTestInterstitialId,
      _ => '',
    };
  }

  static String get rewardedAdUnitId {
    if (kIsWeb) return '';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        _serveLiveAdUnits
            ? const String.fromEnvironment(
                'ADMOB_ANDROID_REWARDED_ID',
                defaultValue: _defaultAndroidRewardedId,
              )
            : androidTestRewardedId,
      TargetPlatform.iOS =>
        _serveLiveAdUnits
            ? const String.fromEnvironment(
                'ADMOB_IOS_REWARDED_ID',
                defaultValue: _defaultIosRewardedId,
              )
            : iosTestRewardedId,
      _ => '',
    };
  }

  static bool get hasProductionAndroidInterstitial =>
      _defaultAndroidInterstitialId != androidTestInterstitialId;

  static bool get hasProductionAndroidRewarded =>
      _defaultAndroidRewardedId != androidTestRewardedId;

  static bool get hasProductionAdUnits =>
      hasProductionAndroidInterstitial && hasProductionAndroidRewarded;

  static bool get usingTestAdUnits =>
      interstitialAdUnitId == androidTestInterstitialId ||
      interstitialAdUnitId == iosTestInterstitialId ||
      rewardedAdUnitId == androidTestRewardedId ||
      rewardedAdUnitId == iosTestRewardedId;
}
