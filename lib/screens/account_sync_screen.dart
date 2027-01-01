import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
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
    final s = AppStrings.of(context);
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
          s.pick('Account & Cloud Sync', 'الحساب والمزامنة السحابية'),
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
                          account?.displayName ??
                              s.pick('Guest Listener', 'مستمع ضيف'),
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
                              : s.pick(
                                  'Optional account • Listening locally',
                                  'حساب اختياري • استماع محلي',
                                ),
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.pick(
                            '${storage.likedIds.length} likes • ${storage.customPlaylists.length} custom playlists',
                            '${storage.likedIds.length} إعجاب • ${storage.customPlaylists.length} قوائم مخصصة',
                          ),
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
                        s.pick('Sign Out', 'تسجيل الخروج'),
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
                _creatingAccount
                    ? s.pick('Create your account', 'أنشئ حسابك')
                    : s.pick('Sign in', 'تسجيل الدخول'),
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
                        s.pick(
                          'Verification link sent to ${sync.pendingVerificationEmail}',
                          'تم إرسال رابط التحقق إلى ${sync.pendingVerificationEmail}',
                        ),
                        style: TextStyle(color: p.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        sync.statusMessage ??
                            s.pick(
                              'Open the link, then verify here.',
                              'افتح الرابط ثم أكّد التحقق هنا.',
                            ),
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
                        child: Text(
                          s.pick(
                            "I've verified my email",
                            'لقد تحقّقت من بريدي الإلكتروني',
                          ),
                        ),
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
                    labelText: s.pick('Display Name', 'الاسم المعروض'),
                    hintText: s.pick('e.g. Yassine', 'مثال: ياسين'),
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
                  labelText: s.pick('Email', 'البريد الإلكتروني'),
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
                  labelText: s.pick('Password', 'كلمة المرور'),
                  labelStyle: TextStyle(color: p.textSecondary),
                  helperText: _creatingAccount
                      ? s.pick('At least 6 characters', '6 أحرف على الأقل')
                      : null,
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
                      ? s.pick('Please wait...', 'يرجى الانتظار...')
                      : _creatingAccount
                      ? s.pick(
                          'Create account & verify email',
                          'إنشاء حساب وتأكيد البريد',
                        )
                      : s.pick('Sign in with email', 'تسجيل الدخول بالبريد'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: _authBusy
                    ? null
                    : () => setState(() => _creatingAccount = !_creatingAccount),
                child: Text(
                  _creatingAccount
                      ? s.pick(
                          'Already have an account? Sign in',
                          'لديك حساب بالفعل؟ سجّل الدخول',
                        )
                      : s.pick(
                          'New here? Create an account',
                          'مستخدم جديد؟ أنشئ حساباً',
                        ),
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
                label: Text(
                  s.pick('Continue with Google', 'المتابعة باستخدام Google'),
                ),
              ),
              const SizedBox(height: 22),
            ],

            // Sync Controls
            Text(
              s.pick('Library Sync', 'مزامنة المكتبة'),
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
                                  ? s.pick(
                                      'Last synced: ${sync.lastSyncedAt!.toLocal().toString().substring(0, 16)}',
                                      'آخر مزامنة: ${sync.lastSyncedAt!.toLocal().toString().substring(0, 16)}',
                                    )
                                  : s.pick(
                                      'Not synced yet',
                                      'لم تتم المزامنة بعد',
                                    ),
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
                        child: Text(
                          sync.isSyncing
                              ? s.pick('Syncing...', 'جارٍ المزامنة...')
                              : s.pick('Sync Now', 'مزامنة الآن'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: p.divider),
                  const SizedBox(height: 8),
                  Text(
                    s.pick('Cross-Device Sync Code', 'رمز المزامنة بين الأجهزة'),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.pick(
                      'Copy your encrypted snapshot key to restore liked Surahs & playlists on another phone or browser.',
                      'انسخ رمز النسخة المشفّرة لاستعادة السور المفضّلة والقوائم على هاتف أو متصفح آخر.',
                    ),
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
                                SnackBar(
                                  content: Text(
                                    s.pick(
                                      'Sync Code copied to clipboard!',
                                      'تم نسخ رمز المزامنة!',
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: Text(
                            s.pick('Copy Sync Code', 'نسخ رمز المزامنة'),
                          ),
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
                            hintText: s.pick(
                              'Paste NOORIFY-SYNC:... code',
                              'الصق رمز NOORIFY-SYNC:...',
                            ),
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
                        child: Text(s.pick('Restore', 'استعادة')),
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
                    s.pick(
                      'Custom Cloud Endpoint (Firebase / Supabase REST)',
                      'خادم سحابي مخصص (Firebase / Supabase REST)',
                    ),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  subtitle: Text(
                    sync.remoteEndpoint.isEmpty
                        ? s.pick(
                            'Optional remote URL for automatic cloud sync',
                            'رابط اختياري للمزامنة السحابية التلقائية',
                          )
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
                              labelText: s.pick(
                                'JSON PUT/GET Endpoint URL',
                                'رابط JSON PUT/GET',
                              ),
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
                              labelText: s.pick(
                                'Optional Bearer Token / API Key',
                                'رمز Bearer / مفتاح API اختياري',
                              ),
                              labelStyle: TextStyle(color: p.textSecondary),
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              s.pick(
                                'Auto-sync when signing in',
                                'مزامنة تلقائية عند تسجيل الدخول',
                              ),
                              style: TextStyle(color: p.textPrimary),
                            ),
                            value: _autoSync,
                            onChanged: (v) => setState(() => _autoSync = v),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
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
                                    SnackBar(
                                      content: Text(
                                        s.pick(
                                          'Cloud sync settings saved',
                                          'تم حفظ إعدادات المزامنة السحابية',
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Text(
                                s.pick('Save Endpoint', 'حفظ الرابط'),
                              ),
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
              s.pick('Privacy & Legal', 'الخصوصية والشؤون القانونية'),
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
                      s.pick('Privacy Policy', 'سياسة الخصوصية'),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.pick(
                        'Google Sign-In, AdMob & data handling disclosures',
                        'توضيحات تسجيل الدخول بـ Google والإعلانات وحماية البيانات',
                      ),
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
                      s.pick('Terms & Subscriptions', 'الشروط والاشتراكات'),
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.pick(
                        'Auto-renewal, cancellation & content policy',
                        'التجديد التلقائي والإلغاء وسياسة المحتوى',
                      ),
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
                        s.pick('Delete Account', 'حذف الحساب'),
                        style: TextStyle(
                          color: p.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        s.pick(
                          'Permanently delete your account & saved data',
                          'حذف حسابك وبياناتك المحفوظة نهائياً',
                        ),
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
    final s = AppStrings.read(context);
    final p = AppTheme.palette(context);
    var clearLocalData = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: p.surfaceElevated,
          title: Text(
            s.pick('Delete Sakinah Account?', 'حذف حساب سكينة؟'),
            style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.pick(
                  'This permanently deletes your Sakinah account profile and signs you out. Note: deleting your account does not cancel an active Google Play subscription — manage billing in Google Play Store.',
                  'سيؤدي هذا إلى حذف ملف حسابك في سكينة نهائياً وتسجيل خروجك. ملاحظة: حذف الحساب لا يلغي اشتراك Google Play النشط — يرجى إدارة الفوترة من متجر Google Play.',
                ),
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
                  s.pick(
                    'Also clear likes, playlists & history on this device',
                    'امسح أيضاً الإعجابات والقوائم وسجل الاستماع على هذا الجهاز',
                  ),
                  style: TextStyle(color: p.textPrimary, fontSize: 12.5),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                s.pick('Cancel', 'إلغاء'),
                style: TextStyle(color: p.textSecondary),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.pick('Delete Account', 'حذف الحساب')),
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
      _showMessage(
        sync.statusMessage ?? s.pick('Account deleted.', 'تم حذف الحساب.'),
      );
    }
  }

  Future<void> _submitEmailAuth(AuthSyncService sync) async {
    final s = AppStrings.read(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showMessage(
        s.pick(
          'Enter your email and password.',
          'أدخل بريدك الإلكتروني وكلمة المرور.',
        ),
      );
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
