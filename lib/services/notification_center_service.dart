import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/auth_config.dart';
import '../models/app_notification.dart';

/// Offline-first Notification Center backed by native Android SQLite
/// (`sakinah_notifications.db`) with SharedPreferences/memory fallback on
/// non-Android platforms & widget tests. Important notifications are synced
/// to Firebase Firestore via `/api/app/sync`.
class NotificationCenterService extends ChangeNotifier {
  NotificationCenterService({
    this.client,
    this.skipPrefsInit = false,
    this.skipPlatformChannel = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const _platformChannel = MethodChannel(
    'com.noorify.app.quran_app/platform',
  );
  static const _fallbackStorageKey = 'sakinah_notifications_fallback_v1';

  final http.Client? client;
  final bool skipPrefsInit;
  final bool skipPlatformChannel;
  final DateTime Function() _clock;

  SharedPreferences? _prefs;
  Future<void>? _initFuture;
  bool _initialized = false;
  bool _disposed = false;
  bool _syncing = false;
  bool _usingSqlite = false;
  DateTime? _lastCloudSyncAt;

  final List<AppNotification> _items = [];

  bool get initialized => _initialized;
  bool get isSyncing => _syncing;
  bool get usingSqlite => _usingSqlite;
  DateTime? get lastCloudSyncAt => _lastCloudSyncAt;

  List<AppNotification> get notifications => List.unmodifiable(_items);
  int get unreadCount => _items.where((n) => !n.isRead).length;
  int get importantCount => _items.where((n) => n.isImportant).length;
  List<AppNotification> get importantNotifications =>
      _items.where((n) => n.isImportant).toList(growable: false);

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  String _generateId() {
    final ts = _clock().microsecondsSinceEpoch;
    final rand = Random().nextInt(999999).toString().padLeft(6, '0');
    return 'notif_${ts}_$rand';
  }

  Future<void> init() {
    if (_initialized) return Future.value();
    return _initFuture ??= _performInit();
  }

  Future<void> _performInit() async {
    if (!skipPlatformChannel) {
      try {
        final rawRows = await _platformChannel.invokeMethod<List<dynamic>>(
          'notifList',
          {'limit': 200},
        );
        if (rawRows != null) {
          _usingSqlite = true;
          _items
            ..clear()
            ..addAll(
              rawRows
                  .whereType<Map>()
                  .map(AppNotification.fromMap),
            );
        }
      } catch (_) {
        _usingSqlite = false;
      }
    }

    if (!_usingSqlite && !skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        final raw = _prefs?.getString(_fallbackStorageKey);
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw) as List<dynamic>;
          _items
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map(AppNotification.fromMap),
            );
        }
      } catch (_) {}
    }

    _initialized = true;

    if (_items.isEmpty && !skipPrefsInit) {
      await sendNotification(
        dedupeId: 'welcome_sakinah_notif_v1',
        title: 'Welcome to Sakinah Notifications',
        body:
            'Your daily Quran goals, streak medals, and important updates are saved offline in SQLite. Important alerts sync to the cloud when signed in.',
        category: NotificationCategory.general,
        isImportant: true,
        source: 'system',
        showSystemBanner: false,
      );
    }

    _safeNotify();
  }

  Future<AppNotification> sendNotification({
    required String title,
    required String body,
    NotificationCategory category = NotificationCategory.general,
    bool isImportant = false,
    String source = 'local',
    bool showSystemBanner = true,
    String? dedupeId,
  }) async {
    if (!_initialized) {
      await init();
    }
    if (dedupeId != null && dedupeId.isNotEmpty) {
      final existingIdx = _items.indexWhere((n) => n.id == dedupeId);
      if (existingIdx != -1) {
        return _items[existingIdx];
      }
    }
    final item = AppNotification(
      id: (dedupeId != null && dedupeId.isNotEmpty) ? dedupeId : _generateId(),
      title: title.trim(),
      body: body.trim(),
      category: category,
      createdAt: _clock(),
      isImportant: isImportant,
      isRead: false,
      source: source,
      synced: false,
    );

    _items.insert(0, item);
    if (_items.length > 200) {
      _items.removeRange(200, _items.length);
    }
    _safeNotify();

    await _persistInsert(item, showSystemBanner: showSystemBanner);
    return item;
  }

  Future<void> markAsRead(String id, {bool isRead = true}) async {
    final idx = _items.indexWhere((n) => n.id == id);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(isRead: isRead);
    _safeNotify();

    if (_usingSqlite && !skipPlatformChannel) {
      try {
        await _platformChannel.invokeMethod<bool>('notifMarkRead', {
          'id': id,
          'isRead': isRead,
        });
      } catch (_) {}
    } else {
      await _persistFallbackList();
    }
  }

  Future<void> markAllRead() async {
    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (!changed) return;
    _safeNotify();

    if (_usingSqlite && !skipPlatformChannel) {
      try {
        await _platformChannel.invokeMethod<bool>('notifMarkAllRead');
      } catch (_) {}
    } else {
      await _persistFallbackList();
    }
  }

  Future<void> deleteNotification(String id) async {
    final before = _items.length;
    _items.removeWhere((n) => n.id == id);
    if (_items.length == before) return;
    _safeNotify();

    if (_usingSqlite && !skipPlatformChannel) {
      try {
        await _platformChannel.invokeMethod<bool>('notifDelete', {'id': id});
      } catch (_) {}
    } else {
      await _persistFallbackList();
    }
  }

  Future<void> clearAll() async {
    if (_items.isEmpty) return;
    _items.clear();
    _safeNotify();

    if (_usingSqlite && !skipPlatformChannel) {
      try {
        await _platformChannel.invokeMethod<bool>('notifClearAll');
      } catch (_) {}
    } else {
      await _persistFallbackList();
    }
  }

  /// Syncs important notifications to Firebase Firestore via `/api/app/sync`.
  Future<bool> syncImportantWithCloud({
    required String email,
    String? idToken,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty && (idToken == null || idToken.trim().isEmpty)) {
      return false;
    }
    if (_syncing || _disposed) return false;
    _syncing = true;
    _safeNotify();

    final httpClient = client ?? http.Client();
    try {
      final importantPayload = _items
          .where((n) => n.isImportant)
          .take(50)
          .map((n) => n.toCloudJson())
          .toList();
      final uri = Uri.parse('${AuthConfig.backendBaseUrl}/api/app/sync');
      final body = <String, dynamic>{
        if (idToken != null && idToken.trim().isNotEmpty)
          'idToken': idToken.trim(),
        if (cleanEmail.isNotEmpty) 'email': cleanEmail,
        'importantNotifications': importantPayload,
      };
      final resp = await httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final syncedIds = <String>[];
        for (var i = 0; i < _items.length; i++) {
          if (_items[i].isImportant && !_items[i].synced) {
            _items[i] = _items[i].copyWith(synced: true);
            syncedIds.add(_items[i].id);
          }
        }
        if (syncedIds.isNotEmpty && _usingSqlite && !skipPlatformChannel) {
          try {
            await _platformChannel.invokeMethod<bool>('notifMarkSynced', {
              'ids': syncedIds,
            });
          } catch (_) {}
        }

        final remoteList = decoded['importantNotifications'];
        if (remoteList is List) {
          final existingIds = _items.map((n) => n.id).toSet();
          for (final raw in remoteList) {
            if (raw is Map) {
              final incoming = AppNotification.fromMap({
                ...raw,
                'isImportant': true,
                'synced': true,
                'source': (raw['source'] ?? 'cloud').toString(),
              });
              if (incoming.id.isNotEmpty && !existingIds.contains(incoming.id)) {
                existingIds.add(incoming.id);
                _items.add(incoming);
                await _persistInsert(incoming, showSystemBanner: false);
              }
            }
          }
          _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }
        if (!_usingSqlite) {
          await _persistFallbackList();
        }
        _lastCloudSyncAt = _clock();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      if (client == null) httpClient.close();
      _syncing = false;
      _safeNotify();
    }
  }

  Future<void> _persistInsert(
    AppNotification item, {
    required bool showSystemBanner,
  }) async {
    if (_usingSqlite && !skipPlatformChannel) {
      try {
        await _platformChannel.invokeMethod<bool>('notifInsert', {
          ...item.toMap(),
          'showSystemBanner': showSystemBanner,
        });
        return;
      } catch (_) {}
    }
    await _persistFallbackList();
  }

  Future<void> _persistFallbackList() async {
    if (skipPrefsInit) return;
    try {
      await _prefs?.setString(
        _fallbackStorageKey,
        jsonEncode(_items.map((e) => e.toMap()).toList()),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
