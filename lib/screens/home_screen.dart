import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../models/quran_reader_models.dart';
import '../services/audio_player_service.dart';
import '../services/auth_sync_service.dart';
import '../services/catalog_provider.dart';
import '../services/download_access_service.dart';
import '../services/khatmah_streak_service.dart';
import '../services/notification_center_service.dart';
import '../services/quran_reader_service.dart';
import '../services/salat_service.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../services/update_check_service.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/daily_verse_card.dart';
import '../widgets/glass_surface.dart';
import '../widgets/khatmah_streak_card.dart';
import '../widgets/share_app_sheet.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/user_avatar.dart';
import 'account_sync_screen.dart';
import 'adhkar_tasbih_screen.dart';
import 'auth_screen.dart';
import 'custom_mix_builder_screen.dart';
import 'notifications_screen.dart';
import 'playlist_detail_screen.dart';
import 'quran_reader_screen.dart';
import 'quran_reciters_screen.dart';
import 'salat_screen.dart';
import 'subscription_screen.dart';

enum HomeFilter { all, quran, halalMusic }

/// Minimal, serene Sakinah Home screen with frosted glass panels, centered
/// reciter portraits, animated sliding filter bar, live Adhan card, and
/// full Dark/Light + EN/AR support.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenSearchTab});

  final VoidCallback onOpenSearchTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeFilter _filter = HomeFilter.all;
  final GlobalKey _sectionsAnchorKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Warm saved Quran Read bookmark so the Home card displays the user's resume Surah/Ayah.
    if (QuranReaderService.bookmarkNotifier.value == null) {
      QuranReaderService().loadBookmark();
    }
  }

  void _scrollToSections() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _sectionsAnchorKey.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        alignment: 0.05,
      );
    });
  }

  void _openQuranReader(BuildContext context) {
    Navigator.of(context).push(
      AppTheme.smoothRoute<void>(const QuranReaderScreen()),
    );
  }

  void _openQuranReciters(BuildContext context) {
    Navigator.of(context).push(
      AppTheme.smoothRoute<void>(const QuranRecitersScreen()),
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      AppTheme.smoothRoute<void>(const NotificationsScreen()),
    );
  }

  NotificationCenterService? _maybeNotifications(BuildContext context) {
    try {
      return Provider.of<NotificationCenterService>(context);
    } catch (_) {
      return null;
    }
  }

  void _openSalat(BuildContext context) {
    Navigator.of(context).push(
      AppTheme.smoothRoute<void>(const SalatScreen()),
    );
  }

  String _greeting(AppStrings s) {
    final hour = DateTime.now().hour;
    if (hour < 12) return s.pick('Sabah al-Khair', 'صباح الخير');
    if (hour < 17) return s.pick('Assalamu Alaikum', 'السلام عليكم');
    return s.pick('Peaceful Evening', 'مساء السكينة');
  }

  void _setFilter(HomeFilter next, {bool toggleOff = false}) {
    HapticFeedback.selectionClick();
    setState(() {
      if (toggleOff && _filter == next) {
        _filter = HomeFilter.all;
      } else {
        _filter = next;
      }
    });
  }

  void _openPlaylist(
    BuildContext context,
    AudioPlaylist playlist, {
    String? arabicHeader,
  }) {
    Navigator.of(context).push(
      AppTheme.smoothRoute<void>(
        PlaylistDetailScreen(playlist: playlist, arabicHeader: arabicHeader),
      ),
    );
  }

  SalatService? _maybeSalat(BuildContext context) {
    try {
      return Provider.of<SalatService>(context);
    } on ProviderNotFoundException {
      return null;
    } catch (_) {
      return null;
    }
  }

  SettingsService? _maybeSettings(BuildContext context) {
    try {
      return Provider.of<SettingsService>(context);
    } on ProviderNotFoundException {
      return null;
    } catch (_) {
      return null;
    }
  }

  UpdateCheckService? _maybeUpdateCheck(BuildContext context) {
    try {
      return Provider.of<UpdateCheckService>(context);
    } on ProviderNotFoundException {
      return null;
    } catch (_) {
      return null;
    }
  }

  KhatmahStreakService? _maybeKhatmah(BuildContext context) {
    try {
      return Provider.of<KhatmahStreakService>(context);
    } on ProviderNotFoundException {
      return null;
    } catch (_) {
      return null;
    }
  }

  String _formatCountdown(DateTime target, AppStrings s) {
    final diff = target.difference(DateTime.now());
    if (diff.isNegative) return '';
    final hrs = diff.inHours;
    final mins = diff.inMinutes.remainder(60);
    if (hrs > 0) {
      return s.pick('in ${hrs}h ${mins}m', 'بعد $hrsس $minsد');
    }
    return s.pick('in ${mins}m', 'بعد $mins دقيقة');
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final catalog = context.watch<CatalogProvider>();
    final player = context.read<AudioPlayerService>();
    final currentTrackId = context.select<AudioPlayerService, String?>(
      (audio) => audio.currentTrack?.id,
    );
    final isPlaying = context.select<AudioPlayerService, bool>(
      (audio) => audio.isPlaying,
    );
    final storage = context.watch<StorageService>();
    final authSync = context.watch<AuthSyncService>();
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );
    final salat = _maybeSalat(context);
    final settings = _maybeSettings(context);
    final updater = _maybeUpdateCheck(context);
    final khatmah = _maybeKhatmah(context);
    final nextPrayer = salat?.nextPrayer;

    final showQuran = _filter == HomeFilter.all || _filter == HomeFilter.quran;
    final showHalal =
        _filter == HomeFilter.all || _filter == HomeFilter.halalMusic;
    final checkpoint = storage.playbackCheckpoint;
    final showContinue =
        checkpoint != null &&
        !storage.isCompleted(checkpoint.currentTrack.id) &&
        !(currentTrackId == checkpoint.currentTrack.id && isPlaying);

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final logoCachePx = (40 * dpr).round().clamp(64, 160);

    final countdown =
        nextPrayer != null ? _formatCountdown(nextPrayer.prayerTime, s) : '';
    final adhanSubtitle = nextPrayer != null
        ? '${s.pick(nextPrayer.prayer.nameEn, nextPrayer.prayer.nameAr)} ${nextPrayer.formattedPrayerTime}${countdown.isNotEmpty ? " • $countdown" : ""}'
        : s.pick('Prayer Times & Live Adhan', 'مواقيت الصلاة والأذان');

    // SafeArea at the top guarantees scrolled content NEVER collides with the status bar.
    return SafeArea(
      bottom: false,
      child: ColoredBox(
        color: Colors.transparent,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Minimal luxury header: icon + greeting on left, Theme + Plus + Avatar on right
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.gold.withValues(alpha: 0.50),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: p.emerald.withValues(
                                  alpha: p.isDark ? 0.22 : 0.14,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: Image.asset(
                              'assets/images/app_icon.png',
                              fit: BoxFit.cover,
                              cacheWidth: logoCachePx,
                              errorBuilder: (_, _, _) => Image.asset(
                                'assets/images/noorify_logo.jpg',
                                fit: BoxFit.cover,
                                cacheWidth: logoCachePx,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.mosque_rounded,
                                  color: p.emerald,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            authSync.isSignedIn
                                ? (() {
                                    final firstName = authSync
                                        .account!
                                        .displayName
                                        .trim()
                                        .split(RegExp(r'\s+'))
                                        .first;
                                    return s.pick(
                                      'Salam, $firstName',
                                      'سلام، $firstName',
                                    );
                                  })()
                                : _greeting(s),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontSize: 20.5, color: p.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (_maybeNotifications(context)
                            case final notifService?) ...[
                          AnimatedPressButton(
                            scaleDown: 0.92,
                            haptic: true,
                            onTap: () => _openNotifications(context),
                            child: Tooltip(
                              message: s.pick('Notifications', 'الإشعارات'),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    key: const Key('home-notifications-btn'),
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: p.glassFill,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: p.isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.16,
                                              )
                                            : p.emerald.withValues(alpha: 0.24),
                                      ),
                                    ),
                                    child: Icon(
                                      notifService.unreadCount > 0
                                          ? Icons.notifications_active_rounded
                                          : Icons.notifications_none_rounded,
                                      size: 18,
                                      color: notifService.unreadCount > 0
                                          ? (p.isDark ? p.goldSoft : p.emerald)
                                          : p.textSecondary,
                                    ),
                                  ),
                                  if (notifService.unreadCount > 0)
                                    Positioned(
                                      right: -2,
                                      top: -2,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 1,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.emerald,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: p.background,
                                            width: 1.5,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          notifService.unreadCount > 9
                                              ? '9+'
                                              : '${notifService.unreadCount}',
                                          style: TextStyle(
                                            color: p.onAccent,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        AnimatedPressButton(
                          scaleDown: 0.92,
                          haptic: true,
                          onTap: () => showShareAppSheet(context),
                          child: Tooltip(
                            message: s.pick(
                              'Share App & QR Code',
                              'مشاركة التطبيق ورمز QR',
                            ),
                            child: Container(
                              key: const Key('home-share-qr-btn'),
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: p.glassFill,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: p.isDark
                                      ? Colors.white.withValues(alpha: 0.16)
                                      : p.emerald.withValues(alpha: 0.24),
                                ),
                              ),
                              child: Icon(
                                Icons.qr_code_2_rounded,
                                size: 18,
                                color: p.isDark ? p.goldSoft : p.emerald,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        if (settings != null) ...[
                          AnimatedPressButton(
                            scaleDown: 0.92,
                            haptic: true,
                            onTap: () {
                              settings.setThemeMode(
                                p.isDark ? ThemeMode.light : ThemeMode.dark,
                              );
                            },
                            child: Tooltip(
                              message: p.isDark
                                  ? s.pick('Light Mode', 'الوضع الفاتح')
                                  : s.pick('Dark Mode', 'الوضع الداكن'),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: p.glassFill,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: p.isDark
                                        ? Colors.white.withValues(alpha: 0.16)
                                        : p.emerald.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Icon(
                                  p.isDark
                                      ? Icons.light_mode_rounded
                                      : Icons.dark_mode_rounded,
                                  size: 18,
                                  color: p.isDark ? p.goldSoft : p.emerald,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                        ],
                        AnimatedPressButton(
                          scaleDown: 0.94,
                          haptic: true,
                          onTap: () {
                            Navigator.of(context).push(
                              AppTheme.smoothRoute<void>(
                                const SubscriptionScreen(),
                              ),
                            );
                          },
                          child: Semantics(
                            button: true,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: hasSub
                                    ? null
                                    : const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFFF3DDA2),
                                          Color(0xFFD5A94E),
                                        ],
                                      ),
                                color: hasSub
                                    ? p.emerald.withValues(alpha: 0.16)
                                    : null,
                                borderRadius: BorderRadius.circular(20),
                                border: hasSub
                                    ? Border.all(
                                        color: p.emerald.withValues(alpha: 0.6),
                                      )
                                    : null,
                                boxShadow: hasSub
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: p.gold.withValues(alpha: 0.28),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    hasSub
                                        ? Icons.verified_rounded
                                        : Icons.workspace_premium_rounded,
                                    size: 15,
                                    color: hasSub
                                        ? p.emerald
                                        : const Color(0xFF1A1304),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    hasSub
                                        ? s.pick('Plus', 'بلس')
                                        : s.pick('Subscribe', 'اشتراك'),
                                    style: TextStyle(
                                      color: hasSub
                                          ? p.emerald
                                          : const Color(0xFF1A1304),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        AnimatedPressButton(
                          scaleDown: 0.92,
                          haptic: true,
                          onTap: () {
                            Navigator.of(context).push(
                              AppTheme.smoothRoute<void>(
                                authSync.isSignedIn
                                    ? const AccountSyncScreen()
                                    : const AuthScreen(),
                              ),
                            );
                          },
                          child: Tooltip(
                            message: authSync.isSignedIn
                                ? authSync.account!.displayName
                                : s.pick('Sign In', 'تسجيل الدخول'),
                            child: UserAvatar(
                              account: authSync.account,
                              radius: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 1-tap In-App Update Banner when a newer GitHub Release is available
                    if (updater != null &&
                        updater.shouldShowBanner &&
                        updater.availableUpdate != null) ...[
                      GlassCard(
                        key: const Key('home-update-banner'),
                        blur: 0,
                        borderRadius: 18,
                        borderColor: p.gold.withValues(alpha: 0.6),
                        fillColor: p.gold.withValues(
                          alpha: p.isDark ? 0.16 : 0.12,
                        ),
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: p.gold.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                Icons.system_update_rounded,
                                color: p.isDark ? p.goldSoft : p.gold,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.pick(
                                      'New Sakinah Update Available',
                                      'تحديث جديد لسكينة متاح الآن',
                                    ),
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    s.pick(
                                      'Version ${updater.availableUpdate!.latestVersion} is ready to install',
                                      'الإصدار ${updater.availableUpdate!.latestVersion} جاهز للتثبيت',
                                    ),
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            FilledButton(
                              key: const Key('home-update-banner-action'),
                              style: FilledButton.styleFrom(
                                backgroundColor: p.emerald,
                                foregroundColor: p.onAccent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                minimumSize: const Size(0, 32),
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                updater.openUpdateDownload();
                              },
                              child: Text(
                                s.pick('Update', 'تحديث'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const Key('home-update-banner-dismiss'),
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                updater.dismissCurrentUpdate();
                              },
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Compact 1-tap Sign-In glass card when signed out
                    if (!authSync.isSignedIn) ...[
                      _CompactLoginCard(
                        onSignInTap: () {
                          Navigator.of(context).push(
                            AppTheme.smoothRoute<void>(const AuthScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),

            // Pinned frosted-glass 4-button quick bar cleanly beneath status bar (Adhan & Read first)
            SliverPersistentHeader(
              pinned: true,
              delegate: _QuickNavHeaderDelegate(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: RepaintBoundary(
                    child: GlassCard(
                      borderRadius: 20,
                      blur: 10,
                      fillColor: p.isDark
                          ? const Color(0xCC0C1713)
                          : const Color(0xE6FFFFFF),
                      borderColor: p.isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : const Color(0x180D2B22),
                      padding: const EdgeInsets.all(5),
                      child: Row(
                        children: [
                          Expanded(
                            child: _TopQuickChip(
                              key: const Key('home-quick-adhan'),
                              icon: Icons.mosque_rounded,
                              label: s.pick('Adhan', 'الأذان'),
                              accent: const Color(0xFF0F9F93),
                              selected: false,
                              onTap: () => _openSalat(context),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: _TopQuickChip(
                              key: const Key('home-quick-read'),
                              icon: Icons.auto_stories_rounded,
                              label: s.pick('Read', 'قراءة'),
                              accent: p.isDark ? p.goldSoft : const Color(0xFFA87612),
                              selected: false,
                              onTap: () => _openQuranReader(context),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: _TopQuickChip(
                              key: const Key('home-quick-quran'),
                              icon: Icons.graphic_eq_rounded,
                              label: s.pick('Quran', 'القرآن'),
                              accent: p.emerald,
                              selected: false,
                              onTap: () => _openQuranReciters(context),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: _TopQuickChip(
                              key: const Key('home-quick-halal'),
                              icon: Icons.music_note_rounded,
                              label: s.pick('Halal', 'أناشيد'),
                              accent: p.gold,
                              selected: _filter == HomeFilter.halalMusic,
                              onTap: () {
                                _setFilter(
                                  HomeFilter.halalMusic,
                                  toggleOff: true,
                                );
                                _scrollToSections();
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // 2x2 Liquid-Glass Grid (Adhan & Quran Read FIRST, Quran & Halal Music SECOND) + Halal Mood Mixes
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1 (FIRST): Adhan + Quran Read
                    Row(
                      children: [
                        Expanded(
                          child: _BigFeatureCard(
                            key: const Key('home-big-adhan'),
                            badge: salat != null
                                ? salat.city.name
                                : s.pick('أذان الصلاة', 'مواقيت الصلاة'),
                            title: s.pick('Adhan', 'الأذان'),
                            subtitle: adhanSubtitle,
                            buttonLabel: s.pick('Prayer Times', 'المواقيت'),
                            buttonIcon: Icons.mosque_rounded,
                            accentColor: const Color(0xFF14B8A6),
                            darkGradient: const [
                              Color(0xFF0E4D4A),
                              Color(0xFF061E1E),
                            ],
                            lightGradient: const [
                              Color(0xFFECF9F7),
                              Color(0xFFFFFFFF),
                            ],
                            buttonGradient: const [
                              Color(0xFF0F9F93),
                              Color(0xFF096862),
                            ],
                            lightBadgeTextColor: const Color(0xFF075E58),
                            imageAsset: 'assets/images/quran_bg_haramain.jpg',
                            icon: Icons.notifications_active_rounded,
                            selected: false,
                            onCardTap: () => _openSalat(context),
                            onButtonTap: () => _openSalat(context),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: ValueListenableBuilder<ReaderBookmark?>(
                            valueListenable: QuranReaderService.bookmarkNotifier,
                            builder: (context, bookmark, _) {
                              var readSubtitle = s.pick(
                                'Word-by-Word Sync',
                                'تظليل كلمة بكلمة',
                              );
                              if (bookmark != null &&
                                  (bookmark.surahNumber > 1 ||
                                      bookmark.verseNumber > 1 ||
                                      bookmark.positionMs > 0)) {
                                SurahInfo? matched;
                                for (final item in catalog.surahs) {
                                  if (item.number == bookmark.surahNumber) {
                                    matched = item;
                                    break;
                                  }
                                }
                                final surahLabel = matched != null
                                    ? (s.isArabic
                                          ? matched.arabicName
                                          : matched.englishName)
                                    : s.pick(
                                        'Surah ${bookmark.surahNumber}',
                                        'سورة ${bookmark.surahNumber}',
                                      );
                                readSubtitle = s.pick(
                                  '$surahLabel • Ayah ${bookmark.verseNumber}',
                                  '$surahLabel • آية ${toArabicIndicNumber(bookmark.verseNumber)}',
                                );
                              }
                              return _BigFeatureCard(
                                key: const Key('home-big-quran-read'),
                                badge: s.pick('المصحف المرتل', 'قراءة واستماع'),
                                title: s.pick('Quran Read', 'قراءة القرآن'),
                                subtitle: readSubtitle,
                                buttonLabel: s.pick('Read & Listen', 'اقرأ واستمع'),
                                buttonIcon: Icons.auto_stories_rounded,
                                accentColor: const Color(0xFF22C58B),
                                darkGradient: const [
                                  Color(0xFF14473B),
                                  Color(0xFF0A1D19),
                                ],
                                lightGradient: const [
                                  Color(0xFFFBF4E4),
                                  Color(0xFFFFFFFF),
                                ],
                                buttonGradient: const [
                                  Color(0xFFD9A640),
                                  Color(0xFF9F7012),
                                ],
                                lightBadgeTextColor: const Color(0xFF7D5208),
                                imageAsset: 'assets/images/quran_bg_nature.jpg',
                                icon: Icons.auto_stories_rounded,
                                selected: false,
                                onCardTap: () => _openQuranReader(context),
                                onButtonTap: () => _openQuranReader(context),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),

                    // Row 2 (SECOND): Quran + Halal Music
                    Row(
                      children: [
                        Expanded(
                          child: _BigFeatureCard(
                            key: const Key('home-big-quran'),
                            badge: s.pick('القرآن الكريم', 'تلاوات'),
                            title: s.pick('Quran', 'القرآن'),
                            subtitle: s.pick(
                              '${catalog.reciters.length} Reciters • 114',
                              '${catalog.reciters.length} قارئ • ١١٤ سورة',
                            ),
                            buttonLabel: s.pick('Reciters', 'القراء'),
                            buttonIcon: Icons.grid_view_rounded,
                            accentColor: const Color(0xFF10B981),
                            darkGradient: const [
                              Color(0xFF11543E),
                              Color(0xFF07251B),
                            ],
                            lightGradient: const [
                              Color(0xFFEBF9F2),
                              Color(0xFFFFFFFF),
                            ],
                            buttonGradient: const [
                              Color(0xFF18A979),
                              Color(0xFF0A704E),
                            ],
                            lightBadgeTextColor: const Color(0xFF065F46),
                            imageAsset: 'assets/images/quran_cover.jpg',
                            icon: Icons.graphic_eq_rounded,
                            selected: false,
                            onCardTap: () {
                              HapticFeedback.selectionClick();
                              _openQuranReciters(context);
                            },
                            onButtonTap: () {
                              HapticFeedback.lightImpact();
                              _openQuranReciters(context);
                            },
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: _BigFeatureCard(
                            key: const Key('home-big-halal'),
                            badge: s.pick('أناشيد حلال', 'بدون موسيقى'),
                            title: s.pick('Halal Music', 'أناشيد حلال'),
                            subtitle: s.pick(
                              '${catalog.allHalalTracks.length} Vocals • Mixes',
                              '${catalog.allHalalTracks.length} نشيد • ميكس',
                            ),
                            buttonLabel: s.pick('Play Halal', 'تشغيل'),
                            buttonIcon: Icons.play_arrow_rounded,
                            accentColor: const Color(0xFFD9A640),
                            darkGradient: const [
                              Color(0xFF5D4314),
                              Color(0xFF211706),
                            ],
                            lightGradient: const [
                              Color(0xFFFDF3DF),
                              Color(0xFFFFFFFF),
                            ],
                            buttonGradient: const [
                              Color(0xFFC89226),
                              Color(0xFF8E610B),
                            ],
                            lightBadgeTextColor: const Color(0xFF7D5208),
                            imageAsset: 'assets/images/halal_music_cover.jpg',
                            icon: Icons.music_note_rounded,
                            selected: _filter == HomeFilter.halalMusic,
                            onCardTap: () {
                              _setFilter(HomeFilter.halalMusic, toggleOff: true);
                              _scrollToSections();
                            },
                            onButtonTap: catalog.halalPlaylists.isEmpty
                                ? () {
                                    _setFilter(HomeFilter.halalMusic);
                                    _scrollToSections();
                                  }
                                : () {
                                    HapticFeedback.lightImpact();
                                    player.playPlaylist(
                                      catalog.halalPlaylists.first,
                                    );
                                  },
                          ),
                        ),
                      ],
                    ),

                    // Curated 2x2 Halal Mood Mixes (Gym, Sleep, Motivation, Mega-Mix)
                    if (catalog.halalMoodMixes.length >= 4) ...[
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text(
                            s.pick('Halal Mood Mixes', 'ميكس أناشيد حلال'),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontSize: 18,
                                  color: p.textPrimary,
                                ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: p.gold.withValues(
                                alpha: p.isDark ? 0.16 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: p.gold.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              s.pick('Vocal Only', 'بدون إيقاع'),
                              style: TextStyle(
                                color: p.isDark ? p.goldSoft : p.gold,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _HalalMoodMixCard(
                              key: const Key('home-mix-gym'),
                              title: s.pick('Halal Gym', 'تمارين حلال'),
                              subtitle: s.pick(
                                '${catalog.halalMoodMixes[0].tracks.length} Epic Vocals',
                                '${catalog.halalMoodMixes[0].tracks.length} نشيد حماسي',
                              ),
                              icon: Icons.fitness_center_rounded,
                              accent: const Color(0xFFF59E0B),
                              onTap: () => _openPlaylist(
                                context,
                                catalog.halalMoodMixes[0],
                              ),
                              onPlay: () {
                                HapticFeedback.lightImpact();
                                player.playPlaylist(catalog.halalMoodMixes[0]);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _HalalMoodMixCard(
                              key: const Key('home-mix-sleep'),
                              title: s.pick('Halal Sleep', 'نوم وسكينة'),
                              subtitle: s.pick(
                                '${catalog.halalMoodMixes[1].tracks.length} Calm Tracks',
                                '${catalog.halalMoodMixes[1].tracks.length} مقاطع هادئة',
                              ),
                              icon: Icons.bedtime_rounded,
                              accent: const Color(0xFF14B8A6),
                              onTap: () => _openPlaylist(
                                context,
                                catalog.halalMoodMixes[1],
                              ),
                              onPlay: () {
                                HapticFeedback.lightImpact();
                                player.playPlaylist(catalog.halalMoodMixes[1]);
                              },
                              onSleepTimer: () {
                                HapticFeedback.lightImpact();
                                player.playPlaylist(catalog.halalMoodMixes[1]);
                                showSleepTimerSheet(context, player);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _HalalMoodMixCard(
                              key: const Key('home-mix-motivation'),
                              title: s.pick('Motivation', 'تحفيز وهمة'),
                              subtitle: s.pick(
                                '${catalog.halalMoodMixes[2].tracks.length} Focus Tracks',
                                '${catalog.halalMoodMixes[2].tracks.length} همة وطموح',
                              ),
                              icon: Icons.bolt_rounded,
                              accent: const Color(0xFFD99B26),
                              onTap: () => _openPlaylist(
                                context,
                                catalog.halalMoodMixes[2],
                              ),
                              onPlay: () {
                                HapticFeedback.lightImpact();
                                player.playPlaylist(catalog.halalMoodMixes[2]);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _HalalMoodMixCard(
                              key: const Key('home-mix-megamix'),
                              title: s.pick('Gym Mega-Mix', 'ميكس الجيم'),
                              subtitle: s.pick(
                                '${catalog.halalMoodMixes[3].tracks.length} Shuffled',
                                'ميكس متواصل عشوائي',
                              ),
                              icon: Icons.shuffle_rounded,
                              accent: const Color(0xFF22C58B),
                              isShuffleMix: true,
                              onTap: () => _openPlaylist(
                                context,
                                catalog.halalMoodMixes[3],
                              ),
                              onPlay: () {
                                HapticFeedback.lightImpact();
                                player.playPlaylist(
                                  catalog.halalMoodMixes[3],
                                  shuffled: true,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],

                    if (khatmah != null) ...[
                      const SizedBox(height: 16),
                      const KhatmahStreakCard(),
                    ],

                    const SizedBox(height: 14),

                    // Daily Verse (آية اليوم) glass reflection & share poster card
                    DailyVerseCard(
                      key: const Key('home-daily-verse'),
                      onReadSurah: (surahNumber) {
                        Navigator.of(context).push(
                          AppTheme.smoothRoute<void>(
                            QuranReaderScreen(initialSurahNumber: surahNumber),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    // Quick Tools Row: Adhkar & Tasbih + Offline Mix Builder
                    Row(
                      children: [
                        Expanded(
                          child: _QuickToolCard(
                            key: const Key('home-tool-adhkar'),
                            title: s.pick('Adhkar & Tasbih', 'أذكار وتسبيح'),
                            subtitle: s.pick(
                              'Daily remembrance',
                              'أذكار الصباح والمساء',
                            ),
                            icon: Icons.spa_rounded,
                            accent: p.emerald,
                            onTap: () {
                              Navigator.of(context).push(
                                AppTheme.smoothRoute<void>(
                                  const AdhkarTasbihScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickToolCard(
                            key: const Key('home-tool-mix-builder'),
                            title: s.pick(
                              'Offline Mix Builder',
                              'ميكس أوفلاين',
                            ),
                            subtitle: s.pick(
                              'Gym, sleep & flight packs',
                              'باقات الجيم والنوم والسفر',
                            ),
                            icon: Icons.playlist_add_check_rounded,
                            accent: p.isDark ? p.goldSoft : p.gold,
                            onTap: () {
                              Navigator.of(context).push(
                                AppTheme.smoothRoute<void>(
                                  const CustomMixBuilderScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Smooth animated sliding segmented filter bar
                    KeyedSubtree(
                      key: _sectionsAnchorKey,
                      child: _AnimatedFilterBar(
                        selected: _filter,
                        onChanged: (next) => _setFilter(next),
                      ),
                    ),

                    if (showContinue) ...[
                      const SizedBox(height: 12),
                      _ContinueListeningPill(
                        track: checkpoint.currentTrack,
                        position: checkpoint.position,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          player.resumeLastSession();
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // Smooth animated body sections with Fade + gentle vertical Slide
          SliverToBoxAdapter(
            child: AnimatedSwitcher(
              duration: AppTheme.mediumMotion,
              switchInCurve: AppTheme.smoothCurve,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.035),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: Column(
                key: ValueKey<HomeFilter>(_filter),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showQuran) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 14, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.pick('Reciters', 'القراء'),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(color: p.textPrimary),
                          ),
                          if (!catalog.fetchedMoreReciters)
                            TextButton(
                              onPressed: catalog.loadingMoreReciters
                                  ? null
                                  : catalog.loadMoreOnlineReciters,
                              child: catalog.loadingMoreReciters
                                  ? SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: p.emerald,
                                      ),
                                    )
                                  : Text(
                                      s.pick('More', 'المزيد'),
                                      style: TextStyle(
                                        color: p.emerald,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 184,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: catalog.reciters.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final reciter = catalog.reciters[index];
                          return _ReciterCard(
                            reciter: reciter,
                            onTap: () => _openPlaylist(
                              context,
                              catalog.playlistForReciter(reciter),
                              arabicHeader: reciter.arabicName.isNotEmpty
                                  ? reciter.arabicName
                                  : reciter.name,
                            ),
                            onQuickPlay: () {
                              HapticFeedback.lightImpact();
                              player.playPlaylist(
                                catalog.playlistForReciter(reciter),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                      child: Text(
                        s.pick('Quran Playlists', 'قوائم القرآن'),
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(color: p.textPrimary),
                      ),
                    ),
                    SizedBox(
                      height: 204,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: catalog.quranPlaylists.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, index) {
                          final pl = catalog.quranPlaylists[index];
                          return _PlaylistCard(
                            playlist: pl,
                            onTap: () => _openPlaylist(context, pl),
                            onPlay: () {
                              HapticFeedback.lightImpact();
                              player.playPlaylist(pl);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                  if (showHalal) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                      child: Text(
                        s.pick('Halal Music', 'أناشيد حلال'),
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(color: p.textPrimary),
                      ),
                    ),
                    SizedBox(
                      height: 204,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: catalog.halalPlaylists.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, index) {
                          final pl = catalog.halalPlaylists[index];
                          return _PlaylistCard(
                            playlist: pl,
                            onTap: () => _openPlaylist(context, pl),
                            onPlay: () {
                              HapticFeedback.lightImpact();
                              player.playPlaylist(pl);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                  if (storage.recentTracks.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 24, 18, 12),
                      child: Text(
                        s.pick('Recent', 'الأخيرة'),
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(color: p.textPrimary),
                      ),
                    ),
                    SizedBox(
                      height: 128,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: storage.recentTracks.take(8).length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, idx) {
                          final track = storage.recentTracks[idx];
                          return AnimatedPressButton(
                            scaleDown: 0.95,
                            haptic: true,
                            onTap: () {
                              player.playTrack(
                                track,
                                contextQueue: storage.recentTracks,
                              );
                            },
                            child: SizedBox(
                              width: 96,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ArtworkTile(
                                    kind: track.kind,
                                    accentColor: track.accentColor,
                                    imageAsset: track.imageAsset,
                                    size: 88,
                                    borderRadius: 14,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 150),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _QuickNavHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _QuickNavHeaderDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 66;

  @override
  double get maxExtent => 66;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(covariant _QuickNavHeaderDelegate oldDelegate) => true;
}

class _AnimatedFilterBar extends StatelessWidget {
  const _AnimatedFilterBar({
    required this.selected,
    required this.onChanged,
  });

  final HomeFilter selected;
  final ValueChanged<HomeFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final tabs = <({HomeFilter value, String label})>[
      (value: HomeFilter.all, label: s.pick('All', 'الكل')),
      (value: HomeFilter.quran, label: s.pick('Surahs', 'السور')),
      (value: HomeFilter.halalMusic, label: s.pick('Nasheeds', 'أناشيد')),
    ];
    final index = tabs.indexWhere((t) => t.value == selected).clamp(0, 2);
    final startX = index == 0 ? -1.0 : (index == 1 ? 0.0 : 1.0);

    return GlassCard(
      borderRadius: 24,
      blur: 0,
      padding: const EdgeInsets.all(4),
      borderColor: p.glassBorder,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = constraints.maxWidth / tabs.length;
          return SizedBox(
            height: 38,
            child: Stack(
              children: [
                AnimatedAlign(
                  alignment: AlignmentDirectional(startX, 0),
                  duration: const Duration(milliseconds: 260),
                  curve: AppTheme.smoothCurve,
                  child: Container(
                    width: pillWidth,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.emerald,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: p.emerald.withValues(
                            alpha: p.isDark ? 0.30 : 0.22,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: tabs.map((tab) {
                    final active = tab.value == selected;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(tab.value),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: AppTheme.fastMotion,
                            curve: AppTheme.smoothCurve,
                            style: TextStyle(
                              fontFamily:
                                  Theme.of(
                                    context,
                                  ).textTheme.bodyMedium?.fontFamily,
                              color: active ? p.onAccent : p.textSecondary,
                              fontWeight: active
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              fontSize: 13,
                            ),
                            child: Text(tab.label, maxLines: 1),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CompactLoginCard extends StatelessWidget {
  const _CompactLoginCard({required this.onSignInTap});

  final VoidCallback onSignInTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);

    return GlassCard(
      borderRadius: 18,
      blur: 0,
      fillColor: Color.lerp(p.glassFill, p.emerald, p.isDark ? 0.14 : 0.06),
      borderColor: p.gold.withValues(alpha: p.isDark ? 0.34 : 0.36),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      onTap: onSignInTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.pick('Sign in to Sakinah', 'سجّل الدخول إلى سكينة'),
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.pick(
                    'Sync likes & playlists across devices',
                    'زامن الإعجابات والقوائم عبر أجهزتك',
                  ),
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: p.emerald,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: p.emerald.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              s.pick('Sign In', 'دخول'),
              style: TextStyle(
                color: p.onAccent,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopQuickChip extends StatelessWidget {
  const _TopQuickChip({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return AnimatedPressButton(
      scaleDown: 0.94,
      haptic: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: p.isDark ? 0.24 : 0.16)
              : (p.isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFF0E2A21).withValues(alpha: 0.04)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.78)
                : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15.5, color: accent),
              const SizedBox(width: 5),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: selected ? (p.isDark ? Colors.white : p.textPrimary) : p.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Luxury Liquid-Glass showcase card with dual-mode Dark OLED & sunlit Light
/// porcelain-glass craftsmanship, specular top refraction border, scenic
/// photography backdrop, and a luminous full-width CTA pill button inside.
class _BigFeatureCard extends StatelessWidget {
  const _BigFeatureCard({
    super.key,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.buttonIcon,
    required this.accentColor,
    required this.darkGradient,
    required this.lightGradient,
    required this.buttonGradient,
    required this.icon,
    required this.selected,
    required this.onCardTap,
    required this.onButtonTap,
    this.lightBadgeTextColor,
    this.imageAsset,
  });

  final String badge;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final IconData buttonIcon;
  final Color accentColor;
  final List<Color> darkGradient;
  final List<Color> lightGradient;
  final List<Color> buttonGradient;
  final IconData icon;
  final bool selected;
  final VoidCallback onCardTap;
  final VoidCallback onButtonTap;
  final Color? lightBadgeTextColor;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final isDark = p.isDark;
    final decodeW = (MediaQuery.sizeOf(context).width *
            MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(320, 900);

    final titleColor = isDark ? const Color(0xFFF6FAF8) : const Color(0xFF081C16);
    final subtitleColor = isDark
        ? Colors.white.withValues(alpha: 0.78)
        : const Color(0xFF334E45);
    final badgeColor = isDark
        ? AppTheme.goldSoft
        : (lightBadgeTextColor ?? accentColor);
    final ctaFg = isDark ? const Color(0xFF071510) : Colors.white;
    final borderColor = selected
        ? (isDark ? AppTheme.goldSoft : accentColor)
        : (isDark
              ? Colors.white.withValues(alpha: 0.18)
              : accentColor.withValues(alpha: 0.24));

    final content = Stack(
      children: [
        if (imageAsset != null && isDark)
          Positioned.fill(
            child: Opacity(
              opacity: 0.42,
              child: Image.asset(
                imageAsset!,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                cacheWidth: decodeW,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        // Crisp layered glass gradient overlay (pure luminous pearl-to-tint in Light mode)
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        darkGradient.first.withValues(alpha: 0.68),
                        darkGradient.last.withValues(alpha: 0.86),
                      ]
                    : [
                        const Color(0xFFFFFFFF),
                        lightGradient.first,
                      ],
              ),
            ),
          ),
        ),
        // Specular top-edge liquid-glass sheen (fade white -> white@0.0, NEVER Colors.transparent black!)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 52,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: isDark ? 0.13 : 0.65),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Subtle ambient corner tint orb (fade accent -> accent@0.0 to avoid dark interpolation ring)
        Positioned(
          top: -34,
          right: -26,
          child: IgnorePointer(
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accentColor.withValues(alpha: isDark ? 0.28 : 0.10),
                    accentColor.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(13, 13, 13, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.22)
                            : accentColor.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Icon(
                      icon,
                      color: isDark ? AppTheme.goldSoft : badgeColor,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.10)
                            : accentColor.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: badgeColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.35,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              // Luminous gradient CTA pill inside each 2x2 card
              AnimatedPressButton(
                scaleDown: 0.95,
                haptic: true,
                onTap: onButtonTap,
                child: Semantics(
                  button: true,
                  label: buttonLabel,
                  child: Container(
                    width: double.infinity,
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: buttonGradient,
                      ),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: Colors.white.withValues(
                          alpha: isDark ? 0.28 : 0.20,
                        ),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: buttonGradient.last.withValues(
                            alpha: isDark ? 0.34 : 0.26,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            buttonIcon,
                            color: ctaFg,
                            size: 17,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            buttonLabel,
                            maxLines: 1,
                            style: TextStyle(
                              color: ctaFg,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return RepaintBoundary(
      child: AnimatedPressButton(
        scaleDown: 0.97,
        haptic: true,
        onTap: onCardTap,
        child: AnimatedContainer(
          duration: AppTheme.fastMotion,
          curve: AppTheme.smoothCurve,
          height: 178,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: borderColor,
              width: selected ? 2.0 : 1.15,
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : const Color(0xFF0A1F18))
                    .withValues(alpha: isDark ? 0.34 : 0.08),
                blurRadius: isDark ? 16 : 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(23),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Compact frosted-glass Halal Mood Mix tile (Gym, Sleep, Motivation, Mega-Mix)
/// with 1-tap instant playback and full Dark/Light readability.
class _HalalMoodMixCard extends StatelessWidget {
  const _HalalMoodMixCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
    required this.onPlay,
    this.onSleepTimer,
    this.isShuffleMix = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback onPlay;
  final VoidCallback? onSleepTimer;
  final bool isShuffleMix;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final isDark = p.isDark;

    return GlassCard(
      borderRadius: 20,
      blur: 0,
      fillColor: isDark
          ? Color.lerp(p.glassFill, accent, 0.12)
          : Color.lerp(const Color(0xFFFFFFFF), accent, 0.05),
      borderColor: accent.withValues(alpha: isDark ? 0.34 : 0.26),
      padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top row: compact icon badge + FULL untruncated bold title
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.32),
                  ),
                ),
                child: Icon(icon, color: accent, size: 17),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    letterSpacing: -0.15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          // Bottom row: concise subtitle + optional timer + play/shuffle button
          Row(
            children: [
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (onSleepTimer != null) ...[
                const SizedBox(width: 5),
                AnimatedPressButton(
                  scaleDown: 0.88,
                  haptic: true,
                  onTap: onSleepTimer,
                  child: Tooltip(
                    message: AppStrings.of(context).pick(
                      'Sleep Timer',
                      'مؤقت النوم',
                    ),
                    child: Container(
                      key: const Key('home-mix-sleep-timer'),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: 0.40),
                        ),
                      ),
                      child: Icon(
                        Icons.timer_outlined,
                        color: accent,
                        size: 15,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              AnimatedPressButton(
                scaleDown: 0.88,
                haptic: true,
                onTap: onPlay,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.28),
                        blurRadius: 7,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    isShuffleMix
                        ? Icons.shuffle_rounded
                        : Icons.play_arrow_rounded,
                    color: isDark ? const Color(0xFF071510) : Colors.white,
                    size: isShuffleMix ? 15 : 18,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickToolCard extends StatelessWidget {
  const _QuickToolCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final isDark = p.isDark;

    return GlassCard(
      borderRadius: 20,
      blur: 0,
      fillColor: isDark
          ? Color.lerp(p.glassFill, accent, 0.10)
          : const Color(0xF5FFFFFF),
      borderColor: accent.withValues(alpha: isDark ? 0.34 : 0.24),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.20 : 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: accent.withValues(alpha: 0.36),
              ),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: p.textMuted,
          ),
        ],
      ),
    );
  }
}

class _ContinueListeningPill extends StatelessWidget {
  const _ContinueListeningPill({
    required this.track,
    required this.position,
    required this.onTap,
  });

  final AudioTrack track;
  final Duration position;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final mins = position.inMinutes;
    final secs = position.inSeconds.remainder(60).toString().padLeft(2, '0');

    return GlassCard(
      borderRadius: 18,
      blur: 0,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Row(
        children: [
          ArtworkTile(
            kind: track.kind,
            accentColor: track.accentColor,
            imageAsset: track.imageAsset,
            size: 40,
            borderRadius: 10,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  s.pick('Resume • $mins:$secs', 'متابعة • $mins:$secs'),
                  style: TextStyle(
                    color: p.emerald,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.emerald,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.play_arrow_rounded,
              color: p.onAccent,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReciterCard extends StatelessWidget {
  const _ReciterCard({
    required this.reciter,
    required this.onTap,
    required this.onQuickPlay,
  });

  final Reciter reciter;
  final VoidCallback onTap;
  final VoidCallback onQuickPlay;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final decodePx = (96 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(120, 320);
    final accentGold = p.isDark ? p.goldSoft : p.gold;

    return SizedBox(
      width: 128,
      child: GlassCard(
        borderRadius: 22,
        blur: 0,
        padding: const EdgeInsets.fromLTRB(10, 11, 10, 9),
        borderColor: reciter.featured
            ? p.gold.withValues(alpha: p.isDark ? 0.32 : 0.42)
            : p.glassBorder,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Centered double-ring circular portrait with glow shadow
            Center(
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    padding: const EdgeInsets.all(2.4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: reciter.featured
                            ? [
                                p.gold.withValues(alpha: 0.92),
                                p.emerald.withValues(alpha: 0.85),
                              ]
                            : [
                                p.emerald.withValues(alpha: 0.52),
                                p.gold.withValues(alpha: 0.35),
                              ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (reciter.featured ? p.gold : p.emerald)
                              .withValues(alpha: p.isDark ? 0.24 : 0.18),
                          blurRadius: 14,
                          spreadRadius: 0.5,
                        ),
                      ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.surface,
                      ),
                      child: ClipOval(
                        child: reciter.imageAsset != null
                            ? Image.asset(
                                reciter.imageAsset!,
                                fit: BoxFit.cover,
                                alignment: Alignment.center,
                                cacheWidth: decodePx,
                                errorBuilder: (_, _, _) => ColoredBox(
                                  color: p.surfaceElevated,
                                  child: Icon(
                                    Icons.person_rounded,
                                    color: p.textSecondary,
                                    size: 36,
                                  ),
                                ),
                              )
                            : ColoredBox(
                                color: p.surfaceElevated,
                                child: Icon(
                                  Icons.person_rounded,
                                  color: p.textSecondary,
                                  size: 36,
                                ),
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: AnimatedPressButton(
                      scaleDown: 0.86,
                      haptic: true,
                      onTap: onQuickPlay,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: p.emerald,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.surface, width: 2.2),
                          boxShadow: [
                            BoxShadow(
                              color: p.emerald.withValues(alpha: 0.30),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: p.onAccent,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              reciter.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 11.8,
                height: 1.15,
              ),
            ),
            if (reciter.arabicName.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                reciter.arabicName,
                maxLines: 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: accentGold,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({
    required this.playlist,
    required this.onTap,
    required this.onPlay,
  });

  final AudioPlaylist playlist;
  final VoidCallback onTap;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);

    return AnimatedPressButton(
      scaleDown: 0.96,
      haptic: true,
      onTap: onTap,
      child: SizedBox(
        width: 148,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ArtworkTile(
                  kind: playlist.kind,
                  accentColor: playlist.accentColor,
                  secondaryColor: playlist.secondaryColor,
                  imageAsset: playlist.imageAsset,
                  size: 148,
                  borderRadius: 18,
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: AnimatedPressButton(
                    scaleDown: 0.88,
                    haptic: true,
                    onTap: onPlay,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.emerald,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: p.onAccent,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              playlist.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            Text(
              s.pick(
                '${playlist.tracks.length} tracks',
                '${playlist.tracks.length} مقطع',
              ),
              style: TextStyle(color: p.textMuted, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
