import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../data/salat_cities.dart';
import '../models/salat_models.dart';
import '../services/auth_sync_service.dart';
import '../services/salat_service.dart';
import '../services/settings_service.dart';
import '../widgets/glass_surface.dart';
import '../widgets/user_avatar.dart';
import 'auth_screen.dart';

/// Luxury, frosted-glass 3-step first-time welcome experience:
/// 1) Language & Appearance (live LTR/RTL + Dark/Light preview)
/// 2) City & GPS for Salat & Adhan
/// 3) Google Sign-In, Email, or Continue as Guest
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _pageCount = 3;
  static const List<String> _featuredCityIds = [
    'tunis-tn',
    'sfax-tn',
    'makkah-sa',
    'madinah-sa',
    'cairo-eg',
    'casablanca-ma',
    'algiers-dz',
    'istanbul-tr',
    'paris-fr',
    'london-gb',
    'dubai-ae',
  ];

  final PageController _pageController = PageController();
  final TextEditingController _citySearchController = TextEditingController();

  int _pageIndex = 0;
  bool _searchingCities = false;
  int _searchToken = 0;
  List<SalatCity>? _searchResults;
  bool _googleBusy = false;

  late final List<SalatCity> _featuredCities = _featuredCityIds
      .map(
        (id) => SalatCities.popular.where((c) => c.id == id).firstOrNull,
      )
      .whereType<SalatCity>()
      .toList();

  @override
  void dispose() {
    _pageController.dispose();
    _citySearchController.dispose();
    super.dispose();
  }

  void _haptic(SettingsService settings) {
    if (settings.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void _goToPage(int index) {
    final target = index.clamp(0, _pageCount - 1);
    _pageController.animateToPage(
      target,
      duration: AppTheme.mediumMotion,
      curve: AppTheme.smoothCurve,
    );
  }

  Future<void> _finishOnboarding(SettingsService settings) async {
    _haptic(settings);
    await settings.setOnboardingCompleted(true);
  }

  Future<void> _onSearchChanged(String raw, SalatService salat) async {
    final q = raw.trim();
    final token = ++_searchToken;
    if (q.isEmpty) {
      if (!mounted) return;
      setState(() {
        _searchResults = null;
        _searchingCities = false;
      });
      return;
    }

    setState(() => _searchingCities = true);
    final results = await salat.searchCities(q);
    if (!mounted || token != _searchToken) return;
    setState(() {
      _searchResults = results;
      _searchingCities = false;
    });
  }

  Future<void> _handleGoogleSignIn(
    BuildContext context,
    AuthSyncService auth,
    SettingsService settings,
    AppStrings s,
  ) async {
    if (_googleBusy) return;
    _haptic(settings);
    setState(() => _googleBusy = true);
    try {
      await auth.signInWithGoogle();
      if (!mounted) return;
      if (auth.isSignedIn) {
        await settings.setOnboardingCompleted(true);
      }
    } catch (error) {
      if (!context.mounted) return;
      final message = error.toString().replaceFirst('Bad state: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message.isNotEmpty
                ? message
                : s.pick(
                    'Google Sign-In failed. Try again or continue as guest.',
                    'تعذّر تسجيل الدخول بحساب Google. حاول مجدداً أو تابع كضيف.',
                  ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _googleBusy = false);
      }
    }
  }

  Future<void> _openEmailAuth(
    BuildContext context,
    AuthSyncService auth,
    SettingsService settings,
  ) async {
    _haptic(settings);
    await Navigator.of(context).push(
      AppTheme.smoothRoute<void>(const AuthScreen()),
    );
    if (!mounted) return;
    if (auth.isSignedIn) {
      await settings.setOnboardingCompleted(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final settings = context.watch<SettingsService>();
    final salat = context.watch<SalatService>();
    final auth = context.watch<AuthSyncService>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackdrop(
        enabled: settings.glassEnabled,
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: 3-step progress bar + Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          for (var i = 0; i < _pageCount; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: AnimatedContainer(
                                duration: AppTheme.mediumMotion,
                                curve: AppTheme.smoothCurve,
                                height: 4.5,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: i <= _pageIndex
                                      ? p.emerald
                                      : p.textMuted.withValues(alpha: 0.25),
                                  boxShadow: i == _pageIndex
                                      ? [
                                          BoxShadow(
                                            color: p.emerald.withValues(
                                              alpha: 0.45,
                                            ),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (_pageIndex < _pageCount - 1)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: p.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          _haptic(settings);
                          _goToPage(_pageCount - 1);
                        },
                        child: Text(
                          s.pick('Skip', 'تخطي'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      )
                    else
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: p.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _finishOnboarding(settings),
                        child: Text(
                          s.pick('Skip', 'تخطي'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // 3 Onboarding Pages
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (index) => setState(() => _pageIndex = index),
                  children: [
                    _LanguageAppearancePage(
                      palette: p,
                      strings: s,
                      settings: settings,
                      onContinue: () {
                        _haptic(settings);
                        _goToPage(1);
                      },
                    ),
                    _CityGpsPage(
                      palette: p,
                      strings: s,
                      salat: salat,
                      settings: settings,
                      searchController: _citySearchController,
                      searching: _searchingCities,
                      citiesToShow: _searchResults ?? _featuredCities,
                      isSearchingQuery: _searchResults != null,
                      onSearchChanged: (val) => _onSearchChanged(val, salat),
                      onClearSearch: () {
                        _citySearchController.clear();
                        _onSearchChanged('', salat);
                      },
                      onBack: () {
                        _haptic(settings);
                        _goToPage(0);
                      },
                      onContinue: () {
                        _haptic(settings);
                        _goToPage(2);
                      },
                    ),
                    _AuthGuestPage(
                      palette: p,
                      strings: s,
                      auth: auth,
                      settings: settings,
                      googleBusy: _googleBusy,
                      onGoogleSignIn: () =>
                          _handleGoogleSignIn(context, auth, settings, s),
                      onEmailSignIn: () =>
                          _openEmailAuth(context, auth, settings),
                      onContinueGuest: () => _finishOnboarding(settings),
                      onBack: () {
                        _haptic(settings);
                        _goToPage(1);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageAppearancePage extends StatelessWidget {
  const _LanguageAppearancePage({
    required this.palette,
    required this.strings,
    required this.settings,
    required this.onContinue,
  });

  final SakinahColors palette;
  final AppStrings strings;
  final SettingsService settings;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = strings;
    final accentGold = p.isDark ? p.goldSoft : p.gold;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          // Centered Sakinah emblem
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: p.gold.withValues(alpha: 0.65),
                  width: 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.emerald.withValues(alpha: p.isDark ? 0.34 : 0.22),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, _, _) => ColoredBox(
                    color: p.surfaceElevated,
                    child: Icon(
                      Icons.mosque_rounded,
                      color: p.emerald,
                      size: 40,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Sakinah • سَكِينَة',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: accentGold,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.pick('Welcome to Sakinah', 'أهلاً بك في سكينة'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.pick(
              'Choose your preferred language and glass appearance.',
              'اختر لغتك المفضلة ومظهر الزجاج الهادئ.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 26),

          // Language selector cards
          Text(
            s.pick('Language', 'اللغة'),
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _LanguageCard(
                  glyph: 'A',
                  title: 'English',
                  subtitle: 'Left to Right',
                  selected: settings.language == AppLanguage.en,
                  palette: p,
                  onTap: () {
                    if (settings.hapticsEnabled) {
                      HapticFeedback.selectionClick();
                    }
                    settings.setLanguage(AppLanguage.en);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LanguageCard(
                  glyph: 'ع',
                  title: 'العربية',
                  subtitle: 'من اليمين لليسار',
                  selected: settings.language == AppLanguage.ar,
                  palette: p,
                  onTap: () {
                    if (settings.hapticsEnabled) {
                      HapticFeedback.selectionClick();
                    }
                    settings.setLanguage(AppLanguage.ar);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Theme selector
          Text(
            s.pick('Appearance', 'المظهر'),
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          GlassCard(
            borderRadius: 22,
            blur: 14,
            padding: const EdgeInsets.all(5),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDarkMode = settings.themeMode != ThemeMode.light;
                final pillWidth = constraints.maxWidth / 2;
                return SizedBox(
                  height: 44,
                  child: Stack(
                    children: [
                      AnimatedAlign(
                        alignment: AlignmentDirectional(
                          isDarkMode ? -1.0 : 1.0,
                          0,
                        ),
                        duration: const Duration(milliseconds: 240),
                        curve: AppTheme.smoothCurve,
                        child: Container(
                          width: pillWidth,
                          height: 44,
                          decoration: BoxDecoration(
                            color: p.emerald,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: p.emerald.withValues(alpha: 0.28),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (settings.hapticsEnabled) {
                                  HapticFeedback.selectionClick();
                                }
                                settings.setThemeMode(ThemeMode.dark);
                              },
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.dark_mode_rounded,
                                      size: 17,
                                      color: isDarkMode
                                          ? p.onAccent
                                          : p.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      s.pick('Dark', 'داكن'),
                                      style: TextStyle(
                                        color: isDarkMode
                                            ? p.onAccent
                                            : p.textSecondary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (settings.hapticsEnabled) {
                                  HapticFeedback.selectionClick();
                                }
                                settings.setThemeMode(ThemeMode.light);
                              },
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.light_mode_rounded,
                                      size: 17,
                                      color: !isDarkMode
                                          ? p.onAccent
                                          : p.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      s.pick('Light', 'فاتح'),
                                      style: TextStyle(
                                        color: !isDarkMode
                                            ? p.onAccent
                                            : p.textSecondary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 30),
          _PrimaryContinueButton(
            label: s.pick('Continue', 'متابعة'),
            palette: p,
            onTap: onContinue,
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.glyph,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String glyph;
  final String title;
  final String subtitle;
  final bool selected;
  final SakinahColors palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return AnimatedPressButton(
      scaleDown: 0.96,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
        decoration: BoxDecoration(
          color: selected
              ? p.emerald.withValues(alpha: p.isDark ? 0.16 : 0.12)
              : p.glassFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? p.emerald : p.glassBorder,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: p.emerald.withValues(alpha: p.isDark ? 0.24 : 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: selected
                        ? p.emerald
                        : p.surfaceElevated.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      glyph,
                      style: TextStyle(
                        color: selected ? p.onAccent : p.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ),
                AnimatedOpacity(
                  duration: AppTheme.fastMotion,
                  opacity: selected ? 1 : 0,
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: p.emerald,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityGpsPage extends StatelessWidget {
  const _CityGpsPage({
    required this.palette,
    required this.strings,
    required this.salat,
    required this.settings,
    required this.searchController,
    required this.searching,
    required this.citiesToShow,
    required this.isSearchingQuery,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onBack,
    required this.onContinue,
  });

  final SakinahColors palette;
  final AppStrings strings;
  final SalatService salat;
  final SettingsService settings;
  final TextEditingController searchController;
  final bool searching;
  final List<SalatCity> citiesToShow;
  final bool isSearchingQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = strings;
    final selectedCity = salat.city;
    final next = salat.nextPrayer;
    final selectedCityLabel = s.isArabic && selectedCity.arabicName.isNotEmpty
        ? selectedCity.arabicName
        : selectedCity.displayLabel;
    final nextPrayerLabel =
        '${s.pick(next.prayer.nameEn, next.prayer.nameAr)} ${next.formattedPrayerTime}';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: p.emerald.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: p.emerald.withValues(alpha: 0.45),
                ),
              ),
              child: Icon(
                Icons.location_on_rounded,
                color: p.emerald,
                size: 30,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            s.pick(
              'Your City for Salat & Adhan',
              'مدينتك لأوقات الصلاة والأذان',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.pick(
              'Get exact local prayer times and on-time Adhan reminders.',
              'احصل على مواقيت الصلاة الدقيقة وتنبيهات الأذان في وقتها.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 18),

          // Prominent GPS button
          GlassCard(
            borderRadius: 18,
            blur: 14,
            fillColor: p.emerald.withValues(alpha: p.isDark ? 0.16 : 0.10),
            borderColor: p.emerald.withValues(alpha: 0.45),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: salat.locatingCity
                ? null
                : () {
                    if (settings.hapticsEnabled) {
                      HapticFeedback.selectionClick();
                    }
                    salat.detectCityViaGps();
                  },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (salat.locatingCity)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: p.emerald,
                    ),
                  )
                else
                  Icon(
                    Icons.my_location_rounded,
                    color: p.emerald,
                    size: 20,
                  ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    salat.locatingCity
                        ? s.pick('Detecting your city...', 'جارٍ تحديد مدينتك...')
                        : s.pick(
                            'Use My GPS Location',
                            'تحديد مدينتي عبر GPS',
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.emerald,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (salat.locationError != null) ...[
            const SizedBox(height: 8),
            GlassCard(
              borderRadius: 14,
              blur: 10,
              fillColor: p.gold.withValues(alpha: 0.12),
              borderColor: p.gold.withValues(alpha: 0.45),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: p.isDark ? p.goldSoft : p.gold,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      salat.locationError!,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Live selected city + next prayer confirmation badge
          GlassCard(
            borderRadius: 16,
            blur: 12,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            borderColor: p.emerald.withValues(alpha: 0.35),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: p.emerald,
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    selectedCityLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    nextPrayerLabel,
                    style: TextStyle(
                      color: p.isDark ? p.goldSoft : p.gold,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Frosted search bar
          GlassCard(
            borderRadius: 16,
            blur: 12,
            padding: EdgeInsets.zero,
            child: TextField(
              controller: searchController,
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: s.pick('Search your city...', 'ابحث عن مدينتك...'),
                hintStyle: TextStyle(color: p.textMuted),
                prefixIcon: Icon(Icons.search_rounded, color: p.emerald),
                suffixIcon: searching
                    ? Padding(
                        padding: const EdgeInsets.all(13),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.emerald,
                          ),
                        ),
                      )
                    : searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded, color: p.textMuted),
                        onPressed: onClearSearch,
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          Text(
            isSearchingQuery
                ? s.pick('Search Results', 'نتائج البحث')
                : s.pick('Popular Cities', 'مدن شائعة'),
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),

          if (citiesToShow.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                s.pick('No cities found.', 'لم يتم العثور على مدن.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textMuted, fontSize: 13),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: citiesToShow.take(16).map((city) {
                final active = city.id == selectedCity.id;
                final label = s.isArabic && city.arabicName.isNotEmpty
                    ? city.arabicName
                    : city.name;
                return AnimatedPressButton(
                  scaleDown: 0.94,
                  onTap: () {
                    if (settings.hapticsEnabled) {
                      HapticFeedback.selectionClick();
                    }
                    salat.setCity(city);
                  },
                  child: AnimatedContainer(
                    duration: AppTheme.fastMotion,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? p.emerald
                          : p.glassFill,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active ? p.emerald : p.glassBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (active) ...[
                          Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: p.onAccent,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          label,
                          style: TextStyle(
                            color: active ? p.onAccent : p.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 24),
          Row(
            children: [
              _SecondaryBackButton(
                label: s.pick('Back', 'رجوع'),
                palette: p,
                onTap: onBack,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PrimaryContinueButton(
                  label: s.pick('Continue', 'متابعة'),
                  palette: p,
                  onTap: onContinue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthGuestPage extends StatelessWidget {
  const _AuthGuestPage({
    required this.palette,
    required this.strings,
    required this.auth,
    required this.settings,
    required this.googleBusy,
    required this.onGoogleSignIn,
    required this.onEmailSignIn,
    required this.onContinueGuest,
    required this.onBack,
  });

  final SakinahColors palette;
  final AppStrings strings;
  final AuthSyncService auth;
  final SettingsService settings;
  final bool googleBusy;
  final VoidCallback onGoogleSignIn;
  final VoidCallback onEmailSignIn;
  final VoidCallback onContinueGuest;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = strings;
    final account = auth.account;
    final accentGold = p.isDark ? p.goldSoft : p.gold;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Text(
            s.pick(
              'Sign In or Explore Freely',
              'سجّل الدخول أو تابع كضيف',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.pick(
              'Keep your favorites synced, or start listening right away.',
              'احتفظ بمفضلتك متزامنة، أو ابدأ الاستماع فوراً دون تسجيل.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 20),

          // Benefits glass card
          GlassCard(
            borderRadius: 22,
            blur: 14,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: p.gold.withValues(alpha: 0.5),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.mosque_rounded,
                            color: p.emerald,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.pick('Your Sakinah Space', 'مساحة سكينة الخاصة بك'),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            s.pick(
                              'Quran, Halal Audio & Salat',
                              'القرآن، الأناشيد الهادفة والصلاة',
                            ),
                            style: TextStyle(
                              color: accentGold,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: p.divider),
                ),
                _BenefitRow(
                  icon: Icons.cloud_sync_rounded,
                  color: p.emerald,
                  text: s.pick(
                    'Cloud sync across your devices',
                    'مزامنة سحابية عبر جميع أجهزتك',
                  ),
                  palette: p,
                ),
                const SizedBox(height: 10),
                _BenefitRow(
                  icon: Icons.workspace_premium_rounded,
                  color: accentGold,
                  text: s.pick(
                    'Unlock Sakinah Plus & offline downloads',
                    'تفعيل سكينة بلس والتحميل دون إنترنت',
                  ),
                  palette: p,
                ),
                const SizedBox(height: 10),
                _BenefitRow(
                  icon: Icons.favorite_rounded,
                  color: p.emeraldSoft,
                  text: s.pick(
                    'Save liked Surahs, playlists & history',
                    'حفظ السور المفضلة وقوائم التشغيل والسجل',
                  ),
                  palette: p,
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          if (auth.isSignedIn && account != null) ...[
            GlassCard(
              borderRadius: 18,
              blur: 14,
              fillColor: p.emerald.withValues(alpha: p.isDark ? 0.14 : 0.10),
              borderColor: p.emerald.withValues(alpha: 0.45),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  UserAvatar(account: account, radius: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          account.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.verified_rounded, color: p.emerald, size: 22),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _PrimaryContinueButton(
              label: s.pick(
                'Continue as ${account.displayName}',
                'المتابعة باسم ${account.displayName}',
              ),
              palette: p,
              onTap: onContinueGuest,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onEmailSignIn,
              child: Text(
                s.pick('Use another account', 'استخدام حساب آخر'),
                style: TextStyle(
                  color: p.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ] else ...[
            // Primary white pill: Continue with Google
            AnimatedPressButton(
              scaleDown: 0.97,
              onTap: googleBusy ? null : onGoogleSignIn,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: p.isDark
                        ? Colors.white.withValues(alpha: 0.15)
                        : const Color(0xFFD5DFD9),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: p.isDark ? 0.30 : 0.08,
                      ),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Center(
                  child: googleBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Color(0xFF0B1F18),
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF1F5F3),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Text(
                                  'G',
                                  style: TextStyle(
                                    color: Color(0xFF0D9468),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                s.pick(
                                  'Continue with Google',
                                  'المتابعة بحساب Google',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF0E1D17),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Secondary glass pill: Sign In / Create Account with Email
            GlassCard(
              borderRadius: 28,
              blur: 14,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              borderColor: p.glassBorder,
              onTap: onEmailSignIn,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.mail_outline_rounded,
                    color: p.textPrimary,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s.pick(
                        'Sign In / Create Account with Email',
                        'الدخول بالبريد الإلكتروني',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Prominent zero-friction Continue as Guest button
            AnimatedPressButton(
              scaleDown: 0.97,
              onTap: onContinueGuest,
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: p.emerald.withValues(alpha: p.isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: p.emerald.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Text(
                    s.pick(
                      'Continue as Guest',
                      'المتابعة كضيف — بدون تسجيل',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.emerald,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: onBack,
              style: TextButton.styleFrom(
                foregroundColor: p.textSecondary,
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 17),
              label: Text(
                s.pick('Back', 'رجوع'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.color,
    required this.text,
    required this.palette,
  });

  final IconData icon;
  final Color color;
  final String text;
  final SakinahColors palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: color, size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _PrimaryContinueButton extends StatelessWidget {
  const _PrimaryContinueButton({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final SakinahColors palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return AnimatedPressButton(
      scaleDown: 0.97,
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: p.emerald,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: p.emerald.withValues(alpha: p.isDark ? 0.34 : 0.24),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.onAccent,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryBackButton extends StatelessWidget {
  const _SecondaryBackButton({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final SakinahColors palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GlassCard(
      borderRadius: 28,
      blur: 12,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.arrow_back_rounded, size: 18, color: p.textPrimary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: p.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
