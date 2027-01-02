import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/app_notification.dart';
import '../services/auth_sync_service.dart';
import '../services/notification_center_service.dart';
import '../services/settings_service.dart';
import '../widgets/glass_surface.dart';

enum _NotifFilter { all, unread, important }

/// Frosted-glass in-app Notifications Center backed by local SQLite storage
/// with cloud sync for important notifications.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  _NotifFilter _filter = _NotifFilter.all;

  Future<void> _syncCloud(
    BuildContext context,
    NotificationCenterService notifService,
    AuthSyncService auth,
  ) async {
    final s = AppStrings.of(context);
    final acc = auth.account;
    if (acc == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.pick(
              'Sign in with Google to sync important notifications to the cloud.',
              'سجّل الدخول بحساب Google لمزامنة الإشعارات المهمة سحابياً.',
            ),
          ),
        ),
      );
      return;
    }
    final ok = await notifService.syncImportantWithCloud(
      email: acc.email,
      idToken: auth.googleIdToken,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? s.pick(
                  'Important notifications synced to cloud.',
                  'تمت مزامنة الإشعارات المهمة مع السحابة.',
                )
              : s.pick(
                  'Could not sync right now. Saved safely in local SQLite.',
                  'تعذرت المزامنة الآن. الإشعارات محفوظة محلياً في SQLite.',
                ),
        ),
      ),
    );
  }

  Future<void> _openComposer(
    BuildContext context,
    NotificationCenterService notifService,
    AuthSyncService auth,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SendNotificationSheet(
        notifService: notifService,
        auth: auth,
      ),
    );
  }

  IconData _iconForCategory(NotificationCategory category) {
    return switch (category) {
      NotificationCategory.goal => Icons.flag_rounded,
      NotificationCategory.medal => Icons.emoji_events_rounded,
      NotificationCategory.reminder => Icons.notifications_active_rounded,
      NotificationCategory.update => Icons.system_update_rounded,
      NotificationCategory.cloud => Icons.cloud_done_rounded,
      NotificationCategory.general => Icons.campaign_rounded,
    };
  }

  Color _colorForCategory(NotificationCategory category, SakinahColors p) {
    return switch (category) {
      NotificationCategory.goal => p.emerald,
      NotificationCategory.medal => p.gold,
      NotificationCategory.reminder => const Color(0xFF38BDF8),
      NotificationCategory.update => const Color(0xFFA78BFA),
      NotificationCategory.cloud => p.emerald,
      NotificationCategory.general => p.goldSoft,
    };
  }

  String _formatTimeAgo(DateTime dt, AppStrings s) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return s.pick('Just now', 'الآن');
    if (diff.inMinutes < 60) {
      return s.pick('${diff.inMinutes}m ago', 'منذ ${diff.inMinutes} د');
    }
    if (diff.inHours < 24) {
      return s.pick('${diff.inHours}h ago', 'منذ ${diff.inHours} س');
    }
    return s.pick('${diff.inDays}d ago', 'منذ ${diff.inDays} ي');
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final notifService = context.watch<NotificationCenterService>();
    final auth = context.watch<AuthSyncService>();
    final glassEnabled = context.select<SettingsService, bool>(
      (st) => st.glassEnabled,
    );

    final filtered = notifService.notifications.where((n) {
      return switch (_filter) {
        _NotifFilter.all => true,
        _NotifFilter.unread => !n.isRead,
        _NotifFilter.important => n.isImportant,
      };
    }).toList();

    return Scaffold(
      backgroundColor: p.background,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('notif-send-fab'),
        backgroundColor: p.emerald,
        foregroundColor: p.onAccent,
        onPressed: () => _openComposer(context, notifService, auth),
        icon: const Icon(Icons.add_alert_rounded, size: 19),
        label: Text(
          s.pick('Send', 'إرسال'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: GlassBackdrop(
        enabled: glassEnabled,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.pick('Notifications', 'الإشعارات'),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            s.pick(
                              notifService.usingSqlite
                                  ? 'Saved in SQLite • Important synced to cloud'
                                  : 'Offline storage • Important synced to cloud',
                              notifService.usingSqlite
                                  ? 'محفوظ في SQLite • المهم متزامن سحابياً'
                                  : 'تخزين محلي • المهم متزامن سحابياً',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      key: const Key('notif-sync-cloud-btn'),
                      icon: notifService.isSyncing
                          ? Icons.cloud_sync_rounded
                          : Icons.cloud_upload_rounded,
                      onTap: () => _syncCloud(context, notifService, auth),
                    ),
                    const SizedBox(width: 6),
                    GlassIconButton(
                      key: const Key('notif-mark-all-btn'),
                      icon: Icons.done_all_rounded,
                      onTap: () => notifService.markAllRead(),
                    ),
                  ],
                ),
              ),

              // Filter chips
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                child: Row(
                  children: [
                    _TabChip(
                      label: s.pick(
                        'All (${notifService.notifications.length})',
                        'الكل (${notifService.notifications.length})',
                      ),
                      selected: _filter == _NotifFilter.all,
                      onTap: () => setState(() => _filter = _NotifFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _TabChip(
                      label: s.pick(
                        'Unread (${notifService.unreadCount})',
                        'غير مقروء (${notifService.unreadCount})',
                      ),
                      selected: _filter == _NotifFilter.unread,
                      onTap: () => setState(() => _filter = _NotifFilter.unread),
                    ),
                    const SizedBox(width: 8),
                    _TabChip(
                      label: s.pick(
                        'Important (${notifService.importantCount})',
                        'مهم (${notifService.importantCount})',
                      ),
                      selected: _filter == _NotifFilter.important,
                      onTap: () =>
                          setState(() => _filter = _NotifFilter.important),
                    ),
                  ],
                ),
              ),

              // List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.notifications_none_rounded,
                              size: 46,
                              color: p.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s.pick(
                                'No notifications here yet.',
                                'لا توجد إشعارات هنا بعد.',
                              ),
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        key: const Key('notif-list'),
                        padding: const EdgeInsets.fromLTRB(14, 2, 14, 90),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 9),
                        itemBuilder: (_, idx) {
                          final item = filtered[idx];
                          final catColor = _colorForCategory(item.category, p);
                          return Dismissible(
                            key: ValueKey(item.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 18),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.redAccent,
                              ),
                            ),
                            onDismissed: (_) =>
                                notifService.deleteNotification(item.id),
                            child: GlassCard(
                              blur: 0,
                              borderRadius: 18,
                              padding: const EdgeInsets.all(13),
                              onTap: () {
                                if (!item.isRead) {
                                  notifService.markAsRead(item.id);
                                }
                              },
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: catColor.withValues(
                                        alpha: p.isDark ? 0.20 : 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: catColor.withValues(alpha: 0.42),
                                      ),
                                    ),
                                    child: Icon(
                                      _iconForCategory(item.category),
                                      size: 19,
                                      color: catColor,
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: p.textPrimary,
                                                  fontSize: 13.5,
                                                  fontWeight: item.isRead
                                                      ? FontWeight.w600
                                                      : FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            if (!item.isRead)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                margin: const EdgeInsets.only(
                                                  left: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: p.emerald,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.body,
                                          style: TextStyle(
                                            color: p.textSecondary,
                                            fontSize: 12.2,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Text(
                                              _formatTimeAgo(item.createdAt, s),
                                              style: TextStyle(
                                                color: p.textMuted,
                                                fontSize: 10.5,
                                              ),
                                            ),
                                            if (item.isImportant) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: p.gold.withValues(
                                                    alpha: 0.16,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      item.synced
                                                          ? Icons
                                                                .cloud_done_rounded
                                                          : Icons
                                                                .priority_high_rounded,
                                                      size: 10,
                                                      color: p.gold,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    Text(
                                                      item.synced
                                                          ? s.pick(
                                                              'Cloud',
                                                              'سحابي',
                                                            )
                                                          : s.pick(
                                                              'Important',
                                                              'مهم',
                                                            ),
                                                      style: TextStyle(
                                                        color: p.gold,
                                                        fontSize: 9.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? p.emerald.withValues(alpha: p.isDark ? 0.24 : 0.16)
              : p.glassFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? p.emerald.withValues(alpha: 0.55)
                : p.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? p.emerald : p.textSecondary,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SendNotificationSheet extends StatefulWidget {
  const _SendNotificationSheet({
    required this.notifService,
    required this.auth,
  });

  final NotificationCenterService notifService;
  final AuthSyncService auth;

  @override
  State<_SendNotificationSheet> createState() => _SendNotificationSheetState();
}

class _SendNotificationSheetState extends State<_SendNotificationSheet> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _bodyCtrl = TextEditingController();
  NotificationCategory _category = NotificationCategory.reminder;
  bool _isImportant = true;
  bool _showBanner = true;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final s = AppStrings.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 14, 14, 14 + bottomInset),
      child: GlassCard(
        blur: 14,
        borderRadius: 24,
        padding: const EdgeInsets.all(18),
        child: Material(
          type: MaterialType.transparency,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.send_rounded, color: p.emerald, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.pick('Send Notification', 'إرسال إشعار'),
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: p.textMuted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('notif-compose-title'),
                  controller: _titleCtrl,
                  style: TextStyle(color: p.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    labelText: s.pick('Title', 'العنوان'),
                    labelStyle: TextStyle(color: p.textSecondary),
                    filled: true,
                    fillColor: p.surfaceElevated.withValues(alpha: 0.65),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.glassBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('notif-compose-body'),
                  controller: _bodyCtrl,
                  maxLines: 3,
                  style: TextStyle(color: p.textPrimary, fontSize: 13.5),
                  decoration: InputDecoration(
                    labelText: s.pick('Message', 'الرسالة'),
                    labelStyle: TextStyle(color: p.textSecondary),
                    filled: true,
                    fillColor: p.surfaceElevated.withValues(alpha: 0.65),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.glassBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final c in const [
                      NotificationCategory.reminder,
                      NotificationCategory.goal,
                      NotificationCategory.general,
                    ])
                      ChoiceChip(
                        label: Text(c.name.toUpperCase()),
                        selected: _category == c,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile.adaptive(
                  key: const Key('notif-compose-important'),
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: p.gold,
                  value: _isImportant,
                  onChanged: (v) => setState(() => _isImportant = v),
                  title: Text(
                    s.pick('Important (sync to cloud)', 'مهم (مزامنة سحابية)'),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: p.emerald,
                  value: _showBanner,
                  onChanged: (v) => setState(() => _showBanner = v),
                  title: Text(
                    s.pick('Show Android banner alert', 'إظهار إشعار النظام'),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('notif-compose-send-btn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.emerald,
                      foregroundColor: p.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      s.pick('Save & Send', 'حفظ وإرسال'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    onPressed: () async {
                      final title = _titleCtrl.text.trim();
                      final body = _bodyCtrl.text.trim();
                      if (title.isEmpty || body.isEmpty) return;
                      HapticFeedback.lightImpact();
                      await widget.notifService.sendNotification(
                        title: title,
                        body: body,
                        category: _category,
                        isImportant: _isImportant,
                        source: 'user',
                        showSystemBanner: _showBanner,
                      );
                      if (_isImportant && widget.auth.account != null) {
                        unawaited(
                          widget.notifService.syncImportantWithCloud(
                            email: widget.auth.account!.email,
                            idToken: widget.auth.googleIdToken,
                          ),
                        );
                      }
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

