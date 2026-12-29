import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/auth_sync_service.dart';
import '../services/catalog_provider.dart';
import '../services/download_access_service.dart';
import '../services/download_service.dart';
import '../services/storage_service.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/user_avatar.dart';
import 'account_sync_screen.dart';
import 'auth_screen.dart';
import 'legal_policy_screen.dart';
import 'playlist_detail_screen.dart';
import 'subscription_screen.dart';

/// User Library tab displaying Liked Audio, Recently Played, and Custom Playlists.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  Future<void> _promptCreatePlaylist(
    BuildContext context,
    StorageService storage,
  ) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        title: const Text('New Playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Friday Morning Mix',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.emerald,
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              await storage.createPlaylist(controller.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final storage = context.watch<StorageService>();
    final catalog = context.watch<CatalogProvider>();
    final downloads = context.watch<DownloadService>();
    final access = context.watch<DownloadAccessService>();
    final authSync = context.watch<AuthSyncService>();

    final downloadedPlaylist = AudioPlaylist(
      id: 'library-downloaded',
      title: 'Downloaded Audio (Offline)',
      subtitle: 'Cached on this device',
      description: 'Surahs and Halal Nasheeds saved for offline listening.',
      kind: AudioKind.quran,
      accentHex: 0xFF059669,
      secondaryHex: 0xFF022C22,
      badge: 'OFFLINE READY',
      imageAsset: 'assets/images/quran_cover.jpg',
      tracks: downloads.downloadedTracks,
    );

    final likedTracks = storage.likedIds
        .map(catalog.resolveTrackById)
        .whereType<AudioTrack>()
        .toList();

    final likedPlaylist = AudioPlaylist(
      id: 'library-liked',
      title: 'Liked Surahs & Nasheeds',
      subtitle: 'Your saved favorites',
      description: 'Every Quran Surah and Halal Nasheed you hearted.',
      kind: AudioKind.quran,
      accentHex: 0xFF1DB954,
      secondaryHex: 0xFF064E3B,
      badge: 'FAVORITES',
      tracks: likedTracks,
    );

    final recentPlaylist = AudioPlaylist(
      id: 'library-recent',
      title: 'Recently Played',
      subtitle: 'Continue where you left off',
      description: 'Your listening history on this device.',
      kind: AudioKind.halalMusic,
      accentHex: 0xFFD4AF37,
      secondaryHex: 0xFF78350F,
      badge: 'HISTORY',
      tracks: storage.recentTracks,
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Library',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontSize: 26),
              ),
              IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.surfaceElevated,
                  foregroundColor: AppTheme.emerald,
                ),
                tooltip: 'Create Playlist',
                onPressed: () => _promptCreatePlaylist(context, storage),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LibraryTile(
            title: authSync.isSignedIn
                ? '${authSync.account!.displayName} • Cloud Sync'
                : 'Sign In / Create Account',
            subtitle: authSync.isSignedIn
                ? '${authSync.account!.email} • Tap to manage sync'
                : 'Sign in with Google or Email to sync your library',
            icon: authSync.isSignedIn
                ? Icons.cloud_done_rounded
                : Icons.login_rounded,
            leadingWidget: authSync.isSignedIn
                ? UserAvatar(account: authSync.account, radius: 24)
                : null,
            accentColor: const Color(0xFF0D9488),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => authSync.isSignedIn
                      ? const AccountSyncScreen()
                      : const AuthScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _LibraryTile(
            title: access.hasSubscription
                ? 'Noorify Plus • Active'
                : 'Noorify Plus Subscription',
            subtitle: access.hasSubscription
                ? 'Ad-free • Unlimited offline downloads'
                : 'Unlock zero ads & unlimited offline downloads',
            icon: access.hasSubscription
                ? Icons.verified_rounded
                : Icons.workspace_premium_outlined,
            accentColor: AppTheme.gold,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SubscriptionScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          if (downloads.supportedOnPlatform) ...[
            _LibraryTile(
              title: downloadedPlaylist.title,
              subtitle: '${downloads.downloadedTracks.length} offline tracks',
              icon: Icons.download_done_rounded,
              accentColor: const Color(0xFF15803D),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PlaylistDetailScreen(playlist: downloadedPlaylist),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
          ],
          _LibraryTile(
            title: likedPlaylist.title,
            subtitle: '${likedTracks.length} saved items',
            icon: Icons.favorite_rounded,
            accentColor: AppTheme.emerald,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistDetailScreen(playlist: likedPlaylist),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _LibraryTile(
            title: recentPlaylist.title,
            subtitle: '${storage.recentTracks.length} recent items',
            icon: Icons.history_rounded,
            accentColor: AppTheme.gold,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PlaylistDetailScreen(playlist: recentPlaylist),
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Custom Playlists',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextButton.icon(
                onPressed: () => _promptCreatePlaylist(context, storage),
                icon: const Icon(Icons.playlist_add_rounded, size: 18),
                label: const Text('New'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (storage.customPlaylists.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.divider),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.library_music_outlined,
                    color: AppTheme.textSecondary,
                    size: 36,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No custom playlists yet',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Create your own mix of Yasser Al-Dosari Surahs and Halal Nasheeds.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.emerald,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => _promptCreatePlaylist(context, storage),
                    child: const Text('Create First Playlist'),
                  ),
                ],
              ),
            )
          else
            for (final userPl in storage.customPlaylists)
              Builder(
                builder: (ctx) {
                  final tracks = userPl.trackIds
                      .map(catalog.resolveTrackById)
                      .whereType<AudioTrack>()
                      .toList();
                  final built = AudioPlaylist(
                    id: userPl.id,
                    title: userPl.name,
                    subtitle: 'Custom Islamic Mix',
                    description: 'Your personal collection on Noorify.',
                    kind: tracks.isNotEmpty
                        ? tracks.first.kind
                        : AudioKind.quran,
                    accentHex: 0xFF0D9488,
                    secondaryHex: 0xFF064E3B,
                    badge: 'CUSTOM PLAYLIST',
                    tracks: tracks,
                    isCustom: true,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tileColor: AppTheme.surface,
                      leading: ArtworkTile(
                        kind: built.kind,
                        accentColor: built.accentColor,
                        size: 52,
                        borderRadius: 10,
                      ),
                      title: Text(
                        userPl.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${tracks.length} tracks'),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppTheme.textMuted,
                        ),
                        onPressed: () => storage.deletePlaylist(userPl.id),
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                PlaylistDetailScreen(playlist: built),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
          const SizedBox(height: 18),
          _LibraryTile(
            title: 'Privacy Policy & Terms',
            subtitle: 'Data safety, AdMob, subscriptions & account deletion',
            icon: Icons.privacy_tip_outlined,
            accentColor: const Color(0xFF334155),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LegalPolicyScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.leadingWidget,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final Widget? leadingWidget;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [
                      accentColor,
                      Color.lerp(accentColor, Colors.black, 0.55) ??
                          AppTheme.surface,
                    ],
                  ),
                ),
                child: leadingWidget != null
                    ? Center(child: leadingWidget)
                    : Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
