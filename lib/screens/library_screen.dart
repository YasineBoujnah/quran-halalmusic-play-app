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
import '../widgets/glass_surface.dart';
import '../widgets/user_avatar.dart';
import 'account_sync_screen.dart';
import 'auth_screen.dart';
import 'legal_policy_screen.dart';
import 'playlist_detail_screen.dart';
import 'salat_screen.dart';
import 'settings_screen.dart';
import 'subscription_screen.dart';

/// Streamlined, frosted glass Library screen with quick-access cards,
/// Settings entry points, playlists, and full Dark/Light adaptation.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  Future<void> _promptCreatePlaylist(
    BuildContext context,
    StorageService storage,
  ) async {
    final controller = TextEditingController();
    final outerP = AppTheme.palette(context);

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final p = AppTheme.palette(ctx);
        return AlertDialog(
          backgroundColor: outerP.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'New Playlist',
            style: TextStyle(color: p.textPrimary),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: p.textPrimary),
            decoration: InputDecoration(
              hintText: 'Playlist name',
              hintStyle: TextStyle(color: p.textMuted),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancel',
                style: TextStyle(color: p.textSecondary),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.emerald,
                foregroundColor: p.onAccent,
              ),
              onPressed: () async {
                await storage.createPlaylist(controller.text);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final storage = context.watch<StorageService>();
    final catalog = context.watch<CatalogProvider>();
    final downloads = context.watch<DownloadService>();
    final hasSub = context.select<DownloadAccessService, bool>(
      (a) => a.hasSubscription,
    );
    final authSync = context.watch<AuthSyncService>();
    final accentGold = p.isDark ? p.goldSoft : p.gold;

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

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 150),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Your Library',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 25,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                GlassCard(
                  borderRadius: 22,
                  blur: 12,
                  padding: const EdgeInsets.all(10),
                  onTap: () => Navigator.of(context).push(
                    AppTheme.smoothRoute<void>(const SettingsScreen()),
                  ),
                  child: Tooltip(
                    message: 'Settings',
                    child: Icon(
                      Icons.settings_outlined,
                      color: p.textPrimary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GlassCard(
                  borderRadius: 22,
                  blur: 12,
                  padding: const EdgeInsets.all(10),
                  fillColor: p.emerald.withValues(alpha: 0.14),
                  borderColor: p.emerald.withValues(alpha: 0.32),
                  onTap: () => _promptCreatePlaylist(context, storage),
                  child: Tooltip(
                    message: 'New Playlist',
                    child: Icon(
                      Icons.add_rounded,
                      color: p.emerald,
                      size: 20,
                    ),
                  ),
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
                    accent: p.emerald,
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
                    accent: accentGold,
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

            // Compact Account + Plus + Settings grouped glass panel
            GlassCard(
              borderRadius: 20,
              blur: 14,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _GlassListRow(
                    leading: authSync.isSignedIn
                        ? UserAvatar(account: authSync.account, radius: 20)
                        : CircleAvatar(
                            radius: 20,
                            backgroundColor: p.surfaceElevated,
                            child: Icon(
                              Icons.person_outline_rounded,
                              color: p.emerald,
                            ),
                          ),
                    title: authSync.isSignedIn
                        ? authSync.account!.displayName
                        : 'Sign In',
                    subtitle: authSync.isSignedIn
                        ? authSync.account!.email
                        : 'Sync across devices',
                    onTap: () => Navigator.of(context).push(
                      AppTheme.smoothRoute<void>(
                        authSync.isSignedIn
                            ? const AccountSyncScreen()
                            : const AuthScreen(),
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: p.divider,
                  ),
                  _GlassListRow(
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor: p.gold.withValues(alpha: 0.16),
                      child: Icon(
                        hasSub
                            ? Icons.verified_rounded
                            : Icons.workspace_premium_rounded,
                        color: hasSub ? p.emerald : accentGold,
                        size: 20,
                      ),
                    ),
                    title: hasSub ? 'Sakinah Plus • Active' : 'Sakinah Plus',
                    subtitle: hasSub
                        ? 'Ad-free & offline active'
                        : 'No ads & downloads',
                    onTap: () => Navigator.of(context).push(
                      AppTheme.smoothRoute<void>(const SubscriptionScreen()),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: p.divider,
                  ),
                  _GlassListRow(
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor: p.emerald.withValues(alpha: 0.14),
                      child: Icon(
                        Icons.settings_outlined,
                        color: p.emerald,
                        size: 20,
                      ),
                    ),
                    title: 'Settings',
                    subtitle: 'Theme, glass & playback',
                    onTap: () => Navigator.of(context).push(
                      AppTheme.smoothRoute<void>(const SettingsScreen()),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Playlists',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: p.textPrimary),
                ),
                TextButton(
                  onPressed: () => _promptCreatePlaylist(context, storage),
                  child: Text(
                    '+ New',
                    style: TextStyle(
                      color: p.emerald,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (storage.customPlaylists.isEmpty)
              GlassCard(
                borderRadius: 18,
                blur: 14,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                onTap: () => _promptCreatePlaylist(context, storage),
                child: Row(
                  children: [
                    Icon(
                      Icons.playlist_add_rounded,
                      color: p.emerald,
                      size: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Create your first playlist',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.textMuted),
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
                      child: GlassCard(
                        borderRadius: 18,
                        blur: 14,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            AppTheme.smoothRoute<void>(
                              PlaylistDetailScreen(playlist: built),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            ArtworkTile(
                              kind: built.kind,
                              accentColor: built.accentColor,
                              size: 46,
                              borderRadius: 10,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userPl.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  Text(
                                    '${tracks.length} tracks',
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: p.textMuted,
                                size: 20,
                              ),
                              onPressed: () =>
                                  storage.deletePlaylist(userPl.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            const SizedBox(height: 16),
            GlassCard(
              borderRadius: 16,
              blur: 12,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () {
                Navigator.of(context).push(
                  AppTheme.smoothRoute<void>(const SalatScreen()),
                );
              },
              child: Row(
                children: [
                  Icon(
                    Icons.mosque_rounded,
                    color: p.emerald,
                    size: 20,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Salat & Adhan (أذان الصلاة)',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GlassCard(
              borderRadius: 16,
              blur: 12,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () {
                Navigator.of(context).push(
                  AppTheme.smoothRoute<void>(const LegalPolicyScreen()),
                );
              },
              child: Row(
                children: [
                  Icon(
                    Icons.privacy_tip_outlined,
                    color: p.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Privacy Policy & Terms',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textMuted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassListRow extends StatelessWidget {
  const _GlassListRow({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return AnimatedPressButton(
      scaleDown: 0.985,
      haptic: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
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
    final p = AppTheme.palette(context);

    return GlassCard(
      borderRadius: 18,
      blur: 14,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          Text(
            '$count',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
