import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/auth_sync_service.dart';
import '../services/catalog_provider.dart';
import '../services/download_access_service.dart';
import '../services/storage_service.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/user_avatar.dart';
import 'account_sync_screen.dart';
import 'auth_screen.dart';
import 'playlist_detail_screen.dart';
import 'subscription_screen.dart';

enum HomeFilter { all, quran, halalMusic }

/// Minimal, serene Sakinah Home screen with 1-tap play and smooth transitions.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenSearchTab});

  final VoidCallback onOpenSearchTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeFilter _filter = HomeFilter.all;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Sabah al-Khair';
    if (hour < 17) return 'Assalamu Alaikum';
    return 'Peaceful Evening';
  }

  void _setFilter(HomeFilter next) {
    HapticFeedback.selectionClick();
    setState(() => _filter = _filter == next ? HomeFilter.all : next);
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

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final player = context.read<AudioPlayerService>();
    final currentTrackId = context.select<AudioPlayerService, String?>(
      (p) => p.currentTrack?.id,
    );
    final isPlaying = context.select<AudioPlayerService, bool>(
      (p) => p.isPlaying,
    );
    final storage = context.watch<StorageService>();
    final authSync = context.watch<AuthSyncService>();
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );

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

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E261E), AppTheme.background, AppTheme.background],
          stops: [0.0, 0.26, 1.0],
        ),
      ),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Minimal header: icon + greeting on left, Plus + Avatar on right
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: AppTheme.gold.withValues(alpha: 0.45),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              'assets/images/app_icon.png',
                              fit: BoxFit.cover,
                              cacheWidth: logoCachePx,
                              errorBuilder: (_, _, _) => Image.asset(
                                'assets/images/noorify_logo.jpg',
                                fit: BoxFit.cover,
                                cacheWidth: logoCachePx,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.mosque_rounded,
                                  color: AppTheme.emerald,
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
                                ? 'Salam, ${authSync.account!.displayName}'
                                : _greeting(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(
                              context,
                            ).textTheme.headlineMedium?.copyWith(fontSize: 21),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: hasSub
                                ? AppTheme.emerald.withValues(alpha: 0.16)
                                : AppTheme.gold,
                            foregroundColor: hasSub
                                ? AppTheme.emerald
                                : const Color(0xFF141005),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: hasSub
                                  ? BorderSide(
                                      color: AppTheme.emerald.withValues(
                                        alpha: 0.6,
                                      ),
                                    )
                                  : BorderSide.none,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              AppTheme.smoothRoute<void>(
                                const SubscriptionScreen(),
                              ),
                            );
                          },
                          icon: Icon(
                            hasSub
                                ? Icons.verified_rounded
                                : Icons.workspace_premium_rounded,
                            size: 15,
                          ),
                          label: Text(
                            hasSub ? 'Plus' : 'Subscribe',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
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
                                : 'Sign In',
                            child: UserAvatar(
                              account: authSync.account,
                              radius: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Compact 1-tap Sign-In card when signed out
                    if (!authSync.isSignedIn) ...[
                      _CompactLoginCard(
                        onSignInTap: () {
                          Navigator.of(context).push(
                            AppTheme.smoothRoute<void>(const AuthScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Two visual Quran & Halal Music chooser cards (tap = filter, play icon = 1-tap listen)
                    Row(
                      children: [
                        Expanded(
                          child: _CategoryHeroCard(
                            title: 'Quran',
                            arabicLabel: 'القرآن الكريم',
                            gradientColors: const [
                              Color(0xFF159B6E),
                              Color(0xFF073B2B),
                            ],
                            imageAsset: 'assets/images/quran_cover.jpg',
                            selected: _filter == HomeFilter.quran,
                            onTap: () => _setFilter(HomeFilter.quran),
                            onQuickPlay: catalog.quranPlaylists.isEmpty
                                ? null
                                : () {
                                    HapticFeedback.lightImpact();
                                    player.playPlaylist(
                                      catalog.quranPlaylists.first,
                                    );
                                  },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CategoryHeroCard(
                            title: 'Halal Music',
                            arabicLabel: 'أناشيد حلال',
                            gradientColors: const [
                              Color(0xFFC59F49),
                              Color(0xFF4F3B0E),
                            ],
                            imageAsset: 'assets/images/halal_music_cover.jpg',
                            selected: _filter == HomeFilter.halalMusic,
                            onTap: () => _setFilter(HomeFilter.halalMusic),
                            onQuickPlay: catalog.halalPlaylists.isEmpty
                                ? null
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

                    if (_filter != HomeFilter.all) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () =>
                              setState(() => _filter = HomeFilter.all),
                          icon: const Icon(Icons.close_rounded, size: 15),
                          label: const Text(
                            'Show All',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                    ],

                    if (showContinue) ...[
                      const SizedBox(height: 14),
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
          ),

          // Smooth animated body sections
          SliverToBoxAdapter(
            child: AnimatedSwitcher(
              duration: AppTheme.mediumMotion,
              switchInCurve: AppTheme.smoothCurve,
              switchOutCurve: Curves.easeInCubic,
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
                            'Reciters',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (!catalog.fetchedMoreReciters)
                            TextButton(
                              onPressed: catalog.loadingMoreReciters
                                  ? null
                                  : catalog.loadMoreOnlineReciters,
                              child: catalog.loadingMoreReciters
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'More',
                                      style: TextStyle(
                                        color: AppTheme.emerald,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 162,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: catalog.reciters.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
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
                        'Quran Playlists',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    SizedBox(
                      height: 192,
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
                        'Halal Music',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    SizedBox(
                      height: 192,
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
                        'Recent',
                        style: Theme.of(context).textTheme.titleLarge,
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
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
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
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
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
    );
  }
}

class _CompactLoginCard extends StatelessWidget {
  const _CompactLoginCard({required this.onSignInTap});

  final VoidCallback onSignInTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSignInTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF143528), Color(0xFF0D1B16)],
            ),
            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sign in to Sakinah',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Sync likes & playlists across devices',
                      style: TextStyle(
                        color: AppTheme.textSecondary.withValues(alpha: 0.9),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.emerald,
                  foregroundColor: const Color(0xFF04130D),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                onPressed: onSignInTap,
                child: const Text(
                  'Sign In',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryHeroCard extends StatelessWidget {
  const _CategoryHeroCard({
    required this.title,
    required this.arabicLabel,
    required this.gradientColors,
    required this.imageAsset,
    required this.selected,
    required this.onTap,
    this.onQuickPlay,
  });

  final String title;
  final String arabicLabel;
  final List<Color> gradientColors;
  final String imageAsset;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onQuickPlay;

  @override
  Widget build(BuildContext context) {
    final decodeW = (MediaQuery.sizeOf(context).width * 0.55 *
            MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(220, 640);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        height: 112,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          border: Border.all(
            color: selected
                ? AppTheme.goldSoft
                : Colors.white.withValues(alpha: 0.14),
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withValues(
                alpha: selected ? 0.32 : 0.14,
              ),
              blurRadius: selected ? 18 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                cacheWidth: decodeW,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      gradientColors.first.withValues(alpha: 0.56),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      arabicLabel,
                      style: const TextStyle(
                        color: AppTheme.goldSoft,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        if (onQuickPlay != null)
                          GestureDetector(
                            onTap: onQuickPlay,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: Color(0xFF04130D),
                                size: 20,
                              ),
                            ),
                          ),
                      ],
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
    final mins = position.inMinutes;
    final secs = position.inSeconds.remainder(60).toString().padLeft(2, '0');
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      'Resume • $mins:$secs',
                      style: const TextStyle(
                        color: AppTheme.emerald,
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
                decoration: const BoxDecoration(
                  color: AppTheme.emerald,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Color(0xFF04130D),
                  size: 20,
                ),
              ),
            ],
          ),
        ),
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
    final decodePx = (116 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(120, 360);

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 116,
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  width: 112,
                  height: 112,
                  padding: const EdgeInsets.all(2.2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: reciter.featured
                          ? [
                              AppTheme.gold.withValues(alpha: 0.85),
                              AppTheme.emerald.withValues(alpha: 0.65),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.16),
                              Colors.white.withValues(alpha: 0.05),
                            ],
                    ),
                  ),
                  child: ClipOval(
                    child: reciter.imageAsset != null
                        ? Image.asset(
                            reciter.imageAsset!,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            cacheWidth: decodePx,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: AppTheme.surfaceElevated,
                              child: Icon(
                                Icons.person_rounded,
                                color: AppTheme.textSecondary,
                                size: 42,
                              ),
                            ),
                          )
                        : const ColoredBox(
                            color: AppTheme.surfaceElevated,
                            child: Icon(
                              Icons.person_rounded,
                              color: AppTheme.textSecondary,
                              size: 42,
                            ),
                          ),
                  ),
                ),
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: GestureDetector(
                    onTap: onQuickPlay,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppTheme.emerald,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.background,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF04130D),
                        size: 17,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              reciter.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
                height: 1.2,
              ),
            ),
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
    return GestureDetector(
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
                  child: Material(
                    color: AppTheme.emerald,
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onPlay,
                      child: const Padding(
                        padding: EdgeInsets.all(7),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: Color(0xFF04130D),
                          size: 20,
                        ),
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
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            Text(
              '${playlist.tracks.length} tracks',
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
