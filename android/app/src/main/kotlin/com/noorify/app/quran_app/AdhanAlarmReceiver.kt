package com.noorify.app.quran_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

object AdhanPlayer {
    const val CHANNEL_ID = "sakinah_adhan_channel"
    const val ACTION_STOP = "com.noorify.app.quran_app.STOP_ADHAN"
    const val ACTION_FIRE = "com.noorify.app.quran_app.FIRE_ADHAN"
    const val ACTION_DISMISS_UI = "com.noorify.app.quran_app.DISMISS_ADHAN_UI"
    const val PREFS_NAME = "sakinah_adhan_prefs"
    const val KEY_ALARMS = "scheduled_alarms_json"
    private const val ADHAN_URL = "https://www.islamcan.com/audio/adhan/azan1.mp3"
    private const val ADHAN_FILE = "adhan_makkah.mp3"
    private const val DAY_MS = 24L * 60L * 60L * 1000L

    @Volatile
    private var mediaPlayer: MediaPlayer? = null

    @Volatile
    private var activeRingtone: Ringtone? = null

    @Volatile
    private var activeNotificationId: Int = -1

    @Volatile
    private var playbackStartedElapsedMs: Long = 0L

    @Volatile
    private var hardwareStopContext: Context? = null

    @Volatile
    private var hardwareStopReceiver: BroadcastReceiver? = null

    @Volatile
    private var screenWakeLock: PowerManager.WakeLock? = null

    @Volatile
    private var lastRingIntent: Intent? = null

    private const val ACTION_VOLUME_CHANGED = "android.media.VOLUME_CHANGED_ACTION"

    @Synchronized
    private fun wakeScreenBriefly(context: Context) {
        releaseWakeLock()
        try {
            val pm = context.applicationContext.getSystemService(Context.POWER_SERVICE) as? PowerManager
                ?: return
            @Suppress("DEPRECATION")
            val wl = pm.newWakeLock(
                PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                    PowerManager.ACQUIRE_CAUSES_WAKEUP or
                    PowerManager.ON_AFTER_RELEASE,
                "sakinah:adhan_wake"
            )
            wl.setReferenceCounted(false)
            wl.acquire(6_000L)
            screenWakeLock = wl
        } catch (_: Exception) {
        }
    }

    @Synchronized
    private fun releaseWakeLock() {
        val wl = screenWakeLock
        screenWakeLock = null
        try {
            if (wl != null && wl.isHeld) {
                wl.release()
            }
        } catch (_: Exception) {
        }
    }

    fun isPlayingNow(): Boolean {
        return try {
            (mediaPlayer?.isPlaying == true) || (activeRingtone?.isPlaying == true)
        } catch (_: Exception) {
            false
        }
    }

