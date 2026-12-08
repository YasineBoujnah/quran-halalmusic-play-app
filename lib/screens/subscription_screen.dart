import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../services/download_access_service.dart';

/// Luxury Spotify-inspired Subscription screen highlighting Plus optimizations.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _yearlySelected = true;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<DownloadAccessService>();
    final product = access.subscriptionProduct;
    final active = access.hasSubscription;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 205,
            backgroundColor: AppTheme.surface,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1D4D38),
                      Color(0xFF0E251B),
                      AppTheme.background,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 46, 20, 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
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
                                active ? 'NOORIFY PLUS ACTIVE' : 'NOORIFY PLUS',
                                style: TextStyle(
                                  color: active
                                      ? AppTheme.emerald
                                      : AppTheme.goldSoft,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  letterSpacing: 0.8,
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
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            height: 1.18,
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
                      'Listen continuously without ad breaks after long Surahs or every 3 short tracks.',
                ),
                const SizedBox(height: 10),
                const _BenefitCard(
                  icon: Icons.download_for_offline_rounded,
                  accent: AppTheme.gold,
                  title: 'Unlimited Offline Downloads',
                  description:
                      'Download any Quran Surah by Yasser Al-Dosari or Halal Nasheed to play anywhere offline.',
                ),
                const SizedBox(height: 10),
                const _BenefitCard(
                  icon: Icons.auto_awesome_motion_rounded,
                  accent: Color(0xFF14B8A6),
                  title: 'Immersive Quran Video Backdrops',
                  description:
                      'Reflect with peaceful Galaxy, Nature, and Earth ambient looping video themes.',
                ),
                const SizedBox(height: 10),
                const _BenefitCard(
                  icon: Icons.cloud_sync_rounded,
                  accent: Color(0xFF059669),
                  title: 'Seamless Cross-Device Sync',
                  description:
                      'Keep liked tracks, custom playlists, and resume timestamps backed up.',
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
                        feature: 'Ads after 1 long / 3 short tracks',
                        freeText: 'Yes',
                        plusText: 'Ad-Free',
                      ),
                      Divider(height: 18),
                      _CompareRow(
                        feature: 'Offline Surah & Song downloads',
                        freeText: 'Locked',
                        plusText: 'Unlimited',
                      ),
                      Divider(height: 18),
                      _CompareRow(
                        feature: 'Quran Galaxy / Nature / Earth video',
                        freeText: 'Included',
                        plusText: 'HD Unlocked',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Plan selection cards
                Row(
                  children: [
                    Expanded(
                      child: _PlanTile(
                        title: 'Monthly',
                        price: product?.price ?? '\$2.99 / mo',
                        badge: 'FLEXIBLE',
                        selected: !_yearlySelected,
                        onTap: () => setState(() => _yearlySelected = false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PlanTile(
                        title: 'Annual',
                        price: '\$24.99 / yr',
                        badge: 'SAVE 30%',
                        selected: _yearlySelected,
                        onTap: () => setState(() => _yearlySelected = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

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
                            'Noorify Plus is active! Ads are disabled and offline downloads are unlocked.',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (access.hasPreviewSubscription) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: access.cancelPreviewSubscription,
                      child: const Text('Switch back to Free Plan (with Ads)'),
                    ),
                  ],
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
                        : () {
                            if (access.storeProductReady) {
                              access.buySubscription();
                            } else {
                              access.activatePreviewSubscription();
                            }
                          },
                    icon: const Icon(Icons.workspace_premium_rounded),
                    label: Text(
                      access.storeProductReady
                          ? 'Subscribe with ${access.storeName}'
                          : 'Activate Noorify Plus (No Ads + Downloads)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: access.busy ? null : access.restorePurchases,
                    child: const Text('Restore store purchases'),
                  ),
                ],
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
              ],
            ),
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
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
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
              style: TextStyle(
                color: selected ? AppTheme.goldSoft : AppTheme.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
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
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
