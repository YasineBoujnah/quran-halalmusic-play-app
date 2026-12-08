import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../services/auth_sync_service.dart';
import '../services/storage_service.dart';

/// Optional User Account & Cloud Sync settings screen.
class AccountSyncScreen extends StatefulWidget {
  const AccountSyncScreen({super.key});

  @override
  State<AccountSyncScreen> createState() => _AccountSyncScreenState();
}

class _AccountSyncScreenState extends State<AccountSyncScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _endpointController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _syncCodeController = TextEditingController();
  bool _autoSync = true;
  bool _showCloudForm = false;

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
    _endpointController.dispose();
    _apiKeyController.dispose();
    _syncCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<AuthSyncService>();
    final storage = context.watch<StorageService>();
    final account = sync.account;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Account & Cloud Sync'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Islamic Brand & Account Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF143528), AppTheme.surface],
              ),
              border: Border.all(
                color: AppTheme.gold.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/images/noorify_logo.jpg',
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.person_rounded,
                      size: 48,
                      color: AppTheme.emerald,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account?.displayName ?? 'Guest Listener',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        account != null
                            ? account.email
                            : 'Optional account • Listening locally',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${storage.likedIds.length} likes • ${storage.customPlaylists.length} custom playlists',
                        style: const TextStyle(
                          color: AppTheme.goldSoft,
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
                    child: const Text('Sign Out'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (account == null) ...[
            Text(
              'Sign In or Create Profile (Optional)',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Display Name',
                hintText: 'e.g. Yassine',
                filled: true,
                fillColor: AppTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'you@example.com',
                filled: true,
                fillColor: AppTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.emerald,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              onPressed: () async {
                final email = _emailController.text.trim();
                if (email.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter an email')),
                  );
                  return;
                }
                await sync.signIn(
                  displayName: _nameController.text,
                  email: email,
                );
              },
              icon: const Icon(Icons.login_rounded),
              label: const Text(
                'Continue with Profile',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 22),
          ],

          // Sync Controls
          Text(
            'Library Sync',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      sync.isSyncing
                          ? Icons.sync_rounded
                          : Icons.cloud_done_outlined,
                      color: AppTheme.emerald,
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
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (sync.statusMessage != null)
                            Text(
                              sync.statusMessage!,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.emerald,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: sync.isSyncing ? null : sync.syncNow,
                      child: Text(sync.isSyncing ? 'Syncing...' : 'Sync Now'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'Cross-Device Sync Code',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Copy your encrypted snapshot key to restore liked Surahs & playlists on another phone or browser.',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final code = sync.exportSyncCode();
                          await Clipboard.setData(ClipboardData(text: code));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Sync Code copied to clipboard!',
                                ),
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
                        decoration: InputDecoration(
                          hintText: 'Paste NOORIFY-SYNC:... code',
                          filled: true,
                          fillColor: AppTheme.surfaceElevated,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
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
                      onPressed: () async {
                        final ok =
                            await sync.importSyncCode(_syncCodeController.text);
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
          ExpansionTile(
            initiallyExpanded: _showCloudForm,
            onExpansionChanged: (v) => setState(() => _showCloudForm = v),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            collapsedShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            backgroundColor: AppTheme.surface,
            collapsedBackgroundColor: AppTheme.surface,
            title: const Text('Custom Cloud Endpoint (Firebase / Supabase REST)'),
            subtitle: Text(
              sync.remoteEndpoint.isEmpty
                  ? 'Optional remote URL for automatic cloud sync'
                  : sync.remoteEndpoint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    TextField(
                      controller: _endpointController,
                      decoration: const InputDecoration(
                        labelText: 'JSON PUT/GET Endpoint URL',
                        hintText: 'https://your-project.firebaseio.com/users/1.json',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _apiKeyController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Optional Bearer Token / API Key',
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto-sync when signing in'),
                      value: _autoSync,
                      onChanged: (v) => setState(() => _autoSync = v),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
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
        ],
      ),
    );
  }
}
