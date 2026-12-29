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

/// Navigates an unsubscribed user who tapped Download directly to the Subscription
/// plans screen with a clear banner explaining that offline downloads require Noorify Plus.
Future<void> openDownloadSubscriptionPrompt(
  BuildContext context, {
  String? trackTitle,
}) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SubscriptionScreen(
        requiredForDownload: true,
        trackTitle: trackTitle,
      ),
    ),
  );
}

/// Luxury Spotify-inspired Subscription screen backed strictly by real Google Play Billing
/// and live Google AdMob / Firebase verification status (zero fake activation buttons).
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
  bool _yearlySelected = true;

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label copied')));
  }

  Future<void> _openGoogleMonetizationSetupSheet(
    BuildContext context,
    AuthSyncService auth,
    DownloadAccessService access,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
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
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppTheme.goldSoft,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Google Play & AdMob Setup',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Real billing & ad revenue linked to your Google account',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SetupChecklistTile(
                  done: auth.isSignedIn,
                  title: '1. Google Account Sign-In',
                  subtitle: auth.isSignedIn
                      ? 'Signed in as ${auth.account!.email}'
                      : 'Sign in with Google first to bind subscriptions to your account.',
                ),
                const SizedBox(height: 8),
                _SetupChecklistTile(
                  done: access.storeProductReady,
                  title: '2. Google Play Console Subscriptions',
                  subtitle: access.storeProductReady
                      ? 'Live products loaded (${MonetizationConfig.monthlyProductId}, ${MonetizationConfig.yearlyProductId})'
                      : 'Upload signed .aab to Internal Testing & activate products: ${MonetizationConfig.monthlyProductId} & ${MonetizationConfig.yearlyProductId}',
                ),
                const SizedBox(height: 8),
                _SetupChecklistTile(
                  done: access.purchaseReady,
                  title: '3. Server-Side Purchase Verification',
                  subtitle: access.purchaseReady
                      ? 'Firebase verifier ready (validateGooglePlaySubscription).'
                      : access.purchaseReadinessMessage,
                ),
                const SizedBox(height: 8),
                _SetupChecklistTile(
                  done: MonetizationConfig.hasProductionAdUnits,
                  title: '4. Google AdMob Live Ad Units',
                  subtitle: MonetizationConfig.hasProductionAdUnits
                      ? (MonetizationConfig.usingTestAdUnits
                            ? 'Live AdMob App ID & Interstitial/Rewarded IDs saved (auto-uses safe Google test ads in debug builds, live ads in release builds).'
                            : 'Live AdMob production ad units active.')
                      : 'Currently using Google test AdMob IDs. Add your live App ID & Interstitial/Rewarded Unit IDs to earn revenue.',
                ),
                const SizedBox(height: 14),
                _CopyIdChip(
                  label: 'Android Package ID',
                  value: AuthConfig.androidPackageName,
                  onCopy: () => _copy(
                    context,
                    'Package ID',
                    AuthConfig.androidPackageName,
                  ),
                ),
                const SizedBox(height: 8),
                _CopyIdChip(
                  label: 'Play Subscription Product IDs',
                  value:
                      '${MonetizationConfig.monthlyProductId}, ${MonetizationConfig.yearlyProductId}',
                  onCopy: () => _copy(
                    context,
                    'Subscription IDs',
                    '${MonetizationConfig.monthlyProductId}, ${MonetizationConfig.yearlyProductId}',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: access.busy
                      ? null
                      : () async {
                          await access.refreshStoreProducts();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Refresh Google Play Products'),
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
      ).push(MaterialPageRoute<void>(builder: (_) => const AuthScreen()));
      return;
    }

    if (access.storeProductReady && access.purchaseReady) {
      await access.buySubscription(yearly: _yearlySelected);
      return;
    }

    // Attempt a live Google Play query first before showing setup checklist
    await access.refreshStoreProducts();
    if (!context.mounted) return;

    if (access.storeProductReady && access.purchaseReady) {
      await access.buySubscription(yearly: _yearlySelected);
    } else {
      await _openGoogleMonetizationSetupSheet(context, auth, access);
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = context.watch<DownloadAccessService>();
    final auth = context.watch<AuthSyncService>();
    final monthlyProduct = access.monthlyProduct;
    final yearlyProduct = access.yearlyProduct;
    final active = access.hasSubscription;

    final ctaLabel = !auth.isSignedIn
        ? 'Sign in with Google to Subscribe'
        : access.storeProductReady && access.purchaseReady
        ? 'Subscribe with ${access.storeName}'
        : 'Subscribe with ${access.storeName}';

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 220,
            backgroundColor: AppTheme.surface,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1A4D38),
                      Color(0xFF0E291E),
                      AppTheme.background,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 48, 20, 18),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppTheme.emerald.withValues(alpha: 0.22)
                                : AppTheme.gold.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: active ? AppTheme.emerald : AppTheme.gold,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                active
                                    ? Icons.verified_rounded
                                    : Icons.workspace_premium_rounded,
                                size: 15,
                                color: active
                                    ? AppTheme.emerald
                                    : AppTheme.goldSoft,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                active
                                    ? 'NOORIFY PLUS ACTIVE'
                                    : 'GOOGLE PLAY SUBSCRIPTION',
                                style: TextStyle(
                                  color: active
                                      ? AppTheme.emerald
                                      : AppTheme.goldSoft,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                  letterSpacing: 0.85,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Pure Quran & Halal Audio,\nZero Interruptions',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            height: 1.16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Billed securely via Google Play • Cancel anytime in Play Store',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            sliver: SliverList.list(
              children: [
                if (widget.requiredForDownload && !active) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.gold.withValues(alpha: 0.22),
                          AppTheme.emerald.withValues(alpha: 0.14),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.gold.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          color: AppTheme.goldSoft,
                          size: 24,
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
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.trackTitle != null &&
                                        widget.trackTitle!.trim().isNotEmpty
                                    ? 'You need a Noorify Plus subscription to download "${widget.trackTitle}" for offline listening. Choose a plan below.'
                                    : 'You need a Noorify Plus subscription to download Surahs & Halal tracks offline. Choose a plan below.',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 12.5,
                                  height: 1.35,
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
                // Connected Google Account banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: auth.isSignedIn
                          ? AppTheme.emerald.withValues(alpha: 0.5)
                          : AppTheme.divider,
                    ),
                  ),
                  child: Row(
                    children: [
                      UserAvatar(account: auth.account, radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              auth.isSignedIn
                                  ? auth.account!.displayName
                                  : 'Connect Your Google Account',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              auth.isSignedIn
                                  ? auth.account!.email
                                  : 'Required to tie your real Google Play subscription to your profile',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!auth.isSignedIn)
                        FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const AuthScreen(),
                              ),
                            );
                          },
                          child: const Text('Sign In'),
                        )
                      else
                        const Icon(
                          Icons.verified_user_rounded,
                          color: AppTheme.emerald,
                          size: 20,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Real Plan Selection Cards immediately visible at top
                Text(
                  'Choose Your Subscription Plan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _PlanTile(
                        title: 'Monthly',
                        price: monthlyProduct?.price ?? '\$2.99 / mo',
                        subLabel: monthlyProduct != null
                            ? 'Google Play Live'
                            : MonetizationConfig.monthlyProductId,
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
                        subLabel: yearlyProduct != null
                            ? 'Google Play Live'
                            : MonetizationConfig.yearlyProductId,
                        badge: 'BEST VALUE • SAVE 30%',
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
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.emerald),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.emerald,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Noorify Plus is verified & active! Ads are disabled and offline downloads are unlocked.',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.gold,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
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
                              color: Colors.black,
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
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: access.busy ? null : access.restorePurchases,
                        icon: const Icon(Icons.restore_rounded, size: 17),
                        label: const Text('Restore Purchases'),
                      ),
                      const SizedBox(width: 6),
                      TextButton.icon(
                        onPressed: access.busy
                            ? null
                            : () => _openGoogleMonetizationSetupSheet(
                                context,
                                auth,
                                access,
                              ),
                        icon: const Icon(Icons.tune_rounded, size: 17),
                        label: const Text('Billing & AdMob Setup'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 22),

                Text(
                  'Optimizations You Unlock',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const _BenefitCard(
                  icon: Icons.block_rounded,
                  accent: AppTheme.emerald,
                  title: 'No Ads Between Tracks',
                  description:
                      'Listen continuously without Google AdMob breaks after long Surahs or every 3 short tracks.',
                ),
                const SizedBox(height: 10),
                const _BenefitCard(
                  icon: Icons.download_for_offline_rounded,
                  accent: AppTheme.gold,
                  title: 'Unlimited Offline Downloads',
                  description:
                      'Download any Surah or Halal track like Darbuna Darbun Tawil locally for offline listening.',
                ),
                const SizedBox(height: 10),
                const _BenefitCard(
                  icon: Icons.auto_awesome_motion_rounded,
                  accent: Color(0xFF14B8A6),
                  title: 'HD Quran Visual Backdrops',
                  description:
                      'Contemplate with Haramain, Galaxy, Nature, and Earth high-definition looping visual themes.',
                ),
                const SizedBox(height: 10),
                const _BenefitCard(
                  icon: Icons.cloud_sync_rounded,
                  accent: Color(0xFF059669),
                  title: 'Cross-Device Google Sync',
                  description:
                      'Your verified Google Play entitlement and saved library stay linked to your account.',
                ),
                const SizedBox(height: 22),

                // Free vs Plus comparison card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Free vs. Noorify Plus',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 12),
                      _CompareRow(
                        feature: 'AdMob ads after 1 long / 3 short tracks',
                        freeText: 'Yes',
                        plusText: 'Ad-Free',
                      ),
                      Divider(height: 18),
                      _CompareRow(
                        feature: 'Offline Surah & Halal downloads',
                        freeText: 'Locked',
                        plusText: 'Unlimited',
                      ),
                      Divider(height: 18),
                      _CompareRow(
                        feature: 'Haramain / Galaxy / Nature / Earth HD',
                        freeText: 'Included',
                        plusText: 'HD Unlocked',
                      ),
                    ],
                  ),
                ),

                if (access.statusMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    access.statusMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                // Live Google Play & AdMob Connection Status Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Google Play & AdMob Status',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          InkWell(
                            onTap: access.busy
                                ? null
                                : access.refreshStoreProducts,
                            child: const Text(
                              'Refresh',
                              style: TextStyle(
                                color: AppTheme.emerald,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _StatusLine(
                        ok: access.storeProductReady,
                        text:
                            'Play Billing: ${access.storeProductReady ? "Live Products Connected" : "Awaiting Play Console Products"}',
                      ),
                      const SizedBox(height: 4),
                      _StatusLine(
                        ok: access.purchaseReady,
                        text:
                            'Purchase Verifier: ${access.purchaseReady ? "Firebase Verified Ready" : "Awaiting Firebase Auth & Function"}',
                      ),
                      const SizedBox(height: 4),
                      _StatusLine(
                        ok: MonetizationConfig.hasProductionAdUnits,
                        text: MonetizationConfig.hasProductionAdUnits
                            ? (MonetizationConfig.usingTestAdUnits
                                  ? 'Google AdMob: Live IDs Connected (Safe Test Ads in Debug)'
                                  : 'Google AdMob: Production Ad Units Active')
                            : 'Google AdMob: Test Ad Units Active (Ready for Your Live IDs)',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Subscriptions automatically renew unless canceled at least 24 hours before the end of the current billing period in Google Play Store → Payments & subscriptions → Subscriptions. Exact local pricing is shown before purchase confirmation.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LegalPolicyScreen(
                              initialSection: LegalSection.privacy,
                            ),
                          ),
                        );
                      },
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
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LegalPolicyScreen(
                              initialSection: LegalSection.terms,
                            ),
                          ),
                        );
                      },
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

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.ok, required this.text});

  final bool ok;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.schedule_rounded,
          size: 15,
          color: ok ? AppTheme.emerald : AppTheme.goldSoft,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _SetupChecklistTile extends StatelessWidget {
  const _SetupChecklistTile({
    required this.done,
    required this.title,
    required this.subtitle,
  });

  final bool done;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: done
              ? AppTheme.emerald.withValues(alpha: 0.45)
              : AppTheme.divider,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            color: done ? AppTheme.emerald : AppTheme.goldSoft,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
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
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.copy_rounded,
              size: 18,
              color: AppTheme.emerald,
            ),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 22),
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
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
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
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.feature,
    required this.freeText,
    required this.plusText,
  });

  final String feature;
  final String freeText;
  final String plusText;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            feature,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            freeText,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            plusText,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppTheme.emerald,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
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
    required this.subLabel,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String price;
  final String subLabel;
  final String badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppTheme.surfaceElevated : AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppTheme.gold : AppTheme.divider,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              badge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? AppTheme.goldSoft : AppTheme.textMuted,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              price,
              style: const TextStyle(
                color: AppTheme.emerald,
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
