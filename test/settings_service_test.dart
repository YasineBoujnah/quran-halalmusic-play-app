import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/l10n/app_strings.dart';
import 'package:quran_app/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('defaults match Sakinah contract', () async {
    final settings = SettingsService(skipPrefsInit: true);
    expect(settings.initialized, isFalse);

    await settings.init();

    expect(settings.initialized, isTrue);
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.glassEnabled, isTrue);
    expect(settings.preferredReciterId, 'yasser-dosari');
    expect(settings.autoPlayNext, isTrue);
    expect(settings.hapticsEnabled, isTrue);
    expect(settings.audioQuality, AudioQualityPref.high);
    expect(settings.language, AppLanguage.en);
    expect(settings.recentSearches, isEmpty);
    expect(settings.sleepTimerMinutes, isNull);
    expect(settings.sleepTimerRemaining, isNull);

    settings.dispose();
  });

  test('persists preferences across instances via SharedPreferences', () async {
    final first = SettingsService();
    await first.init();

    var notifyCount = 0;
    first.addListener(() => notifyCount++);

    await first.setThemeMode(ThemeMode.light);
    await first.setGlassEnabled(false);
    await first.setPreferredReciterId('mishary-alafasy');
    await first.setAutoPlayNext(false);
    await first.setHapticsEnabled(false);
    await first.setAudioQuality(AudioQualityPref.standard);
    await first.setLanguage(AppLanguage.ar);
    await first.addRecentSearch('Fatiha');
    await first.addRecentSearch('Yasin');

    expect(notifyCount, 9);

    // Reload from persisted SharedPreferences
    final second = SettingsService();
    await second.init();

    expect(second.themeMode, ThemeMode.light);
    expect(second.glassEnabled, isFalse);
    expect(second.preferredReciterId, 'mishary-alafasy');
    expect(second.autoPlayNext, isFalse);
    expect(second.hapticsEnabled, isFalse);
    expect(second.audioQuality, AudioQualityPref.standard);
    expect(second.language, AppLanguage.ar);
    expect(second.recentSearches, ['Yasin', 'Fatiha']);

    first.dispose();
    second.dispose();
  });

  test('recentSearches trims, deduplicates case-insensitively, caps at 10, removes and clears', () async {
    final settings = SettingsService(skipPrefsInit: true);
    await settings.init();

    await settings.addRecentSearch('   ');
    expect(settings.recentSearches, isEmpty);

    await settings.addRecentSearch('Fatiha');
    await settings.addRecentSearch('Al-Kahf');
    await settings.addRecentSearch('fatiha');
    expect(settings.recentSearches, ['fatiha', 'Al-Kahf']);

    for (var i = 1; i <= 12; i++) {
      await settings.addRecentSearch('Query $i');
    }
    expect(settings.recentSearches.length, 10);
    expect(settings.recentSearches.first, 'Query 12');
    expect(settings.recentSearches.last, 'Query 3');

    await settings.removeRecentSearch('query 11');
    expect(settings.recentSearches.contains('Query 11'), isFalse);
    expect(settings.recentSearches.length, 9);

    await settings.clearRecentSearches();
    expect(settings.recentSearches, isEmpty);

    settings.dispose();
  });

  test('language defaults to English, switches to Arabic, and persists', () async {
    final first = SettingsService();
    await first.init();
    expect(first.language, AppLanguage.en);
    expect(first.language.isArabic, isFalse);
    expect(first.language.code, 'en');

    await first.setLanguage(AppLanguage.ar);
    expect(first.language, AppLanguage.ar);
    expect(first.language.isArabic, isTrue);
    expect(first.language.code, 'ar');

    // No-op when unchanged
    var notified = false;
    first.addListener(() => notified = true);
    await first.setLanguage(AppLanguage.ar);
    expect(notified, isFalse);

    final second = SettingsService();
    await second.init();
    expect(second.language, AppLanguage.ar);
    expect(AppStrings(second.language).textDirection, TextDirection.rtl);
    expect(AppStrings(second.language).pick('Settings', 'الإعدادات'), 'الإعدادات');

    await second.setLanguage(AppLanguage.en);
    final third = SettingsService();
    await third.init();
    expect(third.language, AppLanguage.en);
    expect(AppStrings(third.language).textDirection, TextDirection.ltr);
    expect(AppStrings(third.language).pick('Settings', 'الإعدادات'), 'Settings');

    first.dispose();
    second.dispose();
    third.dispose();
  });

  test('onboardingCompleted defaults and persists accurately', () async {
    // Fresh SharedPreferences defaults to false
    final fresh = SettingsService();
    await fresh.init();
    expect(fresh.onboardingCompleted, isFalse);

    await fresh.setOnboardingCompleted(true);
    expect(fresh.onboardingCompleted, isTrue);

    final reloaded = SettingsService();
    await reloaded.init();
    expect(reloaded.onboardingCompleted, isTrue);

    // skipPrefsInit: true defaults to true for legacy unit/widget tests
    final skipped = SettingsService(skipPrefsInit: true);
    await skipped.init();
    expect(skipped.onboardingCompleted, isTrue);

    // Explicit initialOnboardingCompleted: false overrides skipPrefsInit default
    final forcedOnboarding = SettingsService(
      skipPrefsInit: true,
      initialOnboardingCompleted: false,
    );
    await forcedOnboarding.init();
    expect(forcedOnboarding.onboardingCompleted, isFalse);

    await forcedOnboarding.setOnboardingCompleted(true);
    expect(forcedOnboarding.onboardingCompleted, isTrue);

    fresh.dispose();
    reloaded.dispose();
    skipped.dispose();
    forcedOnboarding.dispose();
  });

  testWidgets('sleep timer starts, ticks, expires, and cancels cleanly', (
    tester,
  ) async {
    var expiredCount = 0;
    final settings = SettingsService(
      skipPrefsInit: true,
      onSleepTimerExpired: () => expiredCount++,
    );
    await settings.init();

    settings.startSleepTimer(15);
    expect(settings.sleepTimerMinutes, 15);
    expect(settings.sleepTimerRemaining, const Duration(minutes: 15));

    await tester.pump(const Duration(seconds: 3));
    expect(
      settings.sleepTimerRemaining,
      const Duration(minutes: 14, seconds: 57),
    );

    settings.cancelSleepTimer();
    expect(settings.sleepTimerMinutes, isNull);
    expect(settings.sleepTimerRemaining, isNull);
    expect(expiredCount, 0);

    // Non-positive values cancel without expiring
    settings.startSleepTimer(1);
    settings.startSleepTimer(0);
    expect(settings.sleepTimerMinutes, isNull);
    expect(expiredCount, 0);

    // Expiry triggers callback exactly once
    settings.startSleepTimer(1);
    await tester.pump(const Duration(seconds: 60));
    expect(settings.sleepTimerMinutes, isNull);
    expect(settings.sleepTimerRemaining, isNull);
    expect(expiredCount, 1);

    settings.dispose();
  });
}
