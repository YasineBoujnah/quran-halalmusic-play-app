enum NotificationCategory {
  general,
  goal,
  medal,
  reminder,
  update,
  cloud;

  static NotificationCategory fromString(String? raw) {
    return NotificationCategory.values.firstWhere(
      (c) => c.name == raw,
      orElse: () => NotificationCategory.general,
    );
  }
}

/// An in-app notification stored locally in SQLite (`sakinah_notifications.db`).
/// When [isImportant] is true, it is also queued for cloud sync via `/api/app/sync`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    this.isImportant = false,
    this.isRead = false,
    this.source = 'local',
    this.synced = false,
  });

  final String id;
  final String title;
  final String body;
  final NotificationCategory category;
  final DateTime createdAt;
  final bool isImportant;
  final bool isRead;
  final String source;
  final bool synced;

  AppNotification copyWith({
    String? title,
    String? body,
    NotificationCategory? category,
    bool? isImportant,
    bool? isRead,
    String? source,
    bool? synced,
  }) {
    return AppNotification(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      createdAt: createdAt,
      isImportant: isImportant ?? this.isImportant,
      isRead: isRead ?? this.isRead,
      source: source ?? this.source,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'body': body,
    'category': category.name,
    'isImportant': isImportant,
    'isRead': isRead,
    'source': source,
    'synced': synced,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  Map<String, dynamic> toCloudJson() => {
    'id': id,
    'title': title,
    'body': body,
    'category': category.name,
    'isImportant': isImportant,
    'isRead': isRead,
    'source': source,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory AppNotification.fromMap(Map<dynamic, dynamic> map) {
    final rawCreated = map['createdAt'];
    DateTime created;
    if (rawCreated is int) {
      created = DateTime.fromMillisecondsSinceEpoch(rawCreated);
    } else if (rawCreated is num) {
      created = DateTime.fromMillisecondsSinceEpoch(rawCreated.toInt());
    } else if (rawCreated is String) {
      created = DateTime.tryParse(rawCreated)?.toLocal() ?? DateTime.now();
    } else {
      created = DateTime.now();
    }
    return AppNotification(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      body: (map['body'] ?? '').toString(),
      category: NotificationCategory.fromString(map['category']?.toString()),
      isImportant: map['isImportant'] == true || map['isImportant'] == 1,
      isRead: map['isRead'] == true || map['isRead'] == 1,
      source: (map['source'] ?? 'local').toString(),
      synced: map['synced'] == true || map['synced'] == 1,
      createdAt: created,
    );
  }
}
