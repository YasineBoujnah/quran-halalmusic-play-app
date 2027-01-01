import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../services/auth_sync_service.dart';
import '../services/storage_service.dart';
import '../widgets/glass_surface.dart';
import 'auth_screen.dart';
import 'legal_policy_screen.dart';

/// Optional User Account & Cloud Sync settings screen.
class AccountSyncScreen extends StatefulWidget {
  const AccountSyncScreen({super.key});

  @override
  State<AccountSyncScreen> createState() => _AccountSyncScreenState();
}

class _AccountSyncScreenState extends State<AccountSyncScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _endpointController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _syncCodeController = TextEditingController();
  bool _autoSync = true;
  bool _showCloudForm = false;
  bool _creatingAccount = true;
  bool _authBusy = false;

  @override
  void initState() {
    super.initState();
    final sync = context.read<AuthSyncService>();
    _endpointController.text = sync.remoteEndpoint;
    _apiKeyController.text = sync.remoteApiKey;
    _autoSync = sync.autoSync;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _endpointController.dispose();
    _apiKeyController.dispose();
    _syncCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final sync = context.watch<AuthSyncService>();
    final storage = context.watch<StorageService>();
    final account = sync.account;

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: p.textPrimary,
        title: Text(
          'Account & Cloud Sync',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
        ),
      ),
      body: GlassBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            // Islamic Brand & Account Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: p.isDark
                      ? [const Color(0xFF143528), p.surface]
                      : [const Color(0xFFDDF1E8), p.surface],
                ),
                border: Border.all(color: p.gold.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: p.surfaceHighlight,
                    backgroundImage: account?.photoUrl == null
                        ? null
                        : NetworkImage(account!.photoUrl!),
                    child: account?.photoUrl == null
                        ? Icon(
                            Icons.person_rounded,
                            size: 32,
                            color: p.emerald,
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account?.displayName ?? 'Guest Listener',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          account != null
                              ? account.email
                              : 'Optional account • Listening locally',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${storage.likedIds.length} likes • ${storage.customPlaylists.length} custom playlists',
                          style: TextStyle(
                            color: p.goldSoft,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (account != null)
                    TextButton(
                      onPressed: sync.signOut,
                      child: Text(
                        'Sign Out',
                        style: TextStyle(
                          color: p.emerald,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (account == null) ...[
              Text(
                _creatingAccount ? 'Create your account' : 'Sign in',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              if (sync.pendingVerificationEmail != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: p.gold.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verification link sent to ${sync.pendingVerificationEmail}',
                        style: TextStyle(color: p.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        sync.statusMessage ??
                            'Open the link, then verify here.',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _authBusy
                            ? null
                            : () => _runAuthAction(sync.checkEmailVerification),
                        child: const Text("I've verified my email"),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_creatingAccount) ...[
                TextField(
                  controller: _nameController,
                  style: TextStyle(color: p.textPrimary),
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Display Name',
                    hintText: 'e.g. Yassine',
                    labelStyle: TextStyle(color: p.textSecondary),
                    hintStyle: TextStyle(color: p.textMuted),
                    filled: true,
                    fillColor: p.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: p.divider),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: _emailController,
                style: TextStyle(color: p.textPrimary),
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'you@example.com',
                  labelStyle: TextStyle(color: p.textSecondary),
                  hintStyle: TextStyle(color: p.textMuted),
                  filled: true,
                  fillColor: p.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.divider),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                style: TextStyle(color: p.textPrimary),
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  labelStyle: TextStyle(color: p.textSecondary),
                  helperText: _creatingAccount ? 'At least 6 characters' : null,
                  helperStyle: TextStyle(color: p.textMuted),
                  filled: true,
                  fillColor: p.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: p.divider),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.emerald,
                  foregroundColor: p.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: _authBusy ? null : () => _submitEmailAuth(sync),
                icon: const Icon(Icons.login_rounded),
                label: Text(
                  _authBusy
                      ? 'Please wait...'
                      : _creatingAccount
                      ? 'Create account & verify email'
                      : 'Sign in with email',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: _authBusy
                    ? null
                    : () => setState(() => _creatingAccount = !_creatingAccount),
                child: Text(
                  _creatingAccount
                      ? 'Already have an account? Sign in'
                      : 'New here? Create an account',
                ),
              ),
              OutlinedButton.icon(
                onPressed: _authBusy
                    ? null
                    : () {
                        if (sync.googleOAuthConfigured) {
                          _runAuthAction(sync.signInWithGoogle);
                        } else {
                          Navigator.of(context).push(
                            AppTheme.smoothRoute<void>(const AuthScreen()),
                          );
                        }
                      },
                icon: const Icon(Icons.g_mobiledata_rounded, size: 27),
                label: const Text('Continue with Google'),
              ),
              const SizedBox(height: 22),
            ],

            // Sync Controls
            Text(
              'Library Sync',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            GlassCard(
              borderRadius: 16,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        sync.isSyncing
                            ? Icons.sync_rounded
                            : Icons.cloud_done_outlined,
                        color: p.emerald,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sync.lastSyncedAt != null
                                  ? 'Last synced: ${sync.lastSyncedAt!.toLocal().toString().substring(0, 16)}'
                                  : 'Not synced yet',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (sync.statusMessage != null)
                              Text(
                                sync.statusMessage!,
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.emerald,
                          foregroundColor: p.onAccent,
                        ),
                        onPressed: sync.isSyncing ? null : sync.syncNow,
                        child: Text(sync.isSyncing ? 'Syncing...' : 'Sync Now'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: p.divider),
                  const SizedBox(height: 8),
                  Text(
                    'Cross-Device Sync Code',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Copy your encrypted snapshot key to restore liked Surahs & playlists on another phone or browser.',
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: p.emerald,
                            side: BorderSide(color: p.emerald.withValues(alpha: 0.45)),
                          ),
                          onPressed: () async {
                            final code = sync.exportSyncCode();
                            await Clipboard.setData(ClipboardData(text: code));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Sync Code copied to clipboard!'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: const Text('Copy Sync Code'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _syncCodeController,
                          style: TextStyle(color: p.textPrimary, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Paste NOORIFY-SYNC:... code',
                            hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
                            filled: true,
                            fillColor: p.surfaceElevated,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: p.divider),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: p.divider),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.emerald,
                          foregroundColor: p.onAccent,
                        ),
                        onPressed: () async {
                          final ok = await sync.importSyncCode(
                            _syncCodeController.text,
                          );
                          if (ok) _syncCodeController.clear();
                        },
                        child: const Text('Restore'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Optional Remote REST Cloud Server Config
            Container(
              decoration: BoxDecoration(
                color: p.glassFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.glassBorder),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: _showCloudForm,
                  onExpansionChanged: (v) => setState(() => _showCloudForm = v),
                  iconColor: p.textSecondary,
                  collapsedIconColor: p.textSecondary,
                  title: Text(
                    'Custom Cloud Endpoint (Firebase / Supabase REST)',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  subtitle: Text(
                    sync.remoteEndpoint.isEmpty
                        ? 'Optional remote URL for automatic cloud sync'
                        : sync.remoteEndpoint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        children: [
                          TextField(
                            controller: _endpointController,
                            style: TextStyle(color: p.textPrimary),
                            decoration: InputDecoration(
                              labelText: 'JSON PUT/GET Endpoint URL',
                              hintText:
                                  'https://your-project.firebaseio.com/users/1.json',
                              labelStyle: TextStyle(color: p.textSecondary),
                              hintStyle: TextStyle(color: p.textMuted),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _apiKeyController,
                            style: TextStyle(color: p.textPrimary),
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: 'Optional Bearer Token / API Key',
                              labelStyle: TextStyle(color: p.textSecondary),
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Auto-sync when signing in',
                              style: TextStyle(color: p.textPrimary),
                            ),
                            value: _autoSync,
                            onChanged: (v) => setState(() => _autoSync = v),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.emerald,
                                foregroundColor: p.onAccent,
                              ),
                              onPressed: () async {
                                await sync.configureEndpoint(
                                  endpointUrl: _endpointController.text,
                                  apiKey: _apiKeyController.text,
                                  autoSync: _autoSync,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Cloud sync settings saved'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Save Endpoint'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Privacy Policy, Terms & Required Account Deletion (Google Play Compliance)
            Text(
              'Privacy & Legal',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            GlassCard(
              borderRadius: 14,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.privacy_tip_outlined,
                      color: p.emerald,
                    ),
                    title: Text(
                      'Privacy Policy',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Google Sign-In, AdMob & data handling disclosures',
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: p.textMuted,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        AppTheme.smoothRoute<void>(
                          const LegalPolicyScreen(
                            initialSection: LegalSection.privacy,
                          ),
                        ),
                      );
                    },
                  ),
                  Divider(height: 1, color: p.divider),
                  ListTile(
                    leading: Icon(
                      Icons.description_outlined,
                      color: p.goldSoft,
                    ),
                    title: Text(
                      'Terms & Subscriptions',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Auto-renewal, cancellation & content policy',
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: p.textMuted,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        AppTheme.smoothRoute<void>(
                          const LegalPolicyScreen(
                            initialSection: LegalSection.terms,
                          ),
                        ),
                      );
                    },
                  ),
                  if (account != null) ...[
                    Divider(height: 1, color: p.divider),
                    ListTile(
                      leading: Icon(
                        Icons.delete_forever_rounded,
                        color: p.error,
                      ),
                      title: Text(
                        'Delete Account',
                        style: TextStyle(
                          color: p.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        'Permanently delete your account & saved data',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      onTap:
                          _authBusy ? null : () => _confirmDeleteAccount(sync),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteAccount(AuthSyncService sync) async {
    final p = AppTheme.palette(context);
    var clearLocalData = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: p.surfaceElevated,
          title: Text(
            'Delete Sakinah Account?',
            style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This permanently deletes your Sakinah account profile and signs you out. Note: deleting your account does not cancel an active Google Play subscription — manage billing in Google Play Store.',
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: clearLocalData,
                onChanged: (v) =>
                    setDialogState(() => clearLocalData = v ?? true),
                title: Text(
                  'Also clear likes, playlists & history on this device',
                  style: TextStyle(color: p.textPrimary, fontSize: 12.5),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete Account'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runAuthAction(
      () => sync.deleteAccount(clearLocalLibrary: clearLocalData),
    );
    if (mounted) {
      _showMessage(sync.statusMessage ?? 'Account deleted.');
    }
  }

  Future<void> _submitEmailAuth(AuthSyncService sync) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showMessage('Enter your email and password.');
      return;
    }
    await _runAuthAction(() async {
      if (_creatingAccount) {
        await sync.registerWithEmail(
          displayName: _nameController.text,
          email: email,
          password: password,
        );
      } else {
        await sync.signInWithEmail(email: email, password: password);
      }
    });
  }

  Future<void> _runAuthAction(Future<void> Function() action) async {
    setState(() => _authBusy = true);
    try {
      await action();
    } catch (error) {
      _showMessage(error.toString());
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
