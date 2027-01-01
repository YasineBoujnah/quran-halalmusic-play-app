package com.noorify.app.quran_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

object AdhanPlayer {
    const val CHANNEL_ID = "sakinah_adhan_channel"
    const val ACTION_STOP = "com.noorify.app.quran_app.STOP_ADHAN"
    const val ACTION_FIRE = "com.noorify.app.quran_app.FIRE_ADHAN"
    const val PREFS_NAME = "sakinah_adhan_prefs"
    const val KEY_ALARMS = "scheduled_alarms_json"
    private const val ADHAN_URL = "https://www.islamcan.com/audio/adhan/azan1.mp3"
    private const val ADHAN_FILE = "adhan_makkah.mp3"

    @Volatile
    private var mediaPlayer: MediaPlayer? = null

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val existing = manager.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Salat & Adhan Alerts",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Prayer time reminders and Adhan notifications"
                    enableVibration(true)
                    setSound(null, null)
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    fun showNotificationAndPlay(
        context: Context,
        notificationId: Int,
        title: String,
        body: String,
        playAdhan: Boolean,
        isPreAlert: Boolean
    ) {
        ensureChannel(context)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPending = PendingIntent.getActivity(
            context,
            notificationId,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(context, AdhanAlarmReceiver::class.java).apply {
            action = ACTION_STOP
            putExtra("notificationId", notificationId)
        }
        val stopPending = PendingIntent.getBroadcast(
            context,
            notificationId + 500,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setAutoCancel(true)
            .setContentIntent(openPending)
            .addAction(0, "Stop Adhan", stopPending)

        manager.notify(notificationId, builder.build())

        if (!playAdhan) {
            playSystemTone(context, isPreAlert = true)
            return
        }

        if (isPreAlert) {
            playSystemTone(context, isPreAlert = true)
        } else {
            playAdhanAudio(context)
        }
    }

    fun playAdhanAudio(context: Context) {
        stop()
        val appContext = context.applicationContext
        Thread {
            val cachedFile = File(appContext.filesDir, ADHAN_FILE)
            try {
                if (!cachedFile.exists() || cachedFile.length() < 8_000L) {
                    downloadAdhan(cachedFile)
                }
                val uri = if (cachedFile.exists() && cachedFile.length() >= 8_000L) {
                    Uri.fromFile(cachedFile)
                } else {
                    defaultRingtoneUri(isPreAlert = false)
                }
                val player = MediaPlayer().apply {
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                            .build()
                    )
                    setWakeMode(appContext, PowerManager.PARTIAL_WAKE_LOCK)
                    setDataSource(appContext, uri)
                    setOnCompletionListener { mp ->
                        mp.release()
                        if (mediaPlayer === mp) mediaPlayer = null
                    }
                    setOnErrorListener { mp, _, _ ->
                        mp.release()
                        if (mediaPlayer === mp) mediaPlayer = null
                        true
                    }
                    prepare()
                    start()
                }
                mediaPlayer = player
            } catch (_: Exception) {
                playSystemTone(appContext, isPreAlert = false)
            }
        }.start()
    }

    private fun downloadAdhan(target: File) {
        var conn: HttpURLConnection? = null
        try {
            val tmp = File(target.parentFile, "${target.name}.tmp")
            conn = (URL(ADHAN_URL).openConnection() as HttpURLConnection).apply {
                connectTimeout = 8_000
                readTimeout = 15_000
                instanceFollowRedirects = true
            }
            if (conn.responseCode in 200..299) {
                conn.inputStream.use { input ->
                    tmp.outputStream().use { output -> input.copyTo(output) }
                }
                if (tmp.length() >= 8_000L) {
                    if (target.exists()) target.delete()
                    tmp.renameTo(target)
                } else {
                    tmp.delete()
                }
            }
        } catch (_: Exception) {
            // Offline fallback handles playback gracefully.
        } finally {
            conn?.disconnect()
        }
    }

    private fun defaultRingtoneUri(isPreAlert: Boolean): Uri {
        val type = if (isPreAlert) RingtoneManager.TYPE_NOTIFICATION else RingtoneManager.TYPE_ALARM
        return RingtoneManager.getDefaultUri(type)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
    }

    private fun playSystemTone(context: Context, isPreAlert: Boolean) {
        try {
            val ringtone = RingtoneManager.getRingtone(context, defaultRingtoneUri(isPreAlert))
            ringtone?.play()
        } catch (_: Exception) {
        }
    }

    fun stop(context: Context? = null, notificationId: Int = -1) {
        try {
            mediaPlayer?.let { mp ->
                if (mp.isPlaying) mp.stop()
                mp.release()
            }
        } catch (_: Exception) {
        } finally {
            mediaPlayer = null
        }
        if (context != null && notificationId >= 0) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.cancel(notificationId)
        }
    }

    fun scheduleAll(context: Context, alarmsJson: JSONArray) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putString(KEY_ALARMS, alarmsJson.toString()).apply()

        cancelAllInternal(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()

        for (i in 0 until alarmsJson.length()) {
            val item = alarmsJson.optJSONObject(i) ?: continue
            val id = item.optInt("id", 4100 + i)
            val triggerAt = item.optLong("triggerAtMillis", 0L)
            if (triggerAt <= now) continue

            val intent = Intent(context, AdhanAlarmReceiver::class.java).apply {
                action = ACTION_FIRE
                putExtra("id", id)
                putExtra("title", item.optString("title", "Salat Time"))
                putExtra("body", item.optString("body", "Time for prayer"))
                putExtra("playAdhan", item.optBoolean("playAdhan", true))
                putExtra("isPreAlert", item.optBoolean("isPreAlert", false))
            }
            val pending = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                }
            } catch (_: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                }
            }
        }
    }

    fun cancelAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().remove(KEY_ALARMS).apply()
        cancelAllInternal(context)
    }

    private fun cancelAllInternal(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0..4) {
            val id = 4100 + i
            val intent = Intent(context, AdhanAlarmReceiver::class.java).apply {
                action = ACTION_FIRE
            }
            val pending = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pending != null) {
                alarmManager.cancel(pending)
                pending.cancel()
            }
        }
    }

    fun rescheduleFromPrefs(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ALARMS, null) ?: return
        try {
            val arr = JSONArray(raw)
            scheduleAll(context, arr)
        } catch (_: Exception) {
        }
    }

    fun mapListToJsonArray(rawList: List<Map<String, Any?>>): JSONArray {
        val arr = JSONArray()
        for (m in rawList) {
            val obj = JSONObject()
            for ((k, v) in m) {
                obj.put(k, v)
            }
            arr.put(obj)
        }
        return arr
    }
}

class AdhanAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            AdhanPlayer.ACTION_STOP -> {
                val id = intent.getIntExtra("notificationId", -1)
                AdhanPlayer.stop(context, id)
            }
            AdhanPlayer.ACTION_FIRE -> {
                val id = intent.getIntExtra("id", 4100)
                val title = intent.getStringExtra("title") ?: "Salat Time"
                val body = intent.getStringExtra("body") ?: "Time for prayer"
                val playAdhan = intent.getBooleanExtra("playAdhan", true)
                val isPreAlert = intent.getBooleanExtra("isPreAlert", false)
                AdhanPlayer.showNotificationAndPlay(context, id, title, body, playAdhan, isPreAlert)
            }
        }
    }
}

class AdhanBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            AdhanPlayer.rescheduleFromPrefs(context)
        }
    }
}
