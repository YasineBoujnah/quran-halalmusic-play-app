import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'services/ad_service.dart';
import 'services/audio_player_service.dart';
import 'services/auth_sync_service.dart';
import 'services/catalog_provider.dart';
import 'services/download_access_service.dart';
import 'services/download_service.dart';
import 'services/storage_service.dart';
import 'widgets/ad_break_overlay.dart';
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
  });

  final CatalogProvider? catalogProvider;
  final StorageService? storageService;
  final AudioPlayerService? audioPlayerService;
  final DownloadService? downloadService;
  final DownloadAccessService? downloadAccessService;
  final AuthSyncService? authSyncService;
  final AdService? adService;

  @override
  State<SakinahApp> createState() => _SakinahAppState();
}

class _SakinahAppState extends State<SakinahApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final StorageService _storage;
  late final DownloadService _downloads;
  late final DownloadAccessService _downloadAccess;
  late final AuthSyncService _authSync;
  late final AdService _ads;
  late final CatalogProvider _catalog;
  late final AudioPlayerService _player;

  late final bool _ownsStorage;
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

  @override
  void initState() {
    super.initState();
    _ownsStorage = widget.storageService == null;
    _ownsDownloads = widget.downloadService == null;
    _ownsDownloadAccess = widget.downloadAccessService == null;
    _ownsAuthSync = widget.authSyncService == null;
    _ownsAds = widget.adService == null;
    _ownsCatalog = widget.catalogProvider == null;
    _ownsPlayer = widget.audioPlayerService == null;

    _storage = widget.storageService ?? StorageService();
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
        );
    _initializeApp();
    _authSync.addListener(_onAuthChanged);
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
    }
  }

  Future<void> _initializeApp() async {
    // Critical path for instant first interactive paint
    await Future.wait([_storage.init(), _catalog.init()]);
    await Future.wait([_downloads.init(), _authSync.init()]);
    await _player.restoreLastSession();

    // Defer heavy native SDK warmup (AdMob, Play Billing, AudioService)
    // until after the first frame so cold launch stays silky smooth.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_warmUpPlatformServices());
      unawaited(_dismissSplashAfterDelay());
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
    if (!mounted) return;
    final account = _authSync.account;
    if (account != null) {
      final token = _authSync.googleIdToken ??
          await _authSync.refreshGoogleIdTokenSilently();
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
    _authSync.removeListener(_onAuthChanged);
    if (_ownsPlayer) _player.dispose();
    if (_ownsCatalog) _catalog.dispose();
    if (_ownsAds) _ads.dispose();
    if (_ownsAuthSync) _authSync.dispose();
    if (_ownsDownloads) _downloads.dispose();
    if (_ownsDownloadAccess) _downloadAccess.dispose();
    if (_ownsStorage) _storage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<StorageService>.value(value: _storage),
        ChangeNotifierProvider<DownloadService>.value(value: _downloads),
        ChangeNotifierProvider<DownloadAccessService>.value(
          value: _downloadAccess,
        ),
        ChangeNotifierProvider<AuthSyncService>.value(value: _authSync),
        ChangeNotifierProvider<AdService>.value(value: _ads),
        ChangeNotifierProvider<CatalogProvider>.value(value: _catalog),
        ChangeNotifierProvider<AudioPlayerService>.value(value: _player),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'Sakinah • Quran & Halal Audio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme(),
        builder: (context, child) => AdBreakListener(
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
        home: const MainShell(),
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

/// Minimal floating-dock navigation shell with smooth tab fade and MiniPlayer.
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
    HapticFeedback.selectionClick();
    setState(() => _tabIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: true,
      body: Stack(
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
                  onTap: _selectTab,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Preserves scroll position across tabs while animating opacity smoothly.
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
                child: TickerMode(enabled: i == index, child: children[i]),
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
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset > 0 ? bottomInset : 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0A100E).withValues(alpha: 0.88),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _DockItem(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  selected: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
                _DockItem(
                  label: 'Search',
                  icon: Icons.search_rounded,
                  activeIcon: Icons.search_rounded,
                  selected: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
                _DockItem(
                  label: 'Library',
                  icon: Icons.library_music_outlined,
                  activeIcon: Icons.library_music_rounded,
                  selected: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
              ],
            ),
          ),
        ),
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.emerald.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? activeIcon : icon,
              size: 22,
              color: selected ? AppTheme.emerald : AppTheme.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppTheme.emerald : AppTheme.textMuted,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
