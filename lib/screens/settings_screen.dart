import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/config/legal_config.dart';
import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/auth_sync_service.dart';
import '../services/catalog_provider.dart';
import '../services/download_access_service.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../widgets/glass_surface.dart';
import 'account_sync_screen.dart';
import 'auth_screen.dart';
import 'legal_policy_screen.dart';
import 'subscription_screen.dart';

/// Serene, glass-styled Settings screen supporting both Dark and Light palettes.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static String _formatCountdown(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) return '$hours:$minutes:$seconds';
    return '$minutes:$seconds';
  }

  void _triggerHaptic(SettingsService settings) {
    if (settings.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final settings = context.watch<SettingsService>();
    final catalog = context.watch<CatalogProvider>();
    final auth = context.watch<AuthSyncService>();
    final access = context.watch<DownloadAccessService>();
    final storage = context.watch<StorageService>();

    final reciters = catalog.reciters;
    final selectedReciter = reciters.isNotEmpty
        ? reciters.firstWhere(
            (r) => r.id == settings.preferredReciterId,
            orElse: () => reciters.first,
          )
        : null;

    final timerRemaining = settings.sleepTimerRemaining;
    final timerLabel = timerRemaining != null
        ? '${_formatCountdown(timerRemaining)} remaining'
        : 'Off';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackdrop(
        enabled: settings.glassEnabled,
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: Colors.transparent,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: AnimatedPressButton(
                    haptic: true,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.glassFill,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.glassBorder),
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: p.textPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                title: Text(
                  'Settings',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                sliver: SliverList.list(
                  children: [
                    // --- APPEARANCE ---
                    _SectionHeader(title: 'Appearance', palette: p),
                    const SizedBox(height: 8),
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _IconBadge(
                                icon: p.isDark
                                    ? Icons.dark_mode_rounded
                                    : Icons.light_mode_rounded,
                                color: p.emerald,
                                palette: p,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Theme',
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      _themeLabel(settings.themeMode),
                                      style: TextStyle(
                                        color: p.textSecondary,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _ThemeSegmentedPicker(
                            value: settings.themeMode,
                            palette: p,
                            onChanged: (mode) {
                              _triggerHaptic(settings);
                              settings.setThemeMode(mode);
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1, color: p.divider),
                          ),
                          _SwitchRow(
                            icon: Icons.blur_on_rounded,
                            iconColor: p.gold,
                            title: 'Smooth Glass Background',
                            subtitle:
                                'Soft luminous emerald & gold atmosphere',
                            value: settings.glassEnabled,
                            palette: p,
                            onChanged: (v) {
                              _triggerHaptic(settings);
                              settings.setGlassEnabled(v);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // --- PLAYBACK ---
                    _SectionHeader(title: 'Playback', palette: p),
                    const SizedBox(height: 8),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          // Default Reciter
                          AnimatedPressButton(
                            haptic: true,
                            scaleDown: 0.985,
                            onTap: selectedReciter == null
                                ? null
                                : () => _showReciterPicker(
                                    context,
                                    reciters,
                                    settings,
                                    p,
                                  ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  _ReciterAvatar(
                                    reciter: selectedReciter,
                                    size: 42,
                                    palette: p,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Default Reciter',
                                          style: TextStyle(
                                            color: p.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          selectedReciter == null
                                              ? 'Yasser Al-Dosari'
                                              : '${selectedReciter.name} • ${selectedReciter.arabicName}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: p.textSecondary,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: p.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _RowDivider(palette: p),
                          // Audio Quality
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _IconBadge(
                                      icon: Icons.graphic_eq_rounded,
                                      color: p.emerald,
                                      palette: p,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Audio Quality',
                                            style: TextStyle(
                                              color: p.textPrimary,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            settings.audioQuality ==
                                                    AudioQualityPref.high
                                                ? 'High • Best available clarity'
                                                : 'Standard • Lighter data usage',
                                            style: TextStyle(
                                              color: p.textSecondary,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _QualitySegmentedPicker(
                                  value: settings.audioQuality,
                                  palette: p,
                                  onChanged: (q) {
                                    _triggerHaptic(settings);
                                    settings.setAudioQuality(q);
                                  },
                                ),
                              ],
                            ),
                          ),
                          _RowDivider(palette: p),
                          // Auto-Play Next
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            child: _SwitchRow(
                              icon: Icons.skip_next_rounded,
                              iconColor: p.emeraldSoft,
                              title: 'Auto-Play Next',
                              subtitle: 'Continue seamlessly to the next track',
                              value: settings.autoPlayNext,
                              palette: p,
                              onChanged: (v) {
                                _triggerHaptic(settings);
                                settings.setAutoPlayNext(v);
                              },
                            ),
                          ),
                          _RowDivider(palette: p),
                          // Haptic Feedback
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            child: _SwitchRow(
                              icon: Icons.vibration_rounded,
                              iconColor: p.gold,
                              title: 'Haptic Feedback',
                              subtitle: 'Gentle touch feedback on controls',
                              value: settings.hapticsEnabled,
                              palette: p,
                              onChanged: (v) {
                                if (v) HapticFeedback.selectionClick();
                                settings.setHapticsEnabled(v);
                              },
                            ),
                          ),
                          _RowDivider(palette: p),
                          // Sleep Timer
                          _LinkRow(
                            icon: Icons.bedtime_outlined,
                            iconColor: timerRemaining != null
                                ? p.emerald
                                : p.goldSoft,
                            title: 'Sleep Timer',
                            subtitle: timerLabel,
                            subtitleColor: timerRemaining != null
                                ? p.emerald
                                : p.textSecondary,
                            trailing: timerRemaining != null
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.emerald.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _formatCountdown(timerRemaining),
                                      style: TextStyle(
                                        color: p.emerald,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  )
                                : Icon(
                                    Icons.chevron_right_rounded,
                                    color: p.textMuted,
                                  ),
                            palette: p,
                            onTap: () =>
                                _showSleepTimerSheet(context, settings, p),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // --- ACCOUNT & SUPPORT ---
                    _SectionHeader(title: 'Account & Support', palette: p),
                    const SizedBox(height: 8),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          _LinkRow(
                            icon: auth.isSignedIn
                                ? Icons.cloud_done_outlined
                                : Icons.login_rounded,
                            iconColor: p.emerald,
                            title: auth.isSignedIn
                                ? 'Account & Cloud Sync'
                                : 'Sign In / Create Account',
                            subtitle: auth.isSignedIn
                                ? auth.account!.email
                                : 'Sync likes and playlists across devices',
                            palette: p,
                            onTap: () {
                              Navigator.of(context).push(
                                AppTheme.smoothRoute<void>(
                                  auth.isSignedIn
                                      ? const AccountSyncScreen()
                                      : const AuthScreen(),
                                ),
                              );
                            },
                          ),
                          _RowDivider(palette: p),
                          _LinkRow(
                            icon: Icons.workspace_premium_rounded,
                            iconColor: p.gold,
                            title: 'Sakinah Plus',
                            subtitle: access.hasSubscription
                                ? 'Active • Ad-free & offline downloads'
                                : 'Zero ads & unlimited offline downloads',
                            palette: p,
                            onTap: () {
                              Navigator.of(context).push(
                                AppTheme.smoothRoute<void>(
                                  const SubscriptionScreen(),
                                ),
                              );
                            },
                          ),
                          _RowDivider(palette: p),
                          _LinkRow(
                            icon: Icons.privacy_tip_outlined,
                            iconColor: p.emeraldSoft,
                            title: 'Privacy Policy & Terms',
                            subtitle: 'Data safety, billing & disclosures',
                            palette: p,
                            onTap: () {
                              Navigator.of(context).push(
                                AppTheme.smoothRoute<void>(
                                  const LegalPolicyScreen(),
                                ),
                              );
                            },
                          ),
                          _RowDivider(palette: p),
                          _LinkRow(
                            icon: Icons.history_rounded,
                            iconColor: p.textSecondary,
                            title: 'Clear Recent Searches',
                            subtitle: settings.recentSearches.isEmpty
                                ? 'No saved searches'
                                : '${settings.recentSearches.length} saved search${settings.recentSearches.length == 1 ? '' : 'es'}',
                            palette: p,
                            onTap: settings.recentSearches.isEmpty
                                ? null
                                : () => _confirmClearRecentSearches(
                                    context,
                                    settings,
                                    p,
                                  ),
                          ),
                          _RowDivider(palette: p),
                          _LinkRow(
                            icon: Icons.delete_sweep_outlined,
                            iconColor: p.error,
                            title: 'Clear Local Library & History',
                            titleColor: p.error,
                            subtitle:
                                '${storage.recentTracks.length} recent • ${storage.likedIds.length} likes • ${storage.customPlaylists.length} playlists',
                            palette: p,
                            onTap: () => _confirmClearLocalData(
                              context,
                              storage,
                              p,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // --- ABOUT ---
                    _SectionHeader(title: 'About', palette: p),
                    const SizedBox(height: 8),
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: p.gold.withValues(alpha: 0.45),
                                width: 1.2,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: Image.asset(
                                'assets/images/app_icon.png',
                                fit: BoxFit.cover,
                                alignment: Alignment.center,
                                errorBuilder: (_, _, _) => Container(
                                  color: p.surfaceElevated,
                                  child: Icon(
                                    Icons.mosque_rounded,
                                    color: p.emerald,
                                    size: 26,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sakinah • سَكِينَة',
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'v1.0.4 • Quran, Halal Audio & Salat',
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  LegalConfig.packageName,
                                  style: TextStyle(
                                    color: p.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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

  static String _themeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.dark => 'Obsidian Pine OLED dark glass',
      ThemeMode.light => 'Alabaster Sage porcelain light glass',
      ThemeMode.system => 'Matches your device appearance',
    };
  }

  Future<void> _showReciterPicker(
    BuildContext context,
    List<Reciter> reciters,
    SettingsService settings,
    SakinahColors p,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.isDark ? p.surfaceElevated : p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        final maxHeight = MediaQuery.sizeOf(ctx).height * 0.72;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Default Reciter',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      Text(
                        '${reciters.length} reciters',
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.divider),
                Flexible(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shrinkWrap: true,
                    itemCount: reciters.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (itemCtx, index) {
                      final reciter = reciters[index];
                      final selected =
                          reciter.id == settings.preferredReciterId;
                      return AnimatedPressButton(
                        haptic: true,
                        scaleDown: 0.985,
                        onTap: () {
                          settings.setPreferredReciterId(reciter.id);
                          Navigator.of(ctx).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? p.emerald.withValues(alpha: 0.14)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? p.emerald.withValues(alpha: 0.5)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            children: [
                              _ReciterAvatar(
                                reciter: reciter,
                                size: 48,
                                palette: p,
                                highlighted: selected,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      reciter.name,
                                      style: TextStyle(
                                        color: p.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    if (reciter.arabicName.isNotEmpty)
                                      Text(
                                        reciter.arabicName,
                                        style: TextStyle(
                                          color: selected
                                              ? p.emerald
                                              : p.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    Text(
                                      reciter.style,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: p.textMuted,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: p.emerald,
                                  size: 22,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showSleepTimerSheet(
    BuildContext context,
    SettingsService settings,
    SakinahColors p,
  ) async {
    const options = <int>[0, 15, 30, 45, 60];
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.isDark ? p.surfaceElevated : p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        final activeMinutes = settings.sleepTimerMinutes ?? 0;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.bedtime_rounded, color: p.gold, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      'Sleep Timer',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Audio will gently pause when the timer ends.',
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                for (final mins in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: AnimatedPressButton(
                      haptic: true,
                      scaleDown: 0.985,
                      onTap: () {
                        if (mins == 0) {
                          settings.cancelSleepTimer();
                        } else {
                          settings.startSleepTimer(mins);
                        }
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: activeMinutes == mins
                              ? p.emerald.withValues(alpha: 0.14)
                              : p.surfaceHighlight.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: activeMinutes == mins
                                ? p.emerald.withValues(alpha: 0.5)
                                : p.glassBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                mins == 0 ? 'Off' : '$mins minutes',
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: activeMinutes == mins
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            if (activeMinutes == mins)
                              Icon(
                                Icons.check_rounded,
                                color: p.emerald,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmClearRecentSearches(
    BuildContext context,
    SettingsService settings,
    SakinahColors p,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Recent Searches?'),
        content: const Text(
          'This removes all saved search queries on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.emerald,
              foregroundColor: p.onAccent,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await settings.clearRecentSearches();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recent searches cleared')),
        );
      }
    }
  }

  Future<void> _confirmClearLocalData(
    BuildContext context,
    StorageService storage,
    SakinahColors p,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Local Library & History?'),
        content: const Text(
          'This clears your locally saved listening history, liked tracks, '
          'custom playlists, and playback checkpoint on this device. '
          'Your account and Sakinah Plus subscription are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await storage.clearAllUserData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Local library & history cleared')),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.palette});

  final String title;
  final SakinahColors palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: palette.textMuted,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.color,
    required this.palette,
  });

  final IconData icon;
  final Color color;
  final SakinahColors palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: 19),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider({required this.palette});

  final SakinahColors palette;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 62,
      endIndent: 14,
      color: palette.divider,
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.palette,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final SakinahColors palette;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _IconBadge(icon: icon, color: iconColor, palette: palette),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.palette,
    this.titleColor,
    this.subtitleColor,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final SakinahColors palette;
  final Color? titleColor;
  final Color? subtitleColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedPressButton(
      haptic: onTap != null,
      scaleDown: 0.985,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.55 : 1.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              _IconBadge(icon: icon, color: iconColor, palette: palette),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: titleColor ?? palette.textPrimary,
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
                        color: subtitleColor ?? palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  Icon(Icons.chevron_right_rounded, color: palette.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeSegmentedPicker extends StatelessWidget {
  const _ThemeSegmentedPicker({
    required this.value,
    required this.palette,
    required this.onChanged,
  });

  final ThemeMode value;
  final SakinahColors palette;
  final ValueChanged<ThemeMode> onChanged;

  static const _items = [
    (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
    (ThemeMode.light, 'Light', Icons.light_mode_rounded),
    (ThemeMode.system, 'System', Icons.brightness_auto_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _items.indexWhere((item) => item.$1 == value);
    final alignment = switch (selectedIndex) {
      0 => Alignment.centerLeft,
      1 => Alignment.center,
      _ => Alignment.centerRight,
    };

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceHighlight.withValues(
          alpha: palette.isDark ? 0.65 : 0.72,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.glassBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / _items.length;
          return Stack(
            children: [
              AnimatedAlign(
                duration: AppTheme.mediumMotion,
                curve: AppTheme.smoothCurve,
                alignment: alignment,
                child: Container(
                  width: segmentWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: palette.emerald,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: palette.emerald.withValues(alpha: 0.28),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final item in _items)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(item.$1),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.$3,
                                size: 15,
                                color: value == item.$1
                                    ? palette.onAccent
                                    : palette.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              AnimatedDefaultTextStyle(
                                duration: AppTheme.fastMotion,
                                style: TextStyle(
                                  color: value == item.$1
                                      ? palette.onAccent
                                      : palette.textSecondary,
                                  fontSize: 13,
                                  fontWeight: value == item.$1
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                                child: Text(item.$2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QualitySegmentedPicker extends StatelessWidget {
  const _QualitySegmentedPicker({
    required this.value,
    required this.palette,
    required this.onChanged,
  });

  final AudioQualityPref value;
  final SakinahColors palette;
  final ValueChanged<AudioQualityPref> onChanged;

  @override
  Widget build(BuildContext context) {
    final isStandard = value == AudioQualityPref.standard;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceHighlight.withValues(
          alpha: palette.isDark ? 0.65 : 0.72,
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: palette.glassBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                duration: AppTheme.mediumMotion,
                curve: AppTheme.smoothCurve,
                alignment: isStandard
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Container(
                  width: width,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: palette.emerald,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(AudioQualityPref.standard),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: AppTheme.fastMotion,
                          style: TextStyle(
                            color: isStandard
                                ? palette.onAccent
                                : palette.textSecondary,
                            fontSize: 13,
                            fontWeight: isStandard
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                          child: const Text('Standard'),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(AudioQualityPref.high),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: AppTheme.fastMotion,
                          style: TextStyle(
                            color: !isStandard
                                ? palette.onAccent
                                : palette.textSecondary,
                            fontSize: 13,
                            fontWeight: !isStandard
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                          child: const Text('High'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReciterAvatar extends StatelessWidget {
  const _ReciterAvatar({
    required this.reciter,
    required this.size,
    required this.palette,
    this.highlighted = false,
  });

  final Reciter? reciter;
  final double size;
  final SakinahColors palette;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final asset = reciter?.imageAsset;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highlighted
              ? [palette.emerald, palette.gold]
              : [
                  palette.gold.withValues(alpha: 0.55),
                  palette.emerald.withValues(alpha: 0.45),
                ],
        ),
      ),
      child: ClipOval(
        child: asset != null && asset.isNotEmpty
            ? Image.asset(
                asset,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (_, _, _) => Container(
                  color: palette.surfaceHighlight,
                  child: Icon(
                    Icons.person_rounded,
                    color: palette.emerald,
                    size: size * 0.5,
                  ),
                ),
              )
            : Container(
                color: palette.surfaceHighlight,
                child: Icon(
                  Icons.person_rounded,
                  color: palette.emerald,
                  size: size * 0.5,
                ),
              ),
      ),
    );
  }
}