    @Synchronized
    private fun registerHardwareStopReceiver(context: Context) {
        unregisterHardwareStopReceiver()
        val appCtx = context.applicationContext
        playbackStartedElapsedMs = SystemClock.elapsedRealtime()
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                val action = intent?.action ?: return
                val elapsed = SystemClock.elapsedRealtime() - playbackStartedElapsedMs
                if (action == Intent.ACTION_SCREEN_OFF) {
                    if (elapsed >= 900L) {
                        stop(appCtx, activeNotificationId)
                    }
                } else if (action == ACTION_VOLUME_CHANGED) {
                    // Stop on ANY hardware volume key press (even if already at max/min volume).
                    if (elapsed >= 500L) {
                        stop(appCtx, activeNotificationId)
                    }
                } else if (action == Intent.ACTION_USER_PRESENT) {
                    // If OEM lock-screen rules hid AdhanRingActivity while locked, pop it open
                    // immediately when unlocked so the user sees the large Silence button.
                    if (isPlayingNow() && !AdhanRingActivity.isVisible) {
                        val pendingRing = lastRingIntent
                        if (pendingRing != null) {
                            try {
                                appCtx.startActivity(pendingRing)
                            } catch (_: Exception) {
                            }
                        }
                    }
                }
            }
        }
        try {
            val filter = IntentFilter().apply {
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_USER_PRESENT)
                addAction(ACTION_VOLUME_CHANGED)
            }
            ContextCompat.registerReceiver(
                appCtx,
                receiver,
                filter,
                ContextCompat.RECEIVER_EXPORTED
            )
            hardwareStopReceiver = receiver
            hardwareStopContext = appCtx
        } catch (_: Exception) {
        }
    }

    @Synchronized
    private fun unregisterHardwareStopReceiver() {
        val ctx = hardwareStopContext
        val rec = hardwareStopReceiver
        hardwareStopContext = null
        hardwareStopReceiver = null
        if (ctx != null && rec != null) {
            try {
                ctx.unregisterReceiver(rec)
            } catch (_: Exception) {
            }
        }
    }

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
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    setBypassDnd(true)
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
        isPreAlert: Boolean,
        prayerNameEn: String = "",
        prayerNameAr: String = "",
        formattedTime: String = "",
        cityName: String = "",
        language: String = "en",
        adhanUrl: String = ADHAN_URL,
        adhanFile: String = ADHAN_FILE,
        softVolume: Boolean = false
    ) {
        ensureChannel(context)
        wakeScreenBriefly(context)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val ringIntent = Intent(context, AdhanRingActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("notificationId", notificationId)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("playAdhan", playAdhan)
            putExtra("isPreAlert", isPreAlert)
            putExtra("prayerNameEn", prayerNameEn)
            putExtra("prayerNameAr", prayerNameAr)
            putExtra("formattedTime", formattedTime)
            putExtra("cityName", cityName)
            putExtra("language", language)
        }
        lastRingIntent = ringIntent
        val ringPending = PendingIntent.getActivity(
            context,
            notificationId + 100,
            ringIntent,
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

        val stopLabel = if (language == "ar") "إيقاف الأذان" else "Stop Adhan"

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(ringPending)
            .setDeleteIntent(stopPending)
            .setFullScreenIntent(ringPending, true)
            .addAction(0, stopLabel, stopPending)

        activeNotificationId = notificationId
        manager.notify(notificationId, builder.build())

        // Attempt direct activity launch so unlocked & permitted devices open full-screen UI immediately.
        try {
            context.startActivity(ringIntent)
        } catch (_: Exception) {
            // On locked/background Android 10+ devices, fullScreenIntent + wake lock wakes & opens it.
        }

        if (!playAdhan) {
            playSystemTone(context, isPreAlert = true)
            return
        }

        if (isPreAlert) {
            playSystemTone(context, isPreAlert = true)
        } else {
            playAdhanAudio(
                context = context,
                audioUrl = adhanUrl.ifBlank { ADHAN_URL },
                fileName = sanitizeFileName(adhanFile),
                softVolume = softVolume
            )
        }
    }

    private fun sanitizeFileName(raw: String): String {
        val cleaned = raw.trim().replace(Regex("[^a-zA-Z0-9._-]"), "_")
        return if (cleaned.endsWith(".mp3") && cleaned.length >= 6) cleaned else ADHAN_FILE
    }

    fun getCachedAdhanFiles(context: Context, fileNames: List<String>): Map<String, Boolean> {
        val dir = context.applicationContext.filesDir
        val result = HashMap<String, Boolean>()
        for (raw in fileNames) {
            val safe = sanitizeFileName(raw)
            val file = File(dir, safe)
            result[raw] = file.exists() && file.length() >= 8_000L
        }
        return result
    }

    fun cacheAudioFile(context: Context, audioUrl: String, fileName: String): Boolean {
        val safe = sanitizeFileName(fileName)
        val target = File(context.applicationContext.filesDir, safe)
        if (target.exists() && target.length() >= 8_000L) return true
        downloadAdhan(target, audioUrl.ifBlank { ADHAN_URL })
        return target.exists() && target.length() >= 8_000L
    }

    fun playAdhanAudio(
        context: Context,
        audioUrl: String = ADHAN_URL,
        fileName: String = ADHAN_FILE,
        softVolume: Boolean = false
    ) {
        stopAudioOnly()
        val appContext = context.applicationContext
        registerHardwareStopReceiver(appContext)
        Thread {
            val safeName = sanitizeFileName(fileName)
            val cachedFile = File(appContext.filesDir, safeName)
            val fallbackMakkah = File(appContext.filesDir, ADHAN_FILE)
            try {
                if (!cachedFile.exists() || cachedFile.length() < 8_000L) {
                    downloadAdhan(cachedFile, audioUrl.ifBlank { ADHAN_URL })
                }
                val uri = when {
                    cachedFile.exists() && cachedFile.length() >= 8_000L -> Uri.fromFile(cachedFile)
                    fallbackMakkah.exists() && fallbackMakkah.length() >= 8_000L -> Uri.fromFile(fallbackMakkah)
                    else -> defaultRingtoneUri(isPreAlert = false)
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
                    if (softVolume) {
                        setVolume(0.62f, 0.62f)
                    }
                    setOnCompletionListener { mp ->
                        mp.release()
                        if (mediaPlayer === mp) {
                            mediaPlayer = null
                            unregisterHardwareStopReceiver()
                        }
                    }
                    setOnErrorListener { mp, _, _ ->
                        mp.release()
                        if (mediaPlayer === mp) {
                            mediaPlayer = null
                            unregisterHardwareStopReceiver()
                        }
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

    private fun downloadAdhan(target: File, url: String = ADHAN_URL) {
        var conn: HttpURLConnection? = null
        try {
            val tmp = File(target.parentFile, "${target.name}.tmp")
            conn = (URL(url).openConnection() as HttpURLConnection).apply {
                connectTimeout = 8_000
                readTimeout = 20_000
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
        stopAudioOnly()
        registerHardwareStopReceiver(context)
        try {
            val ringtone = RingtoneManager.getRingtone(context, defaultRingtoneUri(isPreAlert))
            if (ringtone != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    ringtone.audioAttributes = AudioAttributes.Builder()
                        .setUsage(
                            if (isPreAlert) AudioAttributes.USAGE_NOTIFICATION
                            else AudioAttributes.USAGE_ALARM
                        )
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                }
                activeRingtone = ringtone
                ringtone.play()
            }
        } catch (_: Exception) {
        }
    }

    private fun stopAudioOnly() {
        try {
            mediaPlayer?.let { mp ->
                if (mp.isPlaying) mp.stop()
                mp.release()
            }
        } catch (_: Exception) {
        } finally {
            mediaPlayer = null
        }
        try {
            activeRingtone?.let { rt ->
                if (rt.isPlaying) rt.stop()
            }
        } catch (_: Exception) {
        } finally {
            activeRingtone = null
        }
    }

    fun stop(context: Context? = null, notificationId: Int = -1) {
        unregisterHardwareStopReceiver()
        releaseWakeLock()
        lastRingIntent = null
        stopAudioOnly()
        if (context != null) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (notificationId >= 0) {
                manager.cancel(notificationId)
            }
            val currentActive = activeNotificationId
            if (currentActive >= 0 && currentActive != notificationId) {
                manager.cancel(currentActive)
            }
            activeNotificationId = -1

            val dismissIntent = Intent(ACTION_DISMISS_UI).apply {
                setPackage(context.packageName)
            }
            context.sendBroadcast(dismissIntent)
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

            scheduleSingleAlarm(
                context = context,
                alarmManager = alarmManager,
                id = id,
                triggerAt = triggerAt,
                title = item.optString("title", "Salat Time"),
                body = item.optString("body", "Time for prayer"),
                playAdhan = item.optBoolean("playAdhan", true),
                isPreAlert = item.optBoolean("isPreAlert", false),
                prayerNameEn = item.optString("prayerNameEn", ""),
                prayerNameAr = item.optString("prayerNameAr", ""),
                formattedTime = item.optString("formattedTime", ""),
                cityName = item.optString("cityName", ""),
                language = item.optString("language", "en"),
                adhanUrl = item.optString("adhanUrl", ADHAN_URL),
                adhanFile = item.optString("adhanFile", ADHAN_FILE),
                softVolume = item.optBoolean("softVolume", false)
            )
        }
    }

    private fun scheduleSingleAlarm(
        context: Context,
        alarmManager: AlarmManager,
        id: Int,
        triggerAt: Long,
        title: String,
        body: String,
        playAdhan: Boolean,
        isPreAlert: Boolean,
        prayerNameEn: String,
        prayerNameAr: String,
        formattedTime: String,
        cityName: String,
        language: String,
        adhanUrl: String = ADHAN_URL,
        adhanFile: String = ADHAN_FILE,
        softVolume: Boolean = false
    ) {
        val fireIntent = Intent(context, AdhanAlarmReceiver::class.java).apply {
            action = ACTION_FIRE
            putExtra("id", id)
            putExtra("triggerAtMillis", triggerAt)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("playAdhan", playAdhan)
            putExtra("isPreAlert", isPreAlert)
            putExtra("prayerNameEn", prayerNameEn)
            putExtra("prayerNameAr", prayerNameAr)
            putExtra("formattedTime", formattedTime)
            putExtra("cityName", cityName)
            putExtra("language", language)
            putExtra("adhanUrl", adhanUrl)
            putExtra("adhanFile", adhanFile)
            putExtra("softVolume", softVolume)
        }
        val firePending = PendingIntent.getBroadcast(
            context,
            id,
            fireIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val showPending = PendingIntent.getActivity(
            context,
            id + 200,
            showIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Primary: AlarmClock alarms are exempt from Android Doze & Xiaomi MIUI batching delays.
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                alarmManager.setAlarmClock(
                    AlarmManager.AlarmClockInfo(triggerAt, showPending),
                    firePending
                )
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAt, firePending)
            }
        } catch (_: SecurityException) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, firePending)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAt, firePending)
                }
            } catch (_: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, firePending)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, firePending)
                }
            }
        }
    }

    /**
     * Ensures tomorrow's prayer occurrence (+24h) is scheduled immediately after an alarm fires,
     * so Adhan continues ringing daily even if the user hasn't reopened the app.
     */
    fun scheduleNextOccurrenceIfMissing(
        context: Context,
        id: Int,
        firedTriggerAt: Long,
        title: String,
        body: String,
        playAdhan: Boolean,
        isPreAlert: Boolean,
        prayerNameEn: String,
        prayerNameAr: String,
        formattedTime: String,
        cityName: String,
        language: String,
        adhanUrl: String = ADHAN_URL,
        adhanFile: String = ADHAN_FILE,
        softVolume: Boolean = false
    ) {
        if (id < 4100 || id > 4104) return
        val now = System.currentTimeMillis()
        var nextTriggerAt = (if (firedTriggerAt > 0L) firedTriggerAt else now) + DAY_MS
        while (nextTriggerAt <= now + 60_000L) {
            nextTriggerAt += DAY_MS
        }

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ALARMS, null)
        val updatedArray = JSONArray()
        var alreadyHasFuture = false
        var updatedEntry = false

        if (raw != null) {
            try {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    if (obj.optInt("id", -1) == id) {
                        val storedTrigger = obj.optLong("triggerAtMillis", 0L)
                        if (storedTrigger > now + 60_000L) {
                            alreadyHasFuture = true
                        } else {
                            obj.put("triggerAtMillis", nextTriggerAt)
                            updatedEntry = true
                        }
                    }
                    updatedArray.put(obj)
                }
            } catch (_: Exception) {
            }
        }

        if (alreadyHasFuture) return

        if (!updatedEntry) {
            val fallbackObj = JSONObject().apply {
                put("id", id)
                put("triggerAtMillis", nextTriggerAt)
                put("title", title)
                put("body", body)
                put("playAdhan", playAdhan)
                put("isPreAlert", isPreAlert)
                put("prayerNameEn", prayerNameEn)
                put("prayerNameAr", prayerNameAr)
                put("formattedTime", formattedTime)
                put("cityName", cityName)
                put("language", language)
                put("adhanUrl", adhanUrl)
                put("adhanFile", adhanFile)
                put("softVolume", softVolume)
            }
            updatedArray.put(fallbackObj)
        }

        prefs.edit().putString(KEY_ALARMS, updatedArray.toString()).apply()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        scheduleSingleAlarm(
            context = context,
            alarmManager = alarmManager,
            id = id,
            triggerAt = nextTriggerAt,
            title = title,
            body = body,
            playAdhan = playAdhan,
            isPreAlert = isPreAlert,
            prayerNameEn = prayerNameEn,
            prayerNameAr = prayerNameAr,
            formattedTime = formattedTime,
            cityName = cityName,
            language = language,
            adhanUrl = adhanUrl,
            adhanFile = adhanFile,
            softVolume = softVolume
        )
    }

    fun scheduleDelayedTestAlarm(
        context: Context,
        delaySeconds: Int,
        title: String,
        body: String,
        prayerNameEn: String,
        prayerNameAr: String,
        formattedTime: String,
        cityName: String,
        language: String,
        adhanUrl: String = ADHAN_URL,
        adhanFile: String = ADHAN_FILE,
        softVolume: Boolean = false
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val safeDelayMs = delaySeconds.coerceIn(2, 60) * 1_000L
        val triggerAt = System.currentTimeMillis() + safeDelayMs
        scheduleSingleAlarm(
            context = context,
            alarmManager = alarmManager,
            id = 4195,
            triggerAt = triggerAt,
            title = title,
            body = body,
            playAdhan = true,
            isPreAlert = false,
            prayerNameEn = prayerNameEn,
            prayerNameAr = prayerNameAr,
            formattedTime = formattedTime,
            cityName = cityName,
            language = language,
            adhanUrl = adhanUrl,
            adhanFile = adhanFile,
            softVolume = softVolume
        )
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
            val now = System.currentTimeMillis()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                var triggerAt = obj.optLong("triggerAtMillis", 0L)
                if (triggerAt > 0L && triggerAt <= now) {
                    while (triggerAt <= now) {
                        triggerAt += DAY_MS
                    }
                    obj.put("triggerAtMillis", triggerAt)
                }
            }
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
                val triggerAt = intent.getLongExtra("triggerAtMillis", System.currentTimeMillis())
                val title = intent.getStringExtra("title") ?: "Salat Time"
                val body = intent.getStringExtra("body") ?: "Time for prayer"
                val playAdhan = intent.getBooleanExtra("playAdhan", true)
                val isPreAlert = intent.getBooleanExtra("isPreAlert", false)
                val prayerNameEn = intent.getStringExtra("prayerNameEn") ?: ""
                val prayerNameAr = intent.getStringExtra("prayerNameAr") ?: ""
                val formattedTime = intent.getStringExtra("formattedTime") ?: ""
                val cityName = intent.getStringExtra("cityName") ?: ""
                val language = intent.getStringExtra("language") ?: "en"
                val adhanUrl = intent.getStringExtra("adhanUrl") ?: ""
                val adhanFile = intent.getStringExtra("adhanFile") ?: ""
                val softVolume = intent.getBooleanExtra("softVolume", false)

                AdhanPlayer.showNotificationAndPlay(
                    context = context,
                    notificationId = id,
                    title = title,
                    body = body,
                    playAdhan = playAdhan,
                    isPreAlert = isPreAlert,
                    prayerNameEn = prayerNameEn,
                    prayerNameAr = prayerNameAr,
                    formattedTime = formattedTime,
                    cityName = cityName,
                    language = language,
                    adhanUrl = adhanUrl,
                    adhanFile = adhanFile,
                    softVolume = softVolume
                )
                AdhanPlayer.scheduleNextOccurrenceIfMissing(
                    context = context,
                    id = id,
                    firedTriggerAt = triggerAt,
                    title = title,
                    body = body,
                    playAdhan = playAdhan,
                    isPreAlert = isPreAlert,
                    prayerNameEn = prayerNameEn,
                    prayerNameAr = prayerNameAr,
                    formattedTime = formattedTime,
                    cityName = cityName,
                    language = language,
                    adhanUrl = adhanUrl,
                    adhanFile = adhanFile,
                    softVolume = softVolume
                )
                SakinahPrayerWidgetProvider.refreshAll(context)
            }
        }
    }
}

class AdhanBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            AdhanPlayer.rescheduleFromPrefs(context)
            SakinahPrayerWidgetProvider.refreshAll(context)
        }
    }
}
