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

/// Streamlined Library screen: compact quick-access cards + playlists + minimal settings.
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('New Playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.emerald,
              foregroundColor: const Color(0xFF04130D),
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
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );
    final authSync = context.watch<AuthSyncService>();

    final downloadedPlaylist = AudioPlaylist(
      id: 'library-downloaded',
      title: 'Offline',
      subtitle: 'Saved on device',
      description: 'Offline Surahs & Halal tracks.',
      kind: AudioKind.quran,
      accentHex: 0xFF059669,
      secondaryHex: 0xFF022C22,
      badge: 'OFFLINE',
      imageAsset: 'assets/images/quran_cover.jpg',
      tracks: downloads.downloadedTracks,
    );

    final likedTracks = storage.likedIds
        .map(catalog.resolveTrackById)
        .whereType<AudioTrack>()
        .toList();

    final likedPlaylist = AudioPlaylist(
      id: 'library-liked',
      title: 'Liked',
      subtitle: 'Favorites',
      description: 'Your saved favorites.',
      kind: AudioKind.quran,
      accentHex: 0xFF22C58B,
      secondaryHex: 0xFF064E3B,
      badge: 'LIKED',
      tracks: likedTracks,
    );

    final recentPlaylist = AudioPlaylist(
      id: 'library-recent',
      title: 'Recent',
      subtitle: 'History',
      description: 'Recently played tracks.',
      kind: AudioKind.halalMusic,
      accentHex: 0xFFE2C275,
      secondaryHex: 0xFF5A4212,
      badge: 'RECENT',
      tracks: storage.recentTracks,
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 150),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Library',
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontSize: 25),
              ),
              IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.surfaceElevated,
                  foregroundColor: AppTheme.emerald,
                ),
                tooltip: 'New Playlist',
                onPressed: () => _promptCreatePlaylist(context, storage),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Quick 1-tap collection cards (Liked / Offline / Recent)
          Row(
            children: [
              Expanded(
                child: _QuickCollectionCard(
                  title: 'Liked',
                  count: likedTracks.length,
                  icon: Icons.favorite_rounded,
                  accent: AppTheme.emerald,
                  onTap: () => Navigator.of(context).push(
                    AppTheme.smoothRoute<void>(
                      PlaylistDetailScreen(playlist: likedPlaylist),
                    ),
                  ),
                ),
              ),
              if (downloads.supportedOnPlatform) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickCollectionCard(
                    title: 'Offline',
                    count: downloads.downloadedTracks.length,
                    icon: Icons.download_done_rounded,
                    accent: const Color(0xFF14B8A6),
                    onTap: () => Navigator.of(context).push(
                      AppTheme.smoothRoute<void>(
                        PlaylistDetailScreen(playlist: downloadedPlaylist),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 10),
              Expanded(
                child: _QuickCollectionCard(
                  title: 'Recent',
                  count: storage.recentTracks.length,
                  icon: Icons.history_rounded,
                  accent: AppTheme.gold,
                  onTap: () => Navigator.of(context).push(
                    AppTheme.smoothRoute<void>(
                      PlaylistDetailScreen(playlist: recentPlaylist),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Compact Account + Plus grouped panel
          Material(
            color: AppTheme.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppTheme.divider),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: authSync.isSignedIn
                      ? UserAvatar(account: authSync.account, radius: 20)
                      : const CircleAvatar(
                          radius: 20,
                          backgroundColor: AppTheme.surfaceElevated,
                          child: Icon(
                            Icons.person_outline_rounded,
                            color: AppTheme.emerald,
                          ),
                        ),
                  title: Text(
                    authSync.isSignedIn
                        ? authSync.account!.displayName
                        : 'Sign In',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    authSync.isSignedIn
                        ? authSync.account!.email
                        : 'Sync across devices',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textMuted,
                  ),
                  onTap: () => Navigator.of(context).push(
                    AppTheme.smoothRoute<void>(
                      authSync.isSignedIn
                          ? const AccountSyncScreen()
                          : const AuthScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.gold.withValues(alpha: 0.16),
                    child: Icon(
                      hasSub
                          ? Icons.verified_rounded
                          : Icons.workspace_premium_rounded,
                      color: hasSub ? AppTheme.emerald : AppTheme.goldSoft,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    hasSub ? 'Sakinah Plus • Active' : 'Sakinah Plus',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    hasSub ? 'Ad-free & offline active' : 'No ads & downloads',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textMuted,
                  ),
                  onTap: () => Navigator.of(context).push(
                    AppTheme.smoothRoute<void>(const SubscriptionScreen()),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Playlists', style: Theme.of(context).textTheme.titleLarge),
              TextButton(
                onPressed: () => _promptCreatePlaylist(context, storage),
                child: const Text(
                  '+ New',
                  style: TextStyle(
                    color: AppTheme.emerald,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (storage.customPlaylists.isEmpty)
            Material(
              color: AppTheme.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppTheme.divider),
              ),
              child: InkWell(
                onTap: () => _promptCreatePlaylist(context, storage),
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 20,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.playlist_add_rounded,
                        color: AppTheme.emerald,
                        size: 28,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Create your first playlist',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                    ],
                  ),
                ),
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
                    subtitle: 'Custom Playlist',
                    description: 'Your personal Sakinah collection.',
                    kind: tracks.isNotEmpty
                        ? tracks.first.kind
                        : AudioKind.quran,
                    accentHex: 0xFF0D9488,
                    secondaryHex: 0xFF064E3B,
                    badge: 'PLAYLIST',
                    tracks: tracks,
                    isCustom: true,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      tileColor: AppTheme.surface,
                      leading: ArtworkTile(
                        kind: built.kind,
                        accentColor: built.accentColor,
                        size: 46,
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
                          size: 20,
                        ),
                        onPressed: () => storage.deletePlaylist(userPl.id),
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          AppTheme.smoothRoute<void>(
                            PlaylistDetailScreen(playlist: built),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
          const SizedBox(height: 16),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppTheme.divider),
            ),
            tileColor: AppTheme.surface,
            leading: const Icon(
              Icons.privacy_tip_outlined,
              color: AppTheme.textSecondary,
              size: 20,
            ),
            title: const Text(
              'Privacy Policy & Terms',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textMuted,
            ),
            onTap: () {
              Navigator.of(context).push(
                AppTheme.smoothRoute<void>(const LegalPolicyScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _QuickCollectionCard extends StatelessWidget {
  const _QuickCollectionCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final int count;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Text(
                '$count',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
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
