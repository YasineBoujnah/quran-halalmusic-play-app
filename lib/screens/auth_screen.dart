import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/config/auth_config.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_sync_service.dart';
import 'legal_policy_screen.dart';

/// Clean, low-friction Sakinah Login & Create Account screen with Google Sign-In first.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.initialCreateAccount = false});

  final bool initialCreateAccount;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late bool _creatingAccount;
  bool _obscurePassword = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _creatingAccount = widget.initialCreateAccount;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail(AuthSyncService auth) async {
    final s = AppStrings.read(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showSnack(
        s.pick(
          'Enter your email and password.',
          'أدخل بريدك الإلكتروني وكلمة المرور.',
        ),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      if (_creatingAccount) {
        await auth.registerWithEmail(
          displayName: _nameController.text,
          email: email,
          password: password,
        );
      } else {
        await auth.signInWithEmail(email: email, password: password);
      }
      if (mounted && auth.isSignedIn) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) _showSnack(_cleanError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleGoogleTap(AuthSyncService auth) async {
    if (auth.googleOAuthConfigured) {
      setState(() => _busy = true);
      try {
        await auth.signInWithGoogle();
        if (mounted && auth.isSignedIn) {
          Navigator.of(context).pop(true);
        }
      } catch (error) {
        if (mounted) _showSnack(error.toString());
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    final clientIdCtrl = TextEditingController(
      text: auth.effectiveGoogleServerClientId,
    );

    final s = AppStrings.read(context);
    final sheetPalette = AppTheme.palette(context);
    final shouldConnect = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const _GoogleBadge(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.pick('Connect Google Sign-In', 'ربط تسجيل الدخول بجوجل'),
                    style: TextStyle(
                      color: sheetPalette.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _CopyInfoRow(
              label: s.pick('Android Package', 'حزمة أندرويد'),
              value: AuthConfig.androidPackageName,
              onCopy: () {
                Clipboard.setData(
                  const ClipboardData(text: AuthConfig.androidPackageName),
                );
                _showSnack(s.pick('Package copied', 'تم نسخ اسم الحزمة'));
              },
            ),
            const SizedBox(height: 8),
            _CopyInfoRow(
              label: s.pick('Debug SHA-1', 'بصمة SHA-1'),
              value: AuthConfig.androidDebugSha1,
              onCopy: () {
                Clipboard.setData(
                  const ClipboardData(text: AuthConfig.androidDebugSha1),
                );
                _showSnack(s.pick('SHA-1 copied', 'تم نسخ SHA-1'));
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: clientIdCtrl,
              style: TextStyle(color: sheetPalette.textPrimary),
              decoration: InputDecoration(
                labelText: s.pick(
                  'Google Web OAuth Client ID',
                  'معرّف عميل Google Web OAuth',
                ),
                hintText: '123456789-abc....apps.googleusercontent.com',
                labelStyle: TextStyle(color: sheetPalette.textSecondary),
                hintStyle: TextStyle(color: sheetPalette.textMuted),
                filled: true,
                fillColor: sheetPalette.surfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: sheetPalette.divider),
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                s.pick('Save & Continue', 'حفظ ومتابعة'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );

    final pastedId = clientIdCtrl.text.trim();
    clientIdCtrl.dispose();

    if (shouldConnect == true) {
      if (pastedId.isEmpty) {
        if (mounted) {
          _showSnack(
            s.pick(
              'Paste your Google Web OAuth Client ID first.',
              'الصق معرّف عميل Google Web OAuth أولاً.',
            ),
          );
        }
        return;
      }
      setState(() => _busy = true);
      try {
        await auth.setGoogleServerClientId(pastedId);
        await auth.signInWithGoogle();
        if (mounted && auth.isSignedIn) {
          Navigator.of(context).pop(true);
        }
      } catch (error) {
        if (mounted) _showSnack(error.toString());
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  String _cleanError(Object error) {
    final raw = error.toString().trim();
    const prefix = 'Bad state: ';
    return raw.startsWith(prefix) ? raw.substring(prefix.length) : raw;
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.palette(context);
    final auth = context.watch<AuthSyncService>();
    final iconCache = (80 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(120, 260);

    return Scaffold(
      backgroundColor: p.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: p.isDark
                ? [const Color(0xFF103025), p.background, p.background]
                : [const Color(0xFFD6ECE2), p.background, p.background],
            stops: const [0.0, 0.38, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 26,
                      color: p.textPrimary,
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: p.gold.withValues(alpha: 0.6),
                        width: 1.5,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.cover,
                        cacheWidth: iconCache,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.mosque_rounded,
                          color: p.emerald,
                          size: 38,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.pick('Welcome to Sakinah', 'مرحباً بك في سكينة'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.pick('Quran & Halal Audio', 'قرآن وصوتيات حلال'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 24),

                // Primary 1-tap Google Sign-In at the top
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    side: p.isDark
                        ? null
                        : BorderSide(color: p.divider, width: 1),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  onPressed: _busy ? null : () => _handleGoogleTap(auth),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _GoogleBadge(),
                      const SizedBox(width: 10),
                      Text(
                        s.pick('Continue with Google', 'المتابعة باستخدام Google'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: Divider(color: p.divider)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        s.pick('OR', 'أو'),
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: p.divider)),
                  ],
                ),
                const SizedBox(height: 18),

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
                        child: _AuthTabButton(
                          label: s.pick('Sign In', 'تسجيل الدخول'),
                          selected: !_creatingAccount,
                          onTap: () => setState(() => _creatingAccount = false),
                        ),
                      ),
                      Expanded(
                        child: _AuthTabButton(
                          label: s.pick('Create Account', 'إنشاء حساب'),
                          selected: _creatingAccount,
                          onTap: () => setState(() => _creatingAccount = true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (auth.pendingVerificationEmail != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: p.gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.pick(
                            'Verify ${auth.pendingVerificationEmail}',
                            'تحقّق من ${auth.pendingVerificationEmail}',
                          ),
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _busy ? null : auth.checkEmailVerification,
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
                ],

                if (_creatingAccount) ...[
                  TextField(
                    controller: _nameController,
                    style: TextStyle(color: p.textPrimary),
                    textCapitalization: TextCapitalization.words,
                    decoration: _inputStyle(
                      p,
                      label: s.pick('Name', 'الاسم'),
                      hint: s.pick('Your name', 'اسمك'),
                      icon: Icons.person_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: _emailController,
                  style: TextStyle(color: p.textPrimary),
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputStyle(
                    p,
                    label: s.pick('Email', 'البريد الإلكتروني'),
                    hint: 'you@example.com',
                    icon: Icons.email_outlined,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _passwordController,
                  style: TextStyle(color: p.textPrimary),
                  obscureText: _obscurePassword,
                  decoration: _inputStyle(
                    p,
                    label: s.pick('Password', 'كلمة المرور'),
                    hint: _creatingAccount
                        ? s.pick('Min 6 characters', '6 أحرف على الأقل')
                        : '••••••••',
                    icon: Icons.lock_outline_rounded,
                    suffix: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: p.textSecondary,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.emerald,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  onPressed: _busy ? null : () => _submitEmail(auth),
                  child: Text(
                    _busy
                        ? s.pick('Signing in...', 'جارٍ تسجيل الدخول...')
                        : _creatingAccount
                        ? s.pick('Create Account', 'إنشاء حساب')
                        : s.pick('Sign In', 'تسجيل الدخول'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    s.pick('Continue as Guest', 'المتابعة كضيف'),
                    style: TextStyle(color: p.textSecondary),
                  ),
                ),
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
                      child: Text(
                        s.pick('Privacy Policy', 'سياسة الخصوصية'),
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Text(
                      '•',
                      style: TextStyle(color: p.textMuted),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        AppTheme.smoothRoute<void>(
                          const LegalPolicyScreen(
                            initialSection: LegalSection.terms,
                          ),
                        ),
                      ),
                      child: Text(
                        s.pick('Terms & Billing', 'الشروط والفوترة'),
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputStyle(
    SakinahColors p, {
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: p.textSecondary),
      hintStyle: TextStyle(color: p.textMuted),
      prefixIcon: Icon(icon, color: p.textSecondary),
      suffixIcon: suffix,
      filled: true,
      fillColor: p.surfaceElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.emerald, width: 1.4),
      ),
    );
  }
}

class _AuthTabButton extends StatelessWidget {
  const _AuthTabButton({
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
        duration: AppTheme.fastMotion,
        curve: AppTheme.smoothCurve,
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

class _GoogleBadge extends StatelessWidget {
  const _GoogleBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: const Center(
        child: Text(
          'G',
          style: TextStyle(
            color: Color(0xFF4285F4),
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}

class _CopyInfoRow extends StatelessWidget {
  const _CopyInfoRow({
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
            tooltip: AppStrings.of(context).pick('Copy $label', 'نسخ $label'),
            onPressed: onCopy,
            icon: Icon(
              Icons.copy_rounded,
              size: 17,
              color: p.emerald,
            ),
          ),
        ],
      ),
    );
  }
}
