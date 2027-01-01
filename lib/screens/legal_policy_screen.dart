import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/config/legal_config.dart';
import '../core/theme/app_theme.dart';

enum LegalSection { privacy, terms }

/// In-app Privacy Policy and Terms / Subscription Disclosure screen
/// matching the public GitHub Pages compliance pages for Google Play Store.
class LegalPolicyScreen extends StatefulWidget {
  const LegalPolicyScreen({
    super.key,
    this.initialSection = LegalSection.privacy,
  });

  final LegalSection initialSection;

  @override
  State<LegalPolicyScreen> createState() => _LegalPolicyScreenState();
}

class _LegalPolicyScreenState extends State<LegalPolicyScreen> {
  late LegalSection _section;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
  }

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label copied')));
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final isPrivacy = _section == LegalSection.privacy;

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: p.textPrimary,
        title: Text(
          isPrivacy ? 'Privacy Policy' : 'Terms & Subscriptions',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          // Toggle pills
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.divider),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _TabPill(
                    label: 'Privacy Policy',
                    selected: isPrivacy,
                    onTap: () =>
                        setState(() => _section = LegalSection.privacy),
                  ),
                ),
                Expanded(
                  child: _TabPill(
                    label: 'Terms & Billing',
                    selected: !isPrivacy,
                    onTap: () => setState(() => _section = LegalSection.terms),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Last updated: ${LegalConfig.lastUpdated} • ${LegalConfig.appName} (${LegalConfig.packageName})',
            style: TextStyle(color: p.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 14),

          if (isPrivacy) ...[
            const _PolicyCard(
              icon: Icons.badge_outlined,
              title: '1. Information We Collect',
              body:
                  'Sakinah works as a guest without requiring an account. If you choose to sign in with Google or email, we receive your display name, email address, and (for Google Sign-In) profile photo URL so we can personalize your profile and sync your library.\n\n'
                  'Your liked Surahs, custom playlists, recently played history, playback progress, and offline audio downloads are stored locally on your device unless you explicitly configure a cloud sync endpoint or export a sync code.',
            ),
            const _PolicyCard(
              icon: Icons.ads_click_rounded,
              title: '2. Advertising (Google AdMob)',
              body:
                  'For free users, Sakinah displays interstitial ads between tracks and supports optional rewarded ads through Google AdMob (App ID: ca-app-pub-3984560152362064~4730795803).\n\n'
                  'Google AdMob may automatically collect and share device identifiers (such as the Advertising ID), approximate location derived from IP address, diagnostics, and ad interaction data for ad delivery, analytics, and fraud prevention. Subscribed Sakinah Plus users do not see ads between tracks.',
            ),
            const _PolicyCard(
              icon: Icons.verified_user_outlined,
              title: '3. Authentication & Subscriptions',
              body:
                  'Optional sign-in and purchase verification use Google Sign-In, Firebase Authentication, Google Play Billing, and Firebase Cloud Functions. We do not collect or store your payment card details — Google Play processes all payments directly. Verified Play purchase tokens are hashed server-side to prevent duplicate entitlement reuse across accounts.',
            ),
            const _PolicyCard(
              icon: Icons.delete_forever_outlined,
              title: '4. Data Retention & Account Deletion',
              body:
                  'You can permanently delete your Sakinah account and clear local profile/library data anytime inside the app via Library → Account & Cloud Sync → Delete Account.\n\n'
                  'You may also request account deletion externally using our web deletion page or by emailing ${LegalConfig.contactEmail}.',
            ),
            const _PolicyCard(
              icon: Icons.child_care_outlined,
              title: '5. Security & Contact',
              body:
                  'Network communications use HTTPS encryption. If you have privacy questions, copyright concerns, or data requests, contact ${LegalConfig.developerName} at ${LegalConfig.contactEmail}.',
            ),
          ] else ...[
            const _PolicyCard(
              icon: Icons.workspace_premium_outlined,
              title: '1. Sakinah Plus Subscriptions',
              body:
                  'Sakinah offers optional auto-renewing subscriptions through Google Play Billing:\n'
                  '• Monthly Plan (noorify_plus_monthly)\n'
                  '• Annual Plan (noorify_plus_yearly)\n\n'
                  'Exact pricing in your local currency is always shown by Google Play before you confirm payment. Payment is charged to your Google Play account upon purchase confirmation.',
            ),
            const _PolicyCard(
              icon: Icons.autorenew_rounded,
              title: '2. Auto-Renewal & Cancellation',
              body:
                  'Subscriptions automatically renew unless canceled at least 24 hours before the end of the current billing period. You can manage or cancel your subscription anytime in Google Play Store → Payments & subscriptions → Subscriptions.\n\n'
                  'Use the "Restore Purchases" button on the Subscription screen after reinstalling or switching devices.',
            ),
            const _PolicyCard(
              icon: Icons.music_note_outlined,
              title: '3. Audio Streaming & Content',
              body:
                  'Quran recitations and Halal vocal tracks are streamed from third-party public audio hosts. Offline downloads are unlocked with an active Sakinah Plus subscription for personal, non-commercial listening inside the app.\n\n'
                  'Rights holders may request content removal by emailing ${LegalConfig.contactEmail}.',
            ),
            const _PolicyCard(
              icon: Icons.gavel_outlined,
              title: '4. Contact & Account Termination',
              body:
                  'You may stop using Sakinah and delete your account at any time from Account & Cloud Sync. For support, refunds under Google Play policies, or legal inquiries, contact ${LegalConfig.contactEmail}.',
            ),
          ],

          const SizedBox(height: 10),
          _UrlCopyTile(
            label: 'Public Privacy Policy URL (Play Console)',
            url: LegalConfig.privacyPolicyUrl,
            onCopy: () => _copy('Privacy Policy URL', LegalConfig.privacyPolicyUrl),
          ),
          const SizedBox(height: 8),
          _UrlCopyTile(
            label: 'Web Account Deletion URL (Data Safety)',
            url: LegalConfig.deleteAccountUrl,
            onCopy: () => _copy('Deletion URL', LegalConfig.deleteAccountUrl),
          ),
          const SizedBox(height: 8),
          _UrlCopyTile(
            label: 'Support & Privacy Contact Email',
            url: LegalConfig.contactEmail,
            onCopy: () => _copy('Email', LegalConfig.contactEmail),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? p.emerald : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? p.onAccent : p.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: p.goldSoft, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _UrlCopyTile extends StatelessWidget {
  const _UrlCopyTile({
    required this.label,
    required this.url,
    required this.onCopy,
  });

  final String label;
  final String url;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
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
                const SizedBox(height: 2),
                Text(
                  url,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.emerald,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            icon: Icon(
              Icons.copy_rounded,
              color: p.emerald,
              size: 18,
            ),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}
