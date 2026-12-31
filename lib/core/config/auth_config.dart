import 'package:flutter/foundation.dart';

/// Centralized Google OAuth configuration for real Google Sign-In.
///
/// Android Package: `com.noorify.app.quran_app`
/// Debug SHA-1: `E8:F0:CD:50:76:26:49:21:6E:40:A9:1C:51:D2:01:DD:9E:7B:7F:43`
/// Debug SHA-256: `EB:D6:9D:BC:F9:10:B7:19:CF:E8:98:A5:8F:CE:15:E6:D0:B9:16:C0:66:95:1A:25:D2:4C:61:FA:62:FD:0C:BC`
class AuthConfig {
  AuthConfig._();

  static const String androidPackageName = 'com.noorify.app.quran_app';
  static const String androidDebugSha1 =
      'E8:F0:CD:50:76:26:49:21:6E:40:A9:1C:51:D2:01:DD:9E:7B:7F:43';
  static const String androidDebugSha256 =
      'EB:D6:9D:BC:F9:10:B7:19:CF:E8:98:A5:8F:CE:15:E6:D0:B9:16:C0:66:95:1A:25:D2:4C:61:FA:62:FD:0C:BC';

  static const String androidOAuthClientId =
      '860191789962-73810garclj2qa74j8mjps7a8pb1tubp.apps.googleusercontent.com';

  /// Google Cloud Web OAuth Client ID (`...apps.googleusercontent.com`) used as
  /// `serverClientId` for Android Credential Manager, or override with
  /// `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
  static const String _defaultGoogleServerClientId =
      '860191789962-7r880uhuk3ub40loner1rdd3dornjpr2.apps.googleusercontent.com';
  static const String _defaultGoogleIosClientId = '';

  static String get googleServerClientId => const String.fromEnvironment(
        'GOOGLE_SERVER_CLIENT_ID',
        defaultValue: _defaultGoogleServerClientId,
      );

  /// Sakinah backend API base URL (hosts `/api/app/sync` for Firebase Auth
  /// account sync and real server-verified Sakinah Plus entitlements).
  static String get backendBaseUrl => const String.fromEnvironment(
        'SAKINAH_API_BASE_URL',
        defaultValue: 'https://sakinah-admin-beige.vercel.app',
      );

  static String? get googleIosClientId {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return null;
    const id = String.fromEnvironment(
      'GOOGLE_IOS_CLIENT_ID',
      defaultValue: _defaultGoogleIosClientId,
    );
    return id.isEmpty ? null : id;
  }
}
