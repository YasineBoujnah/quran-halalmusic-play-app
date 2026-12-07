import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/noor_ai_screen.dart';
import 'screens/search_screen.dart';
import 'services/audio_player_service.dart';
import 'services/catalog_provider.dart';
import 'services/storage_service.dart';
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
  });

  final CatalogProvider? catalogProvider;
  final StorageService? storageService;
  final AudioPlayerService? audioPlayerService;

  @override
  State<NoorifyApp> createState() => _NoorifyAppState();
}

class _NoorifyAppState extends State<NoorifyApp> {
  late final StorageService _storage;
  late final CatalogProvider _catalog;
  late final AudioPlayerService _player;
  late final bool _ownsServices;

  @override
  void initState() {
    super.initState();
    _ownsServices = widget.catalogProvider == null &&
        widget.storageService == null &&
        widget.audioPlayerService == null;
    _storage = widget.storageService ?? StorageService()
      ..init();
    _catalog = widget.catalogProvider ?? CatalogProvider()
      ..init();
    _player = widget.audioPlayerService ??
        AudioPlayerService(storage: _storage);
  }

  @override
  void dispose() {
    if (_ownsServices) {
      _player.dispose();
      _catalog.dispose();
      _storage.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<StorageService>.value(value: _storage),
        ChangeNotifierProvider<CatalogProvider>.value(value: _catalog),
        ChangeNotifierProvider<AudioPlayerService>.value(value: _player),
      ],
      child: MaterialApp(
        title: 'Noorify • Quran & Halal Audio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme(),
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
      HomeScreen(
        onOpenAiTab: () => setState(() => _tabIndex = 2),
        onOpenSearchTab: () => setState(() => _tabIndex = 1),
      ),
      const SearchScreen(),
      const NoorAiScreen(),
      const LibraryScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          IndexedStack(
            index: _tabIndex,
            children: pages,
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MiniPlayer(),
          ),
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
            icon: Icon(Icons.auto_awesome_outlined),
            activeIcon: Icon(Icons.auto_awesome_rounded),
            label: 'Noor AI',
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
