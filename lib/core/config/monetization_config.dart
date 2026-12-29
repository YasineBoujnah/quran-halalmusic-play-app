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

  // Production defaults — paste your live AdMob Ad Unit IDs here or pass via --dart-define
  static const String _defaultAndroidInterstitialId = androidTestInterstitialId;
  static const String _defaultAndroidRewardedId = androidTestRewardedId;
  static const String _defaultIosInterstitialId = iosTestInterstitialId;
  static const String _defaultIosRewardedId = iosTestRewardedId;

  static String get interstitialAdUnitId {
    if (kIsWeb) return '';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => const String.fromEnvironment(
          'ADMOB_ANDROID_INTERSTITIAL_ID',
          defaultValue: _defaultAndroidInterstitialId,
        ),
      TargetPlatform.iOS => const String.fromEnvironment(
          'ADMOB_IOS_INTERSTITIAL_ID',
          defaultValue: _defaultIosInterstitialId,
        ),
      _ => '',
    };
  }

  static String get rewardedAdUnitId {
    if (kIsWeb) return '';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => const String.fromEnvironment(
          'ADMOB_ANDROID_REWARDED_ID',
          defaultValue: _defaultAndroidRewardedId,
        ),
      TargetPlatform.iOS => const String.fromEnvironment(
          'ADMOB_IOS_REWARDED_ID',
          defaultValue: _defaultIosRewardedId,
        ),
      _ => '',
    };
  }

  static bool get usingTestAdUnits =>
      interstitialAdUnitId == androidTestInterstitialId ||
      interstitialAdUnitId == iosTestInterstitialId ||
      rewardedAdUnitId == androidTestRewardedId ||
      rewardedAdUnitId == iosTestRewardedId;
}
