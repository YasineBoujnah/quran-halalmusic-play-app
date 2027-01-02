import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/auth_config.dart';
import '../models/audio_models.dart';
import 'storage_service.dart';

/// Manages optional user accounts, sync snapshots, and REST/code-based cloud sync.
class AuthSyncService extends ChangeNotifier {
  AuthSyncService({
    required this.storage,
    this.client,
    this.skipPrefsInit = false,
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  }) : _providedFirebaseAuth = firebaseAuth,
       _providedGoogleSignIn = googleSignIn;

  static const _accountKey = 'noorify_user_account_v1';
  static const _localUsersKey = 'noorify_local_users_v1';
  static const _googleClientIdKey = 'noorify_google_server_client_id_v1';
  static const _lastSyncKey = 'noorify_last_sync_iso_v1';
  static const _endpointKey = 'noorify_cloud_sync_endpoint_v1';
  static const _apiKeyStorageKey = 'noorify_cloud_sync_apikey_v1';
  static const _autoSyncKey = 'noorify_auto_sync_v1';
  static const _syncPrefix = 'NOORIFY-SYNC:';

  final StorageService storage;
  final http.Client? client;
  final bool skipPrefsInit;
  final FirebaseAuth? _providedFirebaseAuth;
  final GoogleSignIn? _providedGoogleSignIn;

  SharedPreferences? _prefs;
  FirebaseAuth? _firebaseAuth;
  GoogleSignIn? _googleSignIn;
  bool _googleInitialized = false;
  UserAccount? _account;
  DateTime? _lastSyncedAt;
  String _remoteEndpoint = '';
  String _remoteApiKey = '';
  String _runtimeGoogleClientId = '';
  bool _autoSync = true;
  bool _isSyncing = false;
  String? _statusMessage;
  bool _initialized = false;
  String? _pendingVerificationEmail;
  String? _googleIdToken;

  UserAccount? get account => _account;
  String? get googleIdToken => _googleIdToken;
  bool get isSignedIn => _account != null;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String get remoteEndpoint => _remoteEndpoint;
  String get remoteApiKey => _remoteApiKey;
  bool get autoSync => _autoSync;
  bool get isSyncing => _isSyncing;
  String? get statusMessage => _statusMessage;
  bool get initialized => _initialized;
  String? get pendingVerificationEmail => _pendingVerificationEmail;
  bool get usesFirebaseAuth => _firebaseConfigurationAvailable;
  String get effectiveGoogleServerClientId => _runtimeGoogleClientId.isNotEmpty
      ? _runtimeGoogleClientId
      : AuthConfig.googleServerClientId;
  bool get googleOAuthConfigured =>
      _providedGoogleSignIn != null ||
      effectiveGoogleServerClientId.isNotEmpty ||
      _firebaseConfigurationAvailable;

  Future<void> setGoogleServerClientId(String clientId) async {
    _runtimeGoogleClientId = clientId.trim();
    notifyListeners();
    await _prefs?.setString(_googleClientIdKey, _runtimeGoogleClientId);
  }

