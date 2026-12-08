import 'package:flutter/material.dart';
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
  runApp(const NoorifyApp());
}

/// Root application widget for Noorify — Quran & Halal Audio.
class NoorifyApp extends StatefulWidget {
  const NoorifyApp({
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
  State<NoorifyApp> createState() => _NoorifyAppState();
}

class _NoorifyAppState extends State<NoorifyApp> {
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
        (AudioPlayerService(
          storage: _storage,
          downloads: _downloads,
          ads: _ads,
          downloadAccess: _downloadAccess,
        )..initBackgroundControls());
    _initializeLocalState();
  }

  Future<void> _initializeLocalState() async {
    await Future.wait([
      _storage.init(),
      _downloads.init(),
      _downloadAccess.init(),
      _authSync.init(),
      _catalog.init(),
    ]);
    _ads.preloadInterstitial();
    await _player.restoreLastSession();
  }

  @override
  void dispose() {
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
        title: 'Noorify • Quran & Halal Audio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme(),
        builder: (context, child) => AdBreakListener(
          navigatorKey: _navigatorKey,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const MainShell(),
      ),
    );
  }
}

/// Spotify-style bottom navigation shell with persistent floating Mini-Player.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenSearchTab: () => setState(() => _tabIndex = 1)),
      const SearchScreen(),
      const LibraryScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          IndexedStack(index: _tabIndex, children: pages),
          const Positioned(left: 0, right: 0, bottom: 0, child: MiniPlayer()),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (idx) => setState(() => _tabIndex = idx),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search_rounded),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music_outlined),
            activeIcon: Icon(Icons.library_music_rounded),
            label: 'Library',
          ),
        ],
      ),
    );
  }
}
