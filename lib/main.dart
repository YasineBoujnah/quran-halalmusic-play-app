import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'models/app_notification.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/salat_screen.dart';
import 'screens/search_screen.dart';
import 'services/ad_service.dart';
import 'services/audio_player_service.dart';
import 'services/auth_sync_service.dart';
import 'services/catalog_provider.dart';
import 'services/download_access_service.dart';
import 'services/download_service.dart';
import 'services/khatmah_streak_service.dart';
import 'services/notification_center_service.dart';
import 'services/salat_service.dart';
import 'services/settings_service.dart';
import 'services/storage_service.dart';
import 'services/update_check_service.dart';
import 'widgets/ad_break_overlay.dart';
import 'widgets/glass_surface.dart';
import 'widgets/mini_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const SakinahApp());
}

/// Backward-compatible alias for tests or callers importing `NoorifyApp`.
typedef NoorifyApp = SakinahApp;

/// Root application widget for Sakinah — Quran & Halal Audio.
class SakinahApp extends StatefulWidget {
  const SakinahApp({
    super.key,
    this.catalogProvider,
    this.storageService,
    this.audioPlayerService,
    this.downloadService,
    this.downloadAccessService,
    this.authSyncService,
    this.adService,
    this.settingsService,
    this.salatService,
    this.khatmahStreakService,
    this.notificationCenterService,
    this.updateCheckService,
  });

  final CatalogProvider? catalogProvider;
  final StorageService? storageService;
  final AudioPlayerService? audioPlayerService;
  final DownloadService? downloadService;
  final DownloadAccessService? downloadAccessService;
  final AuthSyncService? authSyncService;
  final AdService? adService;
  final SettingsService? settingsService;
  final SalatService? salatService;
  final KhatmahStreakService? khatmahStreakService;
  final NotificationCenterService? notificationCenterService;
  final UpdateCheckService? updateCheckService;

  @override
  State<SakinahApp> createState() => _SakinahAppState();
}

class _SakinahAppState extends State<SakinahApp> with WidgetsBindingObserver {
  static const _platformChannel = MethodChannel(
    'com.noorify.app.quran_app/platform',
  );

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final StorageService _storage;
  late final SettingsService _settings;
  late final SalatService _salat;
  late final KhatmahStreakService _khatmah;
  late final NotificationCenterService _notifications;
  late final UpdateCheckService _updateCheck;
  late final DownloadService _downloads;
  late final DownloadAccessService _downloadAccess;
  late final AuthSyncService _authSync;
  late final AdService _ads;
  late final CatalogProvider _catalog;
  late final AudioPlayerService _player;

  late final bool _ownsStorage;
  late final bool _ownsSettings;
  late final bool _ownsSalat;
  late final bool _ownsKhatmah;
  late final bool _ownsNotifications;
  late final bool _ownsUpdateCheck;
  late final bool _ownsDownloads;
  late final bool _ownsDownloadAccess;
  late final bool _ownsAuthSync;
  late final bool _ownsAds;
  late final bool _ownsCatalog;
  late final bool _ownsPlayer;
  bool _showSplash = true;
  bool _hideSplashMounted = true;
  String? _lastSyncedEmail;
  String? _lastSyncedToken;
  String? _lastSyncedLanguage;
  Timer? _khatmahCloudDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsStorage = widget.storageService == null;
    _ownsSettings = widget.settingsService == null;
    _ownsSalat = widget.salatService == null;
    _ownsKhatmah = widget.khatmahStreakService == null;
    _ownsNotifications = widget.notificationCenterService == null;
    _ownsUpdateCheck = widget.updateCheckService == null;
    _ownsDownloads = widget.downloadService == null;
    _ownsDownloadAccess = widget.downloadAccessService == null;
    _ownsAuthSync = widget.authSyncService == null;
    _ownsAds = widget.adService == null;
    _ownsCatalog = widget.catalogProvider == null;
    _ownsPlayer = widget.audioPlayerService == null;

