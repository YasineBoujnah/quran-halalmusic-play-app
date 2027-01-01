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
import '../widgets/glass_surface.dart';
import '../widgets/user_avatar.dart';
import 'account_sync_screen.dart';
import 'auth_screen.dart';
import 'playlist_detail_screen.dart';
import 'salat_screen.dart';
import 'subscription_screen.dart';

enum HomeFilter { all, quran, halalMusic }

/// Minimal, serene Sakinah Home screen with frosted glass panels, centered
/// reciter portraits, animated sliding filter bar, and full Dark/Light support.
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

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final catalog = context.watch<CatalogProvider>();
    final player = context.read<AudioPlayerService>();
    final currentTrackId = context.select<AudioPlayerService, String?>(
      (s) => s.currentTrack?.id,
    );
    final isPlaying = context.select<AudioPlayerService, bool>(
      (s) => s.isPlaying,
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

    return ColoredBox(
      color: Colors.transparent,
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
                              color: p.gold.withValues(alpha: 0.45),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: p.emerald.withValues(
                                  alpha: p.isDark ? 0.18 : 0.12,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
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
                                ? 'Salam, ${authSync.account!.displayName}'
                                : _greeting(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontSize: 21, color: p.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedPressButton(
                          scaleDown: 0.94,
                          haptic: true,
                          onTap: () {
                            Navigator.of(context).push(
                              AppTheme.smoothRoute<void>(const SalatScreen()),
                            );
                          },
                          child: Tooltip(
                            message: 'Salat & Adhan',
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: p.glassFill,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: p.emerald.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Icon(
                                Icons.mosque_rounded,
                                size: 18,
                                color: p.emerald,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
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
                                color: hasSub
                                    ? p.emerald.withValues(alpha: 0.16)
                                    : p.gold,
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
                                    hasSub ? 'Plus' : 'Subscribe',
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
                        const SizedBox(width: 8),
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
                                : 'Sign In',
                            child: UserAvatar(
                              account: authSync.account,
                              radius: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Compact 1-tap Sign-In glass card when signed out
                    if (!authSync.isSignedIn) ...[
                      _CompactLoginCard(
                        onSignInTap: () {
                          Navigator.of(context).push(
                            AppTheme.smoothRoute<void>(const AuthScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Two visual Quran & Halal Music chooser cards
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
                            onTap: () =>
                                _setFilter(HomeFilter.quran, toggleOff: true),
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
                            onTap: () => _setFilter(
                              HomeFilter.halalMusic,
                              toggleOff: true,
                            ),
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

                    const SizedBox(height: 14),

                    // Smooth animated sliding segmented filter bar
                    _AnimatedFilterBar(
                      selected: _filter,
                      onChanged: (next) => _setFilter(next),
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
                            'Reciters',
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
                                      'More',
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
                        'Quran Playlists',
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
                        'Halal Music',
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
                        'Recent',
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
    );
  }
}

class _AnimatedFilterBar extends StatelessWidget {
  const _AnimatedFilterBar({
    required this.selected,
    required this.onChanged,
  });

  final HomeFilter selected;
  final ValueChanged<HomeFilter> onChanged;

  static const _tabs = <({HomeFilter value, String label})>[
    (value: HomeFilter.all, label: 'All'),
    (value: HomeFilter.quran, label: 'Surahs'),
    (value: HomeFilter.halalMusic, label: 'Nasheeds'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final index = _tabs.indexWhere((t) => t.value == selected).clamp(0, 2);
    final alignmentX = index == 0 ? -1.0 : (index == 1 ? 0.0 : 1.0);

    return GlassCard(
      borderRadius: 24,
      blur: 14,
      padding: const EdgeInsets.all(4),
      borderColor: p.glassBorder,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = constraints.maxWidth / _tabs.length;
          return SizedBox(
            height: 38,
            child: Stack(
              children: [
                AnimatedAlign(
                  alignment: Alignment(alignmentX, 0),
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
                  children: _tabs.map((tab) {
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

    return GlassCard(
      borderRadius: 18,
      blur: 14,
      fillColor: Color.lerp(p.glassFill, p.emerald, p.isDark ? 0.14 : 0.08),
      borderColor: p.gold.withValues(alpha: p.isDark ? 0.34 : 0.44),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      onTap: onSignInTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sign in to Sakinah',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Sync likes & playlists across devices',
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
              'Sign In',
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
    final p = AppTheme.palette(context);
    final decodeW = (MediaQuery.sizeOf(context).width *
            0.55 *
            MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(220, 640);

    return AnimatedPressButton(
      scaleDown: 0.96,
      haptic: true,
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
                ? (p.isDark ? p.goldSoft : p.emerald)
                : (p.isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : Colors.white.withValues(alpha: 0.5)),
            width: selected ? 2.2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withValues(
                alpha: selected ? 0.36 : (p.isDark ? 0.16 : 0.20),
              ),
              blurRadius: selected ? 18 : 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                cacheWidth: decodeW,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      gradientColors.first.withValues(alpha: 0.52),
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
                    const SizedBox(height: 0),
                    Text(
                      arabicLabel,
                      style: const TextStyle(
                        color: AppTheme.goldSoft,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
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
                          AnimatedPressButton(
                            scaleDown: 0.88,
                            haptic: true,
                            onTap: onQuickPlay,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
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
    final p = AppTheme.palette(context);
    final mins = position.inMinutes;
    final secs = position.inSeconds.remainder(60).toString().padLeft(2, '0');

    return GlassCard(
      borderRadius: 18,
      blur: 14,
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
                  'Resume • $mins:$secs',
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
        blur: 14,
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
              '${playlist.tracks.length} tracks',
              style: TextStyle(color: p.textMuted, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
