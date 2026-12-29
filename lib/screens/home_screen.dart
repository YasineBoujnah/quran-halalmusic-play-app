import 'package:flutter/material.dart';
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

/// Main Spotify-style Home Screen to pick Quran or Halal Music playlists and reciters.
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

  void _openPlaylist(
    BuildContext context,
    AudioPlaylist playlist, {
    String? arabicHeader,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaylistDetailScreen(
          playlist: playlist,
          arabicHeader: arabicHeader,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final player = context.read<AudioPlayerService>();
    final storage = context.watch<StorageService>();
    final authSync = context.watch<AuthSyncService>();
    final access = context.watch<DownloadAccessService>();

    final showQuran = _filter == HomeFilter.all || _filter == HomeFilter.quran;
    final showHalal =
        _filter == HomeFilter.all || _filter == HomeFilter.halalMusic;

    final quickPicks = <AudioPlaylist>[
      if (catalog.quranPlaylists.isNotEmpty) catalog.quranPlaylists[0],
      if (catalog.halalPlaylists.isNotEmpty) catalog.halalPlaylists[0],
      if (catalog.quranPlaylists.length > 1) catalog.quranPlaylists[1],
      if (catalog.halalPlaylists.length > 1) catalog.halalPlaylists[1],
      if (catalog.quranPlaylists.length > 2) catalog.quranPlaylists[2],
      if (catalog.halalPlaylists.length > 2) catalog.halalPlaylists[2],
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF103024), AppTheme.background, AppTheme.background],
          stops: [0.0, 0.28, 1.0],
        ),
      ),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: AppTheme.gold.withValues(alpha: 0.65),
                              width: 1.2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              'assets/images/noorify_logo.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.mosque_rounded,
                                color: AppTheme.emerald,
                                size: 22,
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
                                authSync.isSignedIn
                                    ? 'Salam, ${authSync.account!.displayName}'
                                    : _greeting(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontSize: 20),
                              ),
                              const Text(
                                'Noorify • Quran & Halal Audio',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Prominent Top Subscription Button
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: access.hasSubscription
                                ? AppTheme.emerald.withValues(alpha: 0.2)
                                : AppTheme.gold,
                            foregroundColor: access.hasSubscription
                                ? AppTheme.emerald
                                : Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: access.hasSubscription
                                  ? const BorderSide(color: AppTheme.emerald)
                                  : BorderSide.none,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SubscriptionScreen(),
                              ),
                            );
                          },
                          icon: Icon(
                            access.hasSubscription
                                ? Icons.verified_rounded
                                : Icons.workspace_premium_rounded,
                            size: 16,
                          ),
                          label: Text(
                            access.hasSubscription ? 'Plus' : 'Subscribe',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Search Surahs & Nasheeds',
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: widget.onOpenSearchTab,
                          icon: const Icon(Icons.search_rounded),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => authSync.isSignedIn
                                    ? const AccountSyncScreen()
                                    : const AuthScreen(),
                              ),
                            );
                          },
                          child: Tooltip(
                            message: authSync.isSignedIn
                                ? 'Account (${authSync.account!.displayName})'
                                : 'Sign In / Create Account',
                            child: UserAvatar(
                              account: authSync.account,
                              radius: 17,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Spotify-style filter pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterPill(
                            label: 'All',
                            selected: _filter == HomeFilter.all,
                            onTap: () =>
                                setState(() => _filter = HomeFilter.all),
                          ),
                          const SizedBox(width: 8),
                          _FilterPill(
                            label: 'Holy Quran',
                            selected: _filter == HomeFilter.quran,
                            onTap: () =>
                                setState(() => _filter = HomeFilter.quran),
                          ),
                          const SizedBox(width: 8),
                          _FilterPill(
                            label: 'Halal Music & Nasheeds',
                            selected: _filter == HomeFilter.halalMusic,
                            onTap: () =>
                                setState(() => _filter = HomeFilter.halalMusic),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (!authSync.isSignedIn) ...[
                      _LargeLoginBanner(
                        onSignInTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AuthScreen(),
                            ),
                          );
                        },
                        onCreateAccountTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const AuthScreen(initialCreateAccount: true),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                    ],
                    // Primary Quran vs Halal Music Playlist Chooser Cards
                    Row(
                      children: [
                        Expanded(
                          child: _PathChooserCard(
                            title: 'Quran Playlists',
                            subtitle: 'Yasser Al-Dosari, Alafasy & 114 Surahs',
                            arabicLabel: 'القرآن الكريم',
                            icon: Icons.menu_book_rounded,
                            gradientColors: const [
                              Color(0xFF10B981),
                              Color(0xFF064E3B),
                            ],
                            imageAsset: 'assets/images/quran_cover.jpg',
                            selected: _filter == HomeFilter.quran,
                            onTap: () {
                              setState(() {
                                _filter = _filter == HomeFilter.quran
                                    ? HomeFilter.all
                                    : HomeFilter.quran;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _PathChooserCard(
                            title: 'Halal Music',
                            subtitle: 'Darbuna Darbun Tawil, Epic & Nasheeds',
                            arabicLabel: 'موسيقى وأناشيد حلال',
                            icon: Icons.music_note_rounded,
                            gradientColors: const [
                              Color(0xFFD4AF37),
                              Color(0xFF6B4F0E),
                            ],
                            imageAsset: 'assets/images/halal_music_cover.jpg',
                            selected: _filter == HomeFilter.halalMusic,
                            onTap: () {
                              setState(() {
                                _filter = _filter == HomeFilter.halalMusic
                                    ? HomeFilter.all
                                    : HomeFilter.halalMusic;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (_filter == HomeFilter.all && quickPicks.isNotEmpty) ...[
                      Text(
                        'Jump Back In',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: quickPicks.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 2.95,
                            ),
                        itemBuilder: (context, index) {
                          final pl = quickPicks[index];
                          return _QuickPickTile(
                            playlist: pl,
                            onTap: () => _openPlaylist(context, pl),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (showQuran) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Famous Quran Reciters',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const Text(
                            'Tap a Sheikh to browse & play all 114 Surahs',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!catalog.fetchedMoreReciters)
                      TextButton.icon(
                        onPressed: catalog.loadingMoreReciters
                            ? null
                            : catalog.loadMoreOnlineReciters,
                        icon: catalog.loadingMoreReciters
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.cloud_download_outlined,
                                size: 17,
                              ),
                        label: Text(
                          catalog.loadingMoreReciters
                              ? 'Loading...'
                              : 'More Reciters',
                          style: const TextStyle(color: AppTheme.emerald),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 205,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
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
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                child: Text(
                  'Curated Quran Playlists',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 222,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: catalog.quranPlaylists.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final pl = catalog.quranPlaylists[index];
                    return _PlaylistCard(
                      playlist: pl,
                      onTap: () => _openPlaylist(context, pl),
                      onPlay: () => player.playPlaylist(pl),
                    );
                  },
                ),
              ),
            ),
          ],
          if (showHalal) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halal Music & Nasheed Playlists',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Text(
                      'Epic Spotify-style Halal vocals like Darbuna Darbun Tawil & classic Nasheeds',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 222,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: catalog.halalPlaylists.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final pl = catalog.halalPlaylists[index];
                    return _PlaylistCard(
                      playlist: pl,
                      onTap: () => _openPlaylist(context, pl),
                      onPlay: () => player.playPlaylist(pl),
                    );
                  },
                ),
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (storage.playbackCheckpoint case final checkpoint?
                      when !storage.isCompleted(checkpoint.currentTrack.id) &&
                          !(player.currentTrack?.id ==
                                  checkpoint.currentTrack.id &&
                              player.isPlaying)) ...[
                    Card(
                      color: AppTheme.surface,
                      child: ListTile(
                        leading: const Icon(
                          Icons.play_circle_fill_rounded,
                          color: AppTheme.emerald,
                          size: 38,
                        ),
                        title: const Text('Continue listening'),
                        subtitle: Text(
                          '${checkpoint.currentTrack.title} • '
                          '${_formatCheckpoint(checkpoint.position)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.play_arrow_rounded),
                        onTap: player.resumeLastSession,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (storage.recentTracks.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(
                      'Recently Played',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 140,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: storage.recentTracks.take(8).length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, idx) {
                          final track = storage.recentTracks[idx];
                          return GestureDetector(
                            onTap: () => player.playTrack(
                              track,
                              contextQueue: storage.recentTracks,
                            ),
                            child: SizedBox(
                              width: 110,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ArtworkTile(
                                    kind: track.kind,
                                    accentColor: track.accentColor,
                                    imageAsset: track.imageAsset,
                                    size: 92,
                                    borderRadius: 12,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    track.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 11,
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? AppTheme.emerald : AppTheme.surfaceElevated;
    final fg = selected ? Colors.black : AppTheme.textPrimary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.emerald : AppTheme.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _PathChooserCard extends StatelessWidget {
  const _PathChooserCard({
    required this.title,
    required this.subtitle,
    required this.arabicLabel,
    required this.icon,
    required this.gradientColors,
    required this.selected,
    required this.onTap,
    this.imageAsset,
  });

  final String title;
  final String subtitle;
  final String arabicLabel;
  final IconData icon;
  final List<Color> gradientColors;
  final bool selected;
  final VoidCallback onTap;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          border: Border.all(
            color: selected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.18),
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              if (imageAsset != null)
                Positioned.fill(
                  child: Image.asset(
                    imageAsset!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        gradientColors.first.withValues(alpha: 0.65),
                        Colors.black.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(icon, color: Colors.white, size: 24),
                        Text(
                          arabicLabel,
                          style: const TextStyle(
                            color: AppTheme.goldSoft,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 11.5,
                      ),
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

class _QuickPickTile extends StatelessWidget {
  const _QuickPickTile({required this.playlist, required this.onTap});

  final AudioPlaylist playlist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceElevated,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: [
            ArtworkTile(
              kind: playlist.kind,
              accentColor: playlist.accentColor,
              secondaryColor: playlist.secondaryColor,
              imageAsset: playlist.imageAsset,
              size: 56,
              borderRadius: 10,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  playlist.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReciterCard extends StatelessWidget {
  const _ReciterCard({required this.reciter, required this.onTap});

  final Reciter reciter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 142,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  width: 142,
                  height: 142,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        reciter.accentColor,
                        Color.lerp(reciter.accentColor, Colors.black, 0.7) ??
                            AppTheme.surface,
                      ],
                    ),
                    border: Border.all(
                      color: reciter.featured
                          ? AppTheme.gold.withValues(alpha: 0.7)
                          : Colors.white.withValues(alpha: 0.14),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (reciter.imageAsset != null)
                          Image.asset(
                            reciter.imageAsset!,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          )
                        else
                          const ColoredBox(
                            color: AppTheme.surfaceElevated,
                            child: Icon(
                              Icons.person_rounded,
                              color: AppTheme.textSecondary,
                              size: 56,
                            ),
                          ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.55, 1.0],
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.14),
                                Colors.black.withValues(alpha: 0.78),
                              ],
                            ),
                          ),
                        ),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  reciter.arabicName.isNotEmpty
                                      ? reciter.arabicName
                                      : reciter.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black,
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (reciter.featured)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppTheme.emerald,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.black,
                        size: 18,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              reciter.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            Text(
              '${reciter.surahTotal} Surahs • ${reciter.country}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatCheckpoint(Duration value) {
  final minutes = value.inMinutes;
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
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
        width: 158,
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
                  size: 158,
                  borderRadius: 14,
                  arabicText: playlist.kind == AudioKind.quran
                      ? 'القرآن الكريم'
                      : 'أناشيد حلال',
                  badgeText: playlist.badge,
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Material(
                    color: AppTheme.emerald,
                    shape: const CircleBorder(),
                    elevation: 4,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onPlay,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.black,
                          size: 22,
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
                fontSize: 14,
              ),
            ),
            Text(
              playlist.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LargeLoginBanner extends StatelessWidget {
  const _LargeLoginBanner({
    required this.onSignInTap,
    required this.onCreateAccountTap,
  });

  final VoidCallback onSignInTap;
  final VoidCallback onCreateAccountTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A4331),
            Color(0xFF0E2019),
          ],
        ),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.48),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.emerald.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/noorify_logo.jpg',
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.account_circle_rounded,
                    color: AppTheme.emerald,
                    size: 46,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sign in to Noorify',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Save favorite Surahs, sync playlists across devices, and personalize your Quran & Nasheed experience.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.emerald,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: onSignInTap,
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: const Text(
                    'Sign In / Google',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textPrimary,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: onCreateAccountTap,
                child: const Text(
                  'Sign Up',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