    _storage = widget.storageService ?? StorageService();
    _settings = widget.settingsService ?? SettingsService();
    _salat = widget.salatService ?? SalatService();
    _khatmah =
        widget.khatmahStreakService ??
        KhatmahStreakService(skipPrefsInit: _storage.skipPrefsInit);
    _notifications =
        widget.notificationCenterService ??
        NotificationCenterService(
          skipPrefsInit: _storage.skipPrefsInit,
          skipPlatformChannel: _storage.skipPrefsInit,
        );
    _khatmah.onMedalUnlocked = (medal) {
      unawaited(
        _notifications.sendNotification(
          title: 'Medal Unlocked: ${medal.titleEn}',
          body: 'MashaAllah! You earned "${medal.titleEn}" (${medal.descEn}).',
          category: NotificationCategory.medal,
          isImportant: true,
          source: 'achievement',
        ),
      );
    };
    _khatmah.onDailyGoalReached = () {
      unawaited(
        _notifications.sendNotification(
          title: 'Daily Quran Goal Complete!',
          body:
              'Alhamdulillah! You reached today\'s goal and kept your ${_khatmah.currentStreakDays}-day streak alive.',
          category: NotificationCategory.goal,
          isImportant: true,
          source: 'achievement',
        ),
      );
    };
    _updateCheck =
        widget.updateCheckService ??
        UpdateCheckService(
          skipPrefsInit: _storage.skipPrefsInit,
          skipPlatformChannel: _storage.skipPrefsInit,
        );
    _updateCheck.onUpdateFound = (info) {
      unawaited(
        _notifications.sendNotification(
          dedupeId: 'update_${info.latestVersion}',
          title: 'Sakinah ${info.tagName} Available',
          body:
              'A new update (${info.latestVersion}) is ready to install from GitHub Releases.',
          category: NotificationCategory.update,
          isImportant: true,
          source: 'update',
        ),
      );
    };
    _downloadAccess = widget.downloadAccessService ?? DownloadAccessService();
    _downloads =
        widget.downloadService ?? DownloadService(access: _downloadAccess);
    _authSync = widget.authSyncService ?? AuthSyncService(storage: _storage);
    _ads = widget.adService ?? AdService();
    _catalog = widget.catalogProvider ?? CatalogProvider();
    _player =
        widget.audioPlayerService ??
        AudioPlayerService(
          storage: _storage,
          downloads: _downloads,
          ads: _ads,
          downloadAccess: _downloadAccess,
          khatmah: _khatmah,
        );
    _settings.onSleepTimerExpired = _handleSleepTimerExpired;
    _lastSyncedLanguage = _settings.language.code;
    _settings.addListener(_onSettingsChanged);
    _khatmah.addListener(_onKhatmahChanged);
    _initializeApp();
    _authSync.addListener(_onAuthChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_handlePendingWidgetAction());
    }
  }

  void _onSettingsChanged() {
    final code = _settings.language.code;
    if (_lastSyncedLanguage == code) return;
    _lastSyncedLanguage = code;
    _salat.setLanguageCode(code);
  }

  void _onKhatmahChanged() {
    if (!_ownsKhatmah) return;
    final account = _authSync.account;
    if (account == null || _khatmah.isSyncing) return;
    _khatmahCloudDebounce?.cancel();
    _khatmahCloudDebounce = Timer(const Duration(seconds: 6), () {
      if (!mounted) return;
      final acc = _authSync.account;
      if (acc == null) return;
      unawaited(
        _khatmah.syncWithFirebaseBackend(
          email: acc.email,
          idToken: _authSync.googleIdToken,
        ),
      );
    });
  }

  void _handleSleepTimerExpired() {
    if (!mounted) return;
    if (_player.isPlaying) {
      unawaited(_player.togglePlayPause());
    }
  }

  void _onAuthChanged() {
    final account = _authSync.account;
    final token = _authSync.googleIdToken;
    if (account == null) {
      if (_lastSyncedEmail != null) {
        _lastSyncedEmail = null;
        _lastSyncedToken = null;
        unawaited(_downloadAccess.clearServerEntitlement());
      }
      return;
    }
    final email = account.email.trim().toLowerCase();
    if (_lastSyncedEmail == email && _lastSyncedToken == token) return;
    _lastSyncedEmail = email;
    _lastSyncedToken = token;
    unawaited(_syncRemoteAccountAndEntitlement(email: email, idToken: token));
  }

  Future<void> _syncRemoteAccountAndEntitlement({
    required String email,
    String? idToken,
  }) async {
    final suspended = await _downloadAccess.syncRemoteEntitlement(
      email: email,
      idToken: idToken,
    );
    if (suspended && mounted && _authSync.isSignedIn) {
      await _authSync.signOut();
      return;
    }
    if (mounted && _ownsKhatmah) {
      unawaited(
        _khatmah.syncWithFirebaseBackend(email: email, idToken: idToken),
      );
    }
    if (mounted && _ownsNotifications) {
      unawaited(
        _notifications.syncImportantWithCloud(email: email, idToken: idToken),
      );
    }
  }

  Future<void> _handlePendingWidgetAction() async {
    if (!_ownsSalat) return;
    try {
      final action = await _platformChannel.invokeMethod<String>(
        'consumeLaunchAction',
      );
      if (!mounted || action == null || action.isEmpty) return;
      if (action == 'play_quran') {
        if (_player.currentTrack != null) {
          if (!_player.isPlaying) {
            await _player.togglePlayPause();
          }
        } else if (_catalog.quranPlaylists.isNotEmpty) {
          await _player.playPlaylist(_catalog.quranPlaylists.first);
        }
      } else if (action == 'open_salat') {
        _navigatorKey.currentState?.push(
          AppTheme.smoothRoute<void>(const SalatScreen()),
        );
      } else if (action == 'open_notifications') {
        _navigatorKey.currentState?.push(
          AppTheme.smoothRoute<void>(const NotificationsScreen()),
        );
      }
    } catch (_) {
      // Safe no-op on non-Android platforms or tests.
    }
  }

  Future<void> _initializeApp() async {
    // Critical path for instant first interactive paint (includes saved theme)
    await Future.wait([_storage.init(), _catalog.init(), _settings.init()]);
    _lastSyncedLanguage = _settings.language.code;
    _salat.setLanguageCode(_settings.language.code);
    await Future.wait([_downloads.init(), _authSync.init()]);
    await _player.restoreLastSession();

    // Defer heavy native SDK warmup (AdMob, Play Billing, AudioService, Release check)
    // until after the first frame so cold launch stays silky smooth.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_warmUpPlatformServices());
      unawaited(_dismissSplashAfterDelay());
      unawaited(_handlePendingWidgetAction());
    });
  }

  Future<void> _dismissSplashAfterDelay() async {
    await Future<void>.delayed(const Duration(milliseconds: 950));
    if (!mounted) return;
    setState(() => _showSplash = false);
    await Future<void>.delayed(const Duration(milliseconds: 380));
    if (!mounted) return;
    setState(() => _hideSplashMounted = false);
  }

  Future<void> _warmUpPlatformServices() async {
    await _downloadAccess.init();
    unawaited(_salat.init());
    unawaited(_khatmah.init());
    unawaited(_notifications.init());
    if (_ownsUpdateCheck) {
      unawaited(_updateCheck.init(autoCheck: true));
    }
    if (!mounted) return;
    final account = _authSync.account;
    if (account != null) {
      // Use only the already-cached ID token on cold launch so Android Credential
      // Manager never pops up the account picker automatically at startup.
      final token = _authSync.googleIdToken;
      _lastSyncedEmail = account.email.trim().toLowerCase();
      _lastSyncedToken = token;
      unawaited(
        _syncRemoteAccountAndEntitlement(
          email: account.email,
          idToken: token,
        ),
      );
    }
    _ads.preloadInterstitial();
    if (_ownsPlayer) {
      await _player.initBackgroundControls();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _khatmahCloudDebounce?.cancel();
    _khatmah.removeListener(_onKhatmahChanged);
    _authSync.removeListener(_onAuthChanged);
    _settings.removeListener(_onSettingsChanged);
    if (_settings.onSleepTimerExpired == _handleSleepTimerExpired) {
      _settings.onSleepTimerExpired = null;
    }
    if (_ownsPlayer) _player.dispose();
    if (_ownsCatalog) _catalog.dispose();
    if (_ownsAds) _ads.dispose();
    if (_ownsAuthSync) _authSync.dispose();
    if (_ownsDownloads) _downloads.dispose();
    if (_ownsDownloadAccess) _downloadAccess.dispose();
    if (_ownsUpdateCheck) _updateCheck.dispose();
    if (_ownsNotifications) _notifications.dispose();
    if (_ownsKhatmah) _khatmah.dispose();
    if (_ownsSalat) _salat.dispose();
    if (_ownsSettings) _settings.dispose();
    if (_ownsStorage) _storage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<StorageService>.value(value: _storage),
        ChangeNotifierProvider<SettingsService>.value(value: _settings),
        ChangeNotifierProvider<SalatService>.value(value: _salat),
        ChangeNotifierProvider<KhatmahStreakService>.value(value: _khatmah),
        ChangeNotifierProvider<NotificationCenterService>.value(
          value: _notifications,
        ),
        ChangeNotifierProvider<UpdateCheckService>.value(value: _updateCheck),
        ChangeNotifierProvider<DownloadService>.value(value: _downloads),
        ChangeNotifierProvider<DownloadAccessService>.value(
          value: _downloadAccess,
        ),
        ChangeNotifierProvider<AuthSyncService>.value(value: _authSync),
        ChangeNotifierProvider<AdService>.value(value: _ads),
        ChangeNotifierProvider<CatalogProvider>.value(value: _catalog),
        ChangeNotifierProvider<AudioPlayerService>.value(value: _player),
      ],
      child: Consumer<SettingsService>(
        builder: (context, settings, _) => MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Sakinah • Quran & Halal Audio',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: settings.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 280),
          themeAnimationCurve: AppTheme.smoothCurve,
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final palette = AppTheme.palette(context);
            final overlayStyle = SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: palette.background,
              systemNavigationBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
            );
            final textDirection = settings.language.isArabic
                ? TextDirection.rtl
                : TextDirection.ltr;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: Directionality(
                textDirection: textDirection,
                child: AdBreakListener(
                  navigatorKey: _navigatorKey,
                  child: Stack(
                    children: [
                      child ?? const SizedBox.shrink(),
                      if (_hideSplashMounted)
                        IgnorePointer(
                          ignoring: !_showSplash,
                          child: AnimatedOpacity(
                            opacity: _showSplash ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 360),
                            curve: Curves.easeOutCubic,
                            child: const _SakinahLaunchOverlay(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
          home: AnimatedSwitcher(
            duration: AppTheme.mediumMotion,
            switchInCurve: AppTheme.smoothCurve,
            switchOutCurve: Curves.easeInCubic,
            child: settings.onboardingCompleted
                ? const MainShell(key: ValueKey('main-shell'))
                : const OnboardingScreen(key: ValueKey('onboarding')),
          ),
        ),
      ),
    );
  }
}

class _SakinahLaunchOverlay extends StatelessWidget {
  const _SakinahLaunchOverlay();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF060D0B),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.15),
            radius: 0.95,
            colors: [
              Color(0xFF144232),
              Color(0xFF091B15),
              Color(0xFF050908),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                  border: Border.fromBorderSide(
                    BorderSide(color: Color(0x99E2C275), width: 1.8),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x5522C58B),
                      blurRadius: 36,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(26)),
                  child: Image(
                    image: AssetImage('assets/images/app_icon.png'),
                    width: 108,
                    height: 108,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              SizedBox(height: 22),
              Text(
                'Sakinah',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  decoration: TextDecoration.none,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'سَكِينَة',
                style: TextStyle(
                  color: Color(0xFFF2DCA0),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.none,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Quran & Halal Audio',
                style: TextStyle(
                  color: Color(0xFF98A9A3),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.4,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Minimal floating-dock navigation shell with glass backdrop, smooth tab
/// transitions, sliding pill indicator, and MiniPlayer.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  late final List<Widget> _pages = [
    HomeScreen(onOpenSearchTab: () => _selectTab(1)),
    const SearchScreen(),
    const LibraryScreen(),
  ];

  void _selectTab(int idx) {
    if (_tabIndex == idx) return;
    if (context.read<SettingsService>().hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() => _tabIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.palette(context);
    final glassEnabled = context.select<SettingsService, bool>(
      (s) => s.glassEnabled,
    );

    return Scaffold(
      backgroundColor: palette.background,
      extendBody: true,
      body: GlassBackdrop(
        enabled: glassEnabled,
        child: Stack(
          children: [
            _FadeIndexedStack(index: _tabIndex, children: _pages),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MiniPlayer(),
                  _GlassBottomDock(
                    key: const Key('bottom-dock'),
                    currentIndex: _tabIndex,
                    glassEnabled: glassEnabled,
                    onTap: _selectTab,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Preserves scroll position across tabs while animating opacity and a subtle
/// directional slide smoothly.
class _FadeIndexedStack extends StatelessWidget {
  const _FadeIndexedStack({
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          ExcludeSemantics(
            excluding: i != index,
            child: IgnorePointer(
              ignoring: i != index,
              child: AnimatedOpacity(
                opacity: i == index ? 1.0 : 0.0,
                duration: AppTheme.fastMotion,
                curve: AppTheme.smoothCurve,
                child: AnimatedSlide(
                  offset: i == index
                      ? Offset.zero
                      : Offset(i < index ? -0.03 : 0.03, 0.012),
                  duration: AppTheme.fastMotion,
                  curve: AppTheme.smoothCurve,
                  child: TickerMode(
                    enabled: i == index,
                    child: RepaintBoundary(child: children[i]),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GlassBottomDock extends StatelessWidget {
  const _GlassBottomDock({
    super.key,
    required this.currentIndex,
    required this.glassEnabled,
    required this.onTap,
  });

  final int currentIndex;
  final bool glassEnabled;
  final ValueChanged<int> onTap;

  static const _tabs = [
    (
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    (
      label: 'Search',
      icon: Icons.search_rounded,
      activeIcon: Icons.search_rounded,
    ),
    (
      label: 'Library',
      icon: Icons.library_music_outlined,
      activeIcon: Icons.library_music_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final palette = AppTheme.palette(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final clampedIndex = currentIndex.clamp(0, _tabs.length - 1);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final visualX = -1.0 + (2.0 * clampedIndex / (_tabs.length - 1));
    final pillAlignment = Alignment(isRtl ? -visualX : visualX, 0);
    final labels = [
      s.pick('Home', 'الرئيسية'),
      s.pick('Search', 'بحث'),
      s.pick('Library', 'مكتبتي'),
    ];

    final dockSurface = Container(
      padding: EdgeInsets.fromLTRB(
        14,
        8,
        14,
        bottomInset > 0 ? bottomInset : 10,
      ),
      decoration: BoxDecoration(
        color: glassEnabled
            ? palette.navBarFill
            : palette.surface.withValues(alpha: 0.96),
        border: Border(
          top: BorderSide(color: palette.glassBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: palette.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : const Color(0xFF0E2A21).withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedAlign(
              alignment: pillAlignment,
              duration: const Duration(milliseconds: 240),
              curve: AppTheme.smoothCurve,
              child: FractionallySizedBox(
                widthFactor: 1 / _tabs.length,
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: AnimatedContainer(
                    duration: AppTheme.fastMotion,
                    curve: AppTheme.smoothCurve,
                    decoration: BoxDecoration(
                      color: palette.emerald.withValues(
                        alpha: palette.isDark ? 0.16 : 0.13,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: palette.emerald.withValues(
                          alpha: palette.isDark ? 0.28 : 0.22,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: _DockItem(
                      label: labels[i],
                      icon: _tabs[i].icon,
                      activeIcon: _tabs[i].activeIcon,
                      selected: clampedIndex == i,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    return RepaintBoundary(
      child: ClipRect(
        child: glassEnabled
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: dockSurface,
              )
            : dockSurface,
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.palette(context);
    final activeColor = palette.emerald;
    final inactiveColor = palette.textMuted;

    return AnimatedPressButton(
      onTap: onTap,
      scaleDown: 0.94,
      haptic: false,
      child: SizedBox(
        height: 44,
        child: Center(
          child: AnimatedScale(
            scale: selected ? 1.03 : 0.96,
            duration: AppTheme.fastMotion,
            curve: AppTheme.smoothCurve,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: AppTheme.fastMotion,
                    switchInCurve: AppTheme.smoothCurve,
                    switchOutCurve: AppTheme.smoothCurve,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Icon(
                      selected ? activeIcon : icon,
                      key: ValueKey<bool>(selected),
                      size: 21,
                      color: selected ? activeColor : inactiveColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: AnimatedDefaultTextStyle(
                      duration: AppTheme.fastMotion,
                      curve: AppTheme.smoothCurve,
                      style: TextStyle(
                        color: selected ? activeColor : inactiveColor,
                        fontSize: 12.5,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
