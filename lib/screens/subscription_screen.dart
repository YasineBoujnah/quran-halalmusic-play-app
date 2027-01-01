import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/config/auth_config.dart';
import '../core/config/monetization_config.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_sync_service.dart';
import '../services/download_access_service.dart';
import '../widgets/user_avatar.dart';
import 'auth_screen.dart';
import 'legal_policy_screen.dart';

/// Opens Sakinah Plus plans with a clear download-required banner when unsubscribed.
Future<void> openDownloadSubscriptionPrompt(
  BuildContext context, {
  String? trackTitle,
}) async {
  await Navigator.of(context).push(
    AppTheme.smoothRoute<void>(
      SubscriptionScreen(requiredForDownload: true, trackTitle: trackTitle),
    ),
  );
}

/// Clean, luxury Sakinah Plus Subscription screen backed by real Google Play Billing.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({
    super.key,
    this.requiredForDownload = false,
    this.trackTitle,
  });

  final bool requiredForDownload;
  final String? trackTitle;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  static const _platformChannel = MethodChannel('com.noorify.app.quran_app/platform');
  bool _yearlySelected = true;

  Future<void> _openManageSubscription(
    BuildContext context,
    DownloadAccessService access,
  ) async {
    final sku = access.activePlanId ?? MonetizationConfig.monthlyProductId;
    final playUrl =
        'https://play.google.com/store/account/subscriptions?sku=$sku&package=${AuthConfig.androidPackageName}';

    if (access.subscriptionSourceLabel == 'Admin Grant') {
      final p = AppTheme.palette(context);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: p.surface,
          title: Text(
            'Manage Sakinah Plus',
            style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
          ),
          content: Text(
            'This plan is a complimentary Admin Grant (no automatic charge).\n\n'
            'To change or remove it, contact yassineboujnah567@gmail.com. '
            'For billed Google Play subscriptions, tap Open Play Store below.',
            style: TextStyle(color: p.textSecondary, fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(
                  const ClipboardData(text: 'yassineboujnah567@gmail.com'),
                );
                Navigator.pop(ctx);
                _copy(context, 'Support email', 'yassineboujnah567@gmail.com');
              },
              child: const Text('Copy Email'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _launchExternalUrl(context, playUrl);
              },
              child: const Text('Open Play Store'),
            ),
          ],
        ),
      );
      return;
    }

    await _launchExternalUrl(context, playUrl);
  }

  Future<void> _launchExternalUrl(BuildContext context, String url) async {
    try {
      final ok = await _platformChannel.invokeMethod<bool>(
        'openUrl',
        {'url': url},
      );
      if (ok == true) return;
    } catch (_) {
      // Fallback on platforms without the Android Intent bridge.
    }
    if (!context.mounted) return;
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Subscription management link copied. Open it in your browser or Play Store.'),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshAccountEntitlement();
    });
  }

  Future<void> _refreshAccountEntitlement() async {
    final auth = context.read<AuthSyncService>();
    final access = context.read<DownloadAccessService>();
    final account = auth.account;
    if (account == null) return;
    final token =
        auth.googleIdToken ?? await auth.refreshGoogleIdTokenSilently();
    final suspended = await access.syncRemoteEntitlement(
      email: account.email,
      idToken: token,
    );
    if (suspended && mounted) {
      await auth.signOut();
    }
  }

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label copied')));
  }

  Future<void> _openSetupSheet(
    BuildContext context,
    AuthSyncService auth,
    DownloadAccessService access,
  ) async {
    final p = AppTheme.palette(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Play Billing & AdMob Status',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                _SetupRow(
                  done: auth.isSignedIn,
                  title: 'Google Account',
                  subtitle: auth.isSignedIn
                      ? auth.account!.email
                      : 'Sign in required',
                ),
                const SizedBox(height: 8),
                _SetupRow(
                  done: access.storeProductReady,
                  title: 'Play Console Subscriptions',
                  subtitle: access.storeProductReady
                      ? 'Connected'
                      : '${MonetizationConfig.monthlyProductId}, ${MonetizationConfig.yearlyProductId}',
                ),
                const SizedBox(height: 8),
                _SetupRow(
                  done: access.purchaseReady,
                  title: 'Purchase Verification',
                  subtitle: access.purchaseReady
                      ? 'Ready'
                      : access.purchaseReadinessMessage,
                ),
                const SizedBox(height: 8),
                _SetupRow(
                  done: MonetizationConfig.hasProductionAdUnits,
                  title: 'Google AdMob',
                  subtitle: MonetizationConfig.usingTestAdUnits
                      ? 'Live IDs saved (safe test ads in debug)'
                      : 'Live production ads active',
                ),
                const SizedBox(height: 12),
                _CopyIdChip(
                  label: 'Package ID',
                  value: AuthConfig.androidPackageName,
                  onCopy: () => _copy(
                    context,
                    'Package ID',
                    AuthConfig.androidPackageName,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: access.busy
                      ? null
                      : () async {
                          await access.refreshStoreProducts();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Refresh Products'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleSubscribeTap(
    BuildContext context,
    AuthSyncService auth,
    DownloadAccessService access,
  ) async {
    if (!auth.isSignedIn) {
      await Navigator.of(
        context,
      ).push(AppTheme.smoothRoute<void>(const AuthScreen()));
      return;
    }

    if (access.storeProductReady && access.purchaseReady) {
      await access.buySubscription(yearly: _yearlySelected);
      return;
    }

    await access.refreshStoreProducts();
    if (!context.mounted) return;

    if (access.storeProductReady && access.purchaseReady) {
      await access.buySubscription(yearly: _yearlySelected);
    } else {
      await _openSetupSheet(context, auth, access);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final access = context.watch<DownloadAccessService>();
    final auth = context.watch<AuthSyncService>();
    final monthlyProduct = access.monthlyProduct;
    final yearlyProduct = access.yearlyProduct;
    final active = access.hasSubscription;

    final ctaLabel = !auth.isSignedIn
        ? 'Sign in with Google to Subscribe'
        : 'Subscribe with ${access.storeName}';

    return Scaffold(
      backgroundColor: p.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 185,
            backgroundColor: p.isDark ? p.surface : const Color(0xFF0E4A36),
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: p.isDark
                        ? [const Color(0xFF143C2E), const Color(0xFF0A1D16), p.background]
                        : [const Color(0xFF0E6B4C), const Color(0xFF0B4935), const Color(0xFF072D21)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          active ? 'SAKINAH PLUS ACTIVE' : 'SAKINAH PLUS',
                          style: TextStyle(
                            color: active
                                ? AppTheme.emerald
                                : AppTheme.goldSoft,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Zero Ads. Unlimited Offline.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
            sliver: SliverList.list(
              children: [
                if (widget.requiredForDownload && !active) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.gold.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          color: AppTheme.goldSoft,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Subscription Required to Download',
                                style: TextStyle(
                                  color: AppTheme.goldSoft,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              if (widget.trackTitle != null &&
                                  widget.trackTitle!.trim().isNotEmpty)
                                Text(
                                  widget.trackTitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Plan selection cards
                Row(
                  children: [
                    Expanded(
                      child: _PlanTile(
                        title: 'Monthly',
                        price: monthlyProduct?.price ?? '\$2.99 / mo',
                        badge: 'FLEXIBLE',
                        selected: !_yearlySelected,
                        onTap: () => setState(() => _yearlySelected = false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PlanTile(
                        title: 'Annual',
                        price: yearlyProduct?.price ?? '\$24.99 / yr',
                        badge: 'SAVE 30%',
                        selected: _yearlySelected,
                        onTap: () => setState(() => _yearlySelected = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (active) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.emerald.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.emerald),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.emerald,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                access.activePlanId ==
                                        MonetizationConfig.yearlyProductId
                                    ? 'Sakinah Plus Annual is active'
                                    : access.activePlanId ==
                                            MonetizationConfig.monthlyProductId
                                        ? 'Sakinah Plus Monthly is active'
                                        : 'Sakinah Plus is active.',
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (access.subscriptionSourceLabel != null ||
                                  access.subscriptionRenewsAt != null)
                                Text(
                                  [
                                    if (access.subscriptionSourceLabel != null)
                                      access.subscriptionSourceLabel!,
                                    if (access.subscriptionRenewsAt != null)
                                      'Renews ${access.subscriptionRenewsAt}',
                                  ].join(' • '),
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh status',
                          onPressed: access.busy
                              ? null
                              : () => _refreshAccountEntitlement(),
                          icon: Icon(
                            Icons.refresh_rounded,
                            color: p.emerald,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.textPrimary,
                      side: BorderSide(color: p.divider),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () => _openManageSubscription(context, access),
                    icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                    label: const Text(
                      'Manage / Cancel Subscription',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ]
                else ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.gold,
                      foregroundColor: const Color(0xFF141005),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    onPressed: access.busy
                        ? null
                        : () => _handleSubscribeTap(context, auth, access),
                    icon: access.busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Color(0xFF141005),
                            ),
                          )
                        : Icon(
                            auth.isSignedIn
                                ? Icons.workspace_premium_rounded
                                : Icons.login_rounded,
                          ),
                    label: Text(
                      ctaLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: access.busy
                            ? null
                            : () async {
                                final token = auth.googleIdToken ??
                                    await auth.refreshGoogleIdTokenSilently();
                                await access.restorePurchases(
                                  email: auth.account?.email,
                                  idToken: token,
                                );
                              },
                        child: const Text('Restore Purchases'),
                      ),
                      const Text(
                        '•',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                      TextButton(
                        onPressed: access.busy
                            ? null
                            : () => _openSetupSheet(context, auth, access),
                        child: const Text('Billing Status'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),

                // Compact benefits container
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.divider),
                  ),
                  child: Column(
                    children: [
                      _PerkRow(
                        icon: Icons.block_rounded,
                        color: p.emerald,
                        title: 'No Ads Between Tracks',
                      ),
                      Divider(height: 22, color: p.divider),
                      _PerkRow(
                        icon: Icons.download_for_offline_rounded,
                        color: p.goldSoft,
                        title: 'Unlimited Offline Downloads',
                      ),
                      Divider(height: 22, color: p.divider),
                      const _PerkRow(
                        icon: Icons.auto_awesome_motion_rounded,
                        color: Color(0xFF14B8A6),
                        title: 'HD Haramain, Galaxy, Nature & Earth',
                      ),
                      Divider(height: 22, color: p.divider),
                      _PerkRow(
                        icon: Icons.cloud_sync_rounded,
                        color: p.emeraldSoft,
                        title: 'Cross-Device Google Sync',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Compact account chip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.divider),
                  ),
                  child: Row(
                    children: [
                      UserAvatar(account: auth.account, radius: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          auth.isSignedIn
                              ? auth.account!.email
                              : 'Sign in to link your Google account',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (!auth.isSignedIn)
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            AppTheme.smoothRoute<void>(const AuthScreen()),
                          ),
                          child: const Text('Sign In'),
                        )
                      else
                        Icon(
                          Icons.verified_user_rounded,
                          color: p.emerald,
                          size: 18,
                        ),
                    ],
                  ),
                ),

                if (access.statusMessage != null && !active) ...[
                  const SizedBox(height: 10),
                  Text(
                    access.statusMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Required Google Play auto-renewal disclosure
                Text(
                  'Auto-renews via Google Play unless canceled at least 24h before renewal in Play Store → Subscriptions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        AppTheme.smoothRoute<void>(
                          const LegalPolicyScreen(
                            initialSection: LegalSection.privacy,
                          ),
                        ),
                      ),
                      child: const Text(
                        'Privacy Policy',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    const Text(
                      '•',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        AppTheme.smoothRoute<void>(
                          const LegalPolicyScreen(
                            initialSection: LegalSection.terms,
                          ),
                        ),
                      ),
                      child: const Text(
                        'Terms & Subscriptions',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PerkRow extends StatelessWidget {
  const _PerkRow({
    required this.icon,
    required this.color,
    required this.title,
  });

  final IconData icon;
  final Color color;
  final String title;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: p.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.title,
    required this.price,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String price;
  final String badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? p.surfaceElevated : p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? p.gold : p.divider,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              badge,
              style: TextStyle(
                color: selected ? p.goldSoft : p.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: p.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              price,
              style: TextStyle(
                color: p.emerald,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetupRow extends StatelessWidget {
  const _SetupRow({
    required this.done,
    required this.title,
    required this.subtitle,
  });

  final bool done;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.schedule_rounded,
          color: done ? p.emerald : p.goldSoft,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CopyIdChip extends StatelessWidget {
  const _CopyIdChip({
    required this.label,
    required this.value,
    required this.onCopy,
  });

  final String label;
  final String value;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value,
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
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.copy_rounded,
              size: 17,
              color: p.emerald,
            ),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}
