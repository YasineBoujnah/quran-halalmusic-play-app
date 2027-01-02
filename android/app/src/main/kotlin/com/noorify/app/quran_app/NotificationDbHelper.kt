package com.noorify.app.quran_app

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Local SQLite database storing Sakinah in-app notifications offline.
 * Important notifications are marked and synced to the cloud via `/api/app/sync`.
 */
class NotificationDbHelper private constructor(context: Context) :
    SQLiteOpenHelper(context.applicationContext, DB_NAME, null, DB_VERSION) {

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_NAME (
                id TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                body TEXT NOT NULL,
                category TEXT NOT NULL,
                is_important INTEGER NOT NULL DEFAULT 0,
                is_read INTEGER NOT NULL DEFAULT 0,
                source TEXT NOT NULL DEFAULT 'local',
                synced INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS idx_notifications_created ON $TABLE_NAME(created_at DESC)"
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS idx_notifications_important ON $TABLE_NAME(is_important)"
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        if (oldVersion < DB_VERSION) {
            onCreate(db)
        }
    }

    fun upsertNotification(map: Map<String, Any?>): Boolean {
        return try {
            val values = ContentValues().apply {
                put("id", (map["id"] as? String).orEmpty())
                put("title", (map["title"] as? String).orEmpty())
                put("body", (map["body"] as? String).orEmpty())
                put("category", (map["category"] as? String) ?: "general")
                put("is_important", if ((map["isImportant"] as? Boolean) == true) 1 else 0)
                put("is_read", if ((map["isRead"] as? Boolean) == true) 1 else 0)
                put("source", (map["source"] as? String) ?: "local")
                put("synced", if ((map["synced"] as? Boolean) == true) 1 else 0)
                put(
                    "created_at",
                    ((map["createdAt"] as? Number)?.toLong()) ?: System.currentTimeMillis()
                )
            }
            val rowId = writableDatabase.insertWithOnConflict(
                TABLE_NAME,
                null,
                values,
                SQLiteDatabase.CONFLICT_REPLACE
            )
            rowId != -1L
        } catch (_: Exception) {
            false
        }
    }

    fun listNotifications(limit: Int = 200): List<Map<String, Any?>> {
        val result = mutableListOf<Map<String, Any?>>()
        try {
            readableDatabase.rawQuery(
                """
                SELECT id, title, body, category, is_important, is_read, source, synced, created_at
                FROM $TABLE_NAME
                ORDER BY created_at DESC
                LIMIT ?
                """.trimIndent(),
                arrayOf(limit.coerceIn(1, 500).toString())
            ).use { cursor ->
                while (cursor.moveToNext()) {
                    result.add(
                        mapOf(
                            "id" to cursor.getString(0),
                            "title" to cursor.getString(1),
                            "body" to cursor.getString(2),
                            "category" to cursor.getString(3),
                            "isImportant" to (cursor.getInt(4) == 1),
                            "isRead" to (cursor.getInt(5) == 1),
                            "source" to cursor.getString(6),
                            "synced" to (cursor.getInt(7) == 1),
                            "createdAt" to cursor.getLong(8)
                        )
                    )
                }
            }
        } catch (_: Exception) {
            // Return whatever rows were safely read.
        }
        return result
    }

    fun markRead(id: String, isRead: Boolean = true): Boolean {
        return try {
            val values = ContentValues().apply {
                put("is_read", if (isRead) 1 else 0)
            }
            writableDatabase.update(TABLE_NAME, values, "id = ?", arrayOf(id)) > 0
        } catch (_: Exception) {
            false
        }
    }

    fun markAllRead(): Boolean {
        return try {
            val values = ContentValues().apply { put("is_read", 1) }
            writableDatabase.update(TABLE_NAME, values, "is_read = 0", null)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun markSynced(ids: List<String>): Boolean {
        if (ids.isEmpty()) return true
        return try {
            val values = ContentValues().apply { put("synced", 1) }
            val db = writableDatabase
            db.beginTransaction()
            try {
                for (id in ids) {
                    db.update(TABLE_NAME, values, "id = ?", arrayOf(id))
                }
                db.setTransactionSuccessful()
            } finally {
                db.endTransaction()
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    fun deleteById(id: String): Boolean {
        return try {
            writableDatabase.delete(TABLE_NAME, "id = ?", arrayOf(id)) > 0
        } catch (_: Exception) {
            false
        }
    }

    fun clearAll(): Boolean {
        return try {
            writableDatabase.delete(TABLE_NAME, null, null)
            true
        } catch (_: Exception) {
            false
        }
    }

    companion object {
        private const val DB_NAME = "sakinah_notifications.db"
        private const val DB_VERSION = 1
        private const val TABLE_NAME = "notifications"
        const val CHANNEL_ID = "sakinah_general_notifications"

        @Volatile
        private var instance: NotificationDbHelper? = null

        fun getInstance(context: Context): NotificationDbHelper {
            return instance ?: synchronized(this) {
                instance ?: NotificationDbHelper(context.applicationContext).also {
                    instance = it
                }
            }
        }

        fun showSystemNotification(
            context: Context,
            id: String,
            title: String,
            body: String,
            isImportant: Boolean
        ) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                    ContextCompat.checkSelfPermission(
                        context,
                        Manifest.permission.POST_NOTIFICATIONS
                    ) != PackageManager.PERMISSION_GRANTED
                ) {
                    return
                }

                val manager =
                    context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val channel = NotificationChannel(
                        CHANNEL_ID,
                        "Sakinah Reminders & Updates",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "Daily Quran goals, streak medals, and app updates."
                    }
                    manager.createNotificationChannel(channel)
                }

                val launchIntent = context.packageManager
                    .getLaunchIntentForPackage(context.packageName)
                    ?.apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                        putExtra(SakinahPrayerWidgetProvider.EXTRA_SAKINAH_ACTION, "open_notifications")
                    }
                val pendingIntent = launchIntent?.let {
                    PendingIntent.getActivity(
                        context,
                        id.hashCode(),
                        it,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                }

                val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                    .setSmallIcon(R.mipmap.ic_launcher)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                    .setAutoCancel(true)
                    .setPriority(
                        if (isImportant) NotificationCompat.PRIORITY_HIGH
                        else NotificationCompat.PRIORITY_DEFAULT
                    )
                    .setContentIntent(pendingIntent)
                    .build()

                manager.notify(id.hashCode(), notification)
            } catch (_: Exception) {
                // Ignore if notification permission is not granted yet.
            }
        }
    }
}