  Future<void> init() async {
    if (_initialized) return;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _loadPrefs();
      } catch (_) {}
    }
    if (_firebaseConfigurationAvailable) {
      try {
        await _activateExistingFirebaseUser();
      } on FirebaseException catch (error) {
        _statusMessage = 'Firebase sign-in is unavailable: ${error.message}';
      } catch (error) {
        _statusMessage = 'Firebase sign-in is unavailable: $error';
      }
    } else if (_account == null) {
      _statusMessage =
          'Local profile mode active. Add Firebase keys for live Google OAuth.';
    }
    if (skipPrefsInit) {
      _initialized = true;
      notifyListeners();
      return;
    }
    _initialized = true;
    notifyListeners();
    // Never invoke Android Credential Manager's attemptLightweightAuthentication()
    // automatically during cold launch — on devices with multiple Google accounts,
    // it displays the "Choose an account" bottom sheet on every app start.
    // Cached accounts loaded from SharedPreferences remain signed in locally, and
    // interactive sign-in runs only when the user taps "Continue with Google".
  }

  /// Attempts a non-interactive Google Sign-In restore when no local profile is loaded.
  /// Never throws or clears an existing cached account on offline/transient failures.
  Future<bool> tryRestoreGoogleSessionSilently() async {
    if (kIsWeb || _account != null) return _account != null;
    try {
      final googleSignIn = _providedGoogleSignIn ?? GoogleSignIn.instance;
      if (!_googleInitialized) {
        final clientId = AuthConfig.googleIosClientId;
        final serverClientId = effectiveGoogleServerClientId;
        if (_providedGoogleSignIn == null && serverClientId.isEmpty) {
          return false;
        }
        await googleSignIn.initialize(
          clientId: (clientId == null || clientId.isEmpty) ? null : clientId,
          serverClientId: serverClientId.isEmpty ? null : serverClientId,
        );
        _googleSignIn = googleSignIn;
        _googleInitialized = true;
      }
      final attempt = googleSignIn.attemptLightweightAuthentication();
      final googleUser = attempt == null ? null : await attempt;
      if (googleUser == null) return false;
      _googleIdToken = googleUser.authentication.idToken;
      final displayName = googleUser.displayName?.trim().isNotEmpty == true
          ? googleUser.displayName!.trim()
          : googleUser.email.split('@').first;
      await _activateLocalAccount(
        id: 'google-${googleUser.id}',
        displayName: displayName,
        email: googleUser.email,
        photoUrl: googleUser.photoUrl,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Returns the cached Google ID token without triggering any Android Credential
  /// Manager popup on startup. Pass `allowInteractivePrompt: true` only when the
  /// user explicitly triggers an action that requires a fresh token.
  Future<String?> refreshGoogleIdTokenSilently({
    bool allowInteractivePrompt = false,
  }) async {
    if (_googleIdToken != null && _googleIdToken!.isNotEmpty) {
      return _googleIdToken;
    }
    if (!allowInteractivePrompt || kIsWeb) return _googleIdToken;
    try {
      final googleSignIn = _providedGoogleSignIn ?? GoogleSignIn.instance;
      if (!_googleInitialized) {
        final clientId = AuthConfig.googleIosClientId;
        final serverClientId = effectiveGoogleServerClientId;
        if (_providedGoogleSignIn == null && serverClientId.isEmpty) {
          return null;
        }
        await googleSignIn.initialize(
          clientId: (clientId == null || clientId.isEmpty) ? null : clientId,
          serverClientId: serverClientId.isEmpty ? null : serverClientId,
        );
        _googleSignIn = googleSignIn;
        _googleInitialized = true;
      }
      final attempt = googleSignIn.attemptLightweightAuthentication();
      final googleUser = attempt == null ? null : await attempt;
      final token = googleUser?.authentication.idToken;
      if (token != null && token.isNotEmpty) {
        _googleIdToken = token;
      }
      return _googleIdToken;
    } catch (_) {
      return null;
    }
  }

  bool get _firebaseConfigurationAvailable =>
      _providedFirebaseAuth != null ||
      Firebase.apps.isNotEmpty ||
      (const String.fromEnvironment('FIREBASE_API_KEY').isNotEmpty &&
          const String.fromEnvironment('FIREBASE_PROJECT_ID').isNotEmpty &&
          const String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID')
              .isNotEmpty &&
          _firebaseAppId.isNotEmpty);

  String get _firebaseAppId {
    if (kIsWeb) return const String.fromEnvironment('FIREBASE_WEB_APP_ID');
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => const String.fromEnvironment(
        'FIREBASE_ANDROID_APP_ID',
      ),
      TargetPlatform.iOS => const String.fromEnvironment('FIREBASE_IOS_APP_ID'),
      _ => '',
    };
  }

  Future<FirebaseAuth> _auth() async {
    if (_firebaseAuth != null) return _firebaseAuth!;
    if (_providedFirebaseAuth != null) {
      _firebaseAuth = _providedFirebaseAuth;
      return _firebaseAuth!;
    }

    final app = Firebase.apps.isNotEmpty
        ? Firebase.app()
        : await Firebase.initializeApp(
            options: FirebaseOptions(
              apiKey: const String.fromEnvironment('FIREBASE_API_KEY'),
              appId: _firebaseAppId,
              messagingSenderId: const String.fromEnvironment(
                'FIREBASE_MESSAGING_SENDER_ID',
              ),
              projectId: const String.fromEnvironment('FIREBASE_PROJECT_ID'),
              authDomain: const String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
              storageBucket: const String.fromEnvironment(
                'FIREBASE_STORAGE_BUCKET',
              ),
            ),
          );
    _firebaseAuth = FirebaseAuth.instanceFor(app: app);
    return _firebaseAuth!;
  }

  Future<void> _activateExistingFirebaseUser() async {
    final auth = await _auth();
    final user = auth.currentUser;
    if (user == null) return;
    await user.reload();
    final refreshedUser = auth.currentUser;
    if (refreshedUser == null) return;
    if (refreshedUser.emailVerified || _isGoogleUser(refreshedUser)) {
      await _acceptUser(refreshedUser);
    } else {
      _pendingVerificationEmail = refreshedUser.email;
      _statusMessage =
          'Verify your email using the link we sent, then return here.';
    }
  }

  bool _isGoogleUser(User user) =>
      user.providerData.any((provider) => provider.providerId == 'google.com');

  Future<void> _acceptUser(User user) async {
    final email = user.email;
    if (email == null || email.isEmpty) {
      throw StateError('The authenticated account did not provide an email.');
    }
    final name = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : email.split('@').first;
    _account = UserAccount(
      id: user.uid,
      displayName: name,
      email: email,
      createdAtIso:
          user.metadata.creationTime?.toUtc().toIso8601String() ??
          DateTime.now().toUtc().toIso8601String(),
      photoUrl: user.photoURL,
    );
    _pendingVerificationEmail = null;
    _statusMessage = 'Signed in as $name';
    await _prefs?.setString(_accountKey, jsonEncode(_account!.toJson()));
    notifyListeners();
    if (_autoSync) await syncNow();
  }

  Future<void> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@')) {
      throw StateError('Please enter a valid email address.');
    }
    if (password.length < 6) {
      throw StateError('Password must be at least 6 characters.');
    }

    if (!_firebaseConfigurationAvailable) {
      final users = _readLocalUsers();
      final name = displayName.trim().isEmpty
          ? cleanEmail.split('@').first
          : displayName.trim();
      users[cleanEmail] = {'name': name, 'password': password};
      await _prefs?.setString(_localUsersKey, jsonEncode(users));
      await _activateLocalAccount(displayName: name, email: cleanEmail);
      return;
    }

    final auth = await _auth();
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase did not return a newly created account.');
    }
    final name = displayName.trim();
    if (name.isNotEmpty) await user.updateDisplayName(name);
    await user.sendEmailVerification();
    _account = null;
    _pendingVerificationEmail = user.email;
    _statusMessage = 'Verification link sent. Open it from your email, then tap Verify below.';
    await _prefs?.remove(_accountKey);
    notifyListeners();
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@') || password.isEmpty) {
      throw StateError('Enter a valid email and password.');
    }

    if (!_firebaseConfigurationAvailable) {
      final users = _readLocalUsers();
      final record = users[cleanEmail];
      if (record == null || record['password'] != password) {
        throw StateError(
          'No matching local account found. Switch to Create Account or try Google Sign-In.',
        );
      }
      final name = (record['name'] as String?) ?? cleanEmail.split('@').first;
      await _activateLocalAccount(displayName: name, email: cleanEmail);
      return;
    }

    final auth = await _auth();
    final credential = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase did not return the signed-in account.');
    }
    await user.reload();
    final refreshedUser = auth.currentUser;
    if (refreshedUser == null) {
      throw StateError('Could not reload the signed-in account.');
    }
    if (!refreshedUser.emailVerified) {
      await refreshedUser.sendEmailVerification();
      _account = null;
      _pendingVerificationEmail = refreshedUser.email;
      _statusMessage =
          'This email is not verified yet. We sent another verification link.';
      notifyListeners();
      return;
    }
    await _acceptUser(refreshedUser);
  }

  /// Signs in locally when Firebase Google OAuth client IDs are not configured yet.
  Future<void> signInWithGoogleAccount({
    required String displayName,
    required String email,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@')) {
      throw StateError('Enter a valid Gmail / Google email address.');
    }
    final cleanName = displayName.trim().isEmpty
        ? cleanEmail.split('@').first
        : displayName.trim();
    await _activateLocalAccount(displayName: cleanName, email: cleanEmail);
  }

  Map<String, Map<String, dynamic>> _readLocalUsers() {
    final raw = _prefs?.getString(_localUsersKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _activateLocalAccount({
    required String displayName,
    required String email,
    String? id,
    String? photoUrl,
  }) async {
    _account = UserAccount(
      id: id ?? 'local-${email.hashCode.abs()}',
      displayName: displayName,
      email: email,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
      photoUrl: photoUrl,
    );
    _pendingVerificationEmail = null;
    _statusMessage = 'Signed in as $displayName';
    await _prefs?.setString(_accountKey, jsonEncode(_account!.toJson()));
    notifyListeners();
    if (_autoSync) await syncNow();
  }

  Future<void> checkEmailVerification() async {
    final auth = await _auth();
    final user = auth.currentUser;
    if (user == null) {
      throw StateError('Sign in again before checking email verification.');
    }
    await user.reload();
    final refreshedUser = auth.currentUser;
    if (refreshedUser == null || !refreshedUser.emailVerified) {
      _statusMessage = 'Email is not verified yet. Check your inbox and spam.';
      notifyListeners();
      return;
    }
    await _acceptUser(refreshedUser);
  }

  Future<void> signInWithGoogle() async {
    if (kIsWeb && _firebaseConfigurationAvailable) {
      final auth = await _auth();
      final result = await auth.signInWithPopup(GoogleAuthProvider());
      final user = result.user;
      if (user == null) {
        throw StateError('Google sign-in did not return a Firebase account.');
      }
      await _acceptUser(user);
      return;
    }

    final googleSignIn = _providedGoogleSignIn ?? GoogleSignIn.instance;
    if (!_googleInitialized) {
      final clientId = kIsWeb
          ? effectiveGoogleServerClientId
          : AuthConfig.googleIosClientId;
      final serverClientId = effectiveGoogleServerClientId;
      if (_providedGoogleSignIn == null && serverClientId.isEmpty) {
        throw StateError(
          'Google OAuth Web Client ID is required to open Google Sign-In.',
        );
      }
      await googleSignIn.initialize(
        clientId: (clientId == null || clientId.isEmpty) ? null : clientId,
        serverClientId: serverClientId.isEmpty ? null : serverClientId,
      );
      _googleSignIn = googleSignIn;
      _googleInitialized = true;
    }

    GoogleSignInAccount googleUser;
    try {
      googleUser = await googleSignIn.authenticate();
    } on GoogleSignInException catch (error) {
      final desc = error.description ?? '';
      if (desc.contains('reauth failed') || desc.contains('[16]')) {
        // Clear stale Android Credential Manager cache and retry once.
        try {
          await googleSignIn.signOut();
        } catch (_) {}
        try {
          googleUser = await googleSignIn.authenticate();
        } on GoogleSignInException catch (retryError) {
          throw StateError(_friendlyGoogleError(retryError));
        }
      } else {
        throw StateError(_friendlyGoogleError(error));
      }
    }
    _googleIdToken = googleUser.authentication.idToken;

    if (_firebaseConfigurationAvailable) {
      final auth = await _auth();
      final credential = GoogleAuthProvider.credential(
        idToken: googleUser.authentication.idToken,
      );
      final result = await auth.signInWithCredential(credential);
      final user = result.user;
      if (user == null || !_isGoogleUser(user)) {
        throw StateError('Google sign-in did not return a verified account.');
      }
      await _acceptUser(user);
      return;
    }

    final displayName = googleUser.displayName?.trim().isNotEmpty == true
        ? googleUser.displayName!.trim()
        : googleUser.email.split('@').first;

    await _activateLocalAccount(
      id: 'google-${googleUser.id}',
      displayName: displayName,
      email: googleUser.email,
      photoUrl: googleUser.photoUrl,
    );
  }

  String _friendlyGoogleError(GoogleSignInException error) {
    final desc = (error.description ?? '').trim();
    if (desc.contains('reauth failed') || desc.contains('[16]')) {
      return 'Google Sign-In could not verify this device or app signature yet. Please try again in a minute or sign in with Email.';
    }
    if (error.code == GoogleSignInExceptionCode.canceled) {
      return 'Google Sign-In was canceled.';
    }
    return desc.isNotEmpty
        ? 'Google Sign-In failed: $desc'
        : 'Google Sign-In failed (${error.code.name}).';
  }

  void _loadPrefs() {
    final prefs = _prefs;
    if (prefs == null) return;

    final rawAccount = prefs.getString(_accountKey);
    if (rawAccount != null && rawAccount.isNotEmpty) {
      try {
        _account = UserAccount.fromJson(
          jsonDecode(rawAccount) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    final syncIso = prefs.getString(_lastSyncKey);
    if (syncIso != null && syncIso.isNotEmpty) {
      _lastSyncedAt = DateTime.tryParse(syncIso);
    }

    _remoteEndpoint = prefs.getString(_endpointKey) ?? '';
    _remoteApiKey = prefs.getString(_apiKeyStorageKey) ?? '';
    _runtimeGoogleClientId = prefs.getString(_googleClientIdKey) ?? '';
    _autoSync = prefs.getBool(_autoSyncKey) ?? true;
  }

  Future<void> signOut() async {
    if (_firebaseAuth != null) {
      await _firebaseAuth!.signOut();
    }
    if (_googleInitialized) {
      await _googleSignIn?.signOut();
    }
    _account = null;
    _googleIdToken = null;
    _pendingVerificationEmail = null;
    _statusMessage = 'Signed out — continuing in Guest mode';
    notifyListeners();
    await _prefs?.remove(_accountKey);
  }

  /// Permanently deletes the current Noorify account locally and (when connected)
  /// removes the Firebase Authentication account as required by Google Play policy.
  Future<void> deleteAccount({bool clearLocalLibrary = true}) async {
    final currentEmail = _account?.email.trim().toLowerCase();

    if (_firebaseConfigurationAvailable) {
      final auth = await _auth();
      final firebaseUser = auth.currentUser;
      if (firebaseUser != null) {
        try {
          await firebaseUser.delete();
        } on FirebaseAuthException catch (error) {
          if (error.code == 'requires-recent-login') {
            throw StateError(
              'Please sign out and sign in again to confirm permanent account deletion.',
            );
          }
          rethrow;
        }
      }
    }

    if (_googleInitialized) {
      try {
        await _googleSignIn?.signOut();
      } catch (_) {}
    }

    if (currentEmail != null && currentEmail.isNotEmpty) {
      final users = _readLocalUsers();
      if (users.remove(currentEmail) != null) {
        await _prefs?.setString(_localUsersKey, jsonEncode(users));
      }
    }

    _account = null;
    _googleIdToken = null;
    _pendingVerificationEmail = null;
    _lastSyncedAt = null;
    _remoteEndpoint = '';
    _remoteApiKey = '';
    await _prefs?.remove(_accountKey);
    await _prefs?.remove(_lastSyncKey);
    await _prefs?.remove(_endpointKey);
    await _prefs?.remove(_apiKeyStorageKey);

    if (clearLocalLibrary) {
      await storage.clearAllUserData();
    }

    _statusMessage = 'Account permanently deleted.';
    notifyListeners();
  }

  Future<void> configureEndpoint({
    required String endpointUrl,
    required String apiKey,
    required bool autoSync,
  }) async {
    _remoteEndpoint = endpointUrl.trim();
    _remoteApiKey = apiKey.trim();
    _autoSync = autoSync;
    notifyListeners();

    await _prefs?.setString(_endpointKey, _remoteEndpoint);
    await _prefs?.setString(_apiKeyStorageKey, _remoteApiKey);
    await _prefs?.setBool(_autoSyncKey, _autoSync);
  }

  /// Builds a portable sync snapshot containing likes, playlists, and recents.
  Map<String, dynamic> buildSnapshot() {
    return {
      'version': 1,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'account': _account?.toJson(),
      'likedIds': storage.likedIds,
      'customPlaylists': storage.customPlaylists
          .map((p) => p.toJson())
          .toList(),
      'recentTracks': storage.recentTracks.map((t) => t.toJson()).toList(),
      'completedTrackIds': storage.completedTrackIds,
      'playbackCheckpoint': storage.playbackCheckpoint?.toJson(),
    };
  }

  /// Encodes current library state into a cross-device sync code.
  String exportSyncCode() {
    final jsonBytes = utf8.encode(jsonEncode(buildSnapshot()));
    return '$_syncPrefix${base64Url.encode(jsonBytes)}';
  }

  /// Imports and merges liked tracks, custom playlists, and recents from a sync code.
  Future<bool> importSyncCode(String rawCode) async {
    try {
      final cleaned = rawCode.trim().startsWith(_syncPrefix)
          ? rawCode.trim().substring(_syncPrefix.length)
          : rawCode.trim();
      final decoded = utf8.decode(base64Url.decode(cleaned));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      await _applySnapshot(map);
      _lastSyncedAt = DateTime.now();
      _statusMessage = 'Library restored and merged from sync code';
      await _prefs?.setString(
        _lastSyncKey,
        _lastSyncedAt!.toUtc().toIso8601String(),
      );
      notifyListeners();
      return true;
    } catch (_) {
      _statusMessage = 'Invalid sync code format';
      notifyListeners();
      return false;
    }
  }

  /// Synchronizes snapshot to a configured REST endpoint or records local checkpoint.
  Future<void> syncNow() async {
    if (_isSyncing) return;
    _isSyncing = true;
    _statusMessage = null;
    notifyListeners();

    try {
      if (_remoteEndpoint.isNotEmpty) {
        final httpClient = client ?? http.Client();
        try {
          final headers = <String, String>{
            'Content-Type': 'application/json',
            if (_remoteApiKey.isNotEmpty)
              'Authorization': 'Bearer $_remoteApiKey',
          };
          final uri = Uri.parse(_remoteEndpoint);
          final putResp = await httpClient
              .put(uri, headers: headers, body: jsonEncode(buildSnapshot()))
              .timeout(const Duration(seconds: 10));
          if (putResp.statusCode >= 200 && putResp.statusCode < 300) {
            _statusMessage = 'Synced to cloud endpoint';
          } else {
            _statusMessage =
                'Cloud returned HTTP ${putResp.statusCode}; local snapshot saved';
          }
        } finally {
          if (client == null) httpClient.close();
        }
      } else {
        _statusMessage = _account != null
            ? 'Profile backup updated on this device'
            : 'Local snapshot saved (add cloud URL or use Sync Code)';
      }

      _lastSyncedAt = DateTime.now();
      await _prefs?.setString(
        _lastSyncKey,
        _lastSyncedAt!.toUtc().toIso8601String(),
      );
    } catch (_) {
      _statusMessage = 'Offline — changes kept safely on device';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _applySnapshot(Map<String, dynamic> map) async {
    final liked =
        (map['likedIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final playlistsRaw = (map['customPlaylists'] as List<dynamic>?) ?? const [];
    final playlists = playlistsRaw
        .map((e) => UserCustomPlaylist.fromJson(e as Map<String, dynamic>))
        .toList();
    final recentsRaw = (map['recentTracks'] as List<dynamic>?) ?? const [];
    final recents = recentsRaw
        .map((e) => AudioTrack.fromJson(e as Map<String, dynamic>))
        .toList();
    final completed =
        (map['completedTrackIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final checkpointRaw = map['playbackCheckpoint'] as Map<String, dynamic>?;

    await storage.mergeRemoteSnapshot(
      likedIds: liked,
      customPlaylists: playlists,
      recentTracks: recents,
      completedTrackIds: completed,
      playbackCheckpoint: checkpointRaw == null
          ? null
          : PlaybackCheckpoint.fromJson(checkpointRaw),
    );
  }
}
