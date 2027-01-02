package com.noorify.app.quran_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

/**
 * Native frosted-glass Android Home-Screen Prayer & Next-Adhan Widget.
 * Displays the live countdown (Chronometer on API 24+) to the next prayer,
 * city & Muezzin badge, and a 1-tap "Play Quran" launcher button.
 */
class SakinahPrayerWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidgetInstance(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH_WIDGET ||
            intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            refreshAll(context)
        }
    }

    companion object {
        const val ACTION_REFRESH_WIDGET = "com.noorify.app.quran_app.REFRESH_PRAYER_WIDGET"
        const val EXTRA_SAKINAH_ACTION = "sakinah_action"
        const val ACTION_PLAY_QURAN = "play_quran"
        const val ACTION_OPEN_SALAT = "open_salat"
        private const val KEY_WIDGET_PAYLOAD = "prayer_widget_payload_v1"
        private const val DAY_MS = 24L * 60L * 60L * 1000L

        fun savePayloadAndRefresh(context: Context, payloadJson: JSONObject) {
            val prefs = context.getSharedPreferences(AdhanPlayer.PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putString(KEY_WIDGET_PAYLOAD, payloadJson.toString()).apply()
            refreshAll(context)
        }

        fun refreshAll(context: Context) {
            val appCtx = context.applicationContext
            val manager = AppWidgetManager.getInstance(appCtx) ?: return
            val component = ComponentName(appCtx, SakinahPrayerWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids == null || ids.isEmpty()) return
            for (id in ids) {
                updateWidgetInstance(appCtx, manager, id)
            }
        }

        private data class NextPrayerInfo(
            val nameEn: String,
            val nameAr: String,
            val formattedTime: String,
            val targetMillis: Long
        )

        private fun resolveNextPrayer(payload: JSONObject?, nowMs: Long): NextPrayerInfo? {
            val entries = payload?.optJSONArray("entries") ?: return null
            var best: NextPrayerInfo? = null
            var earliestFallback: NextPrayerInfo? = null

            for (i in 0 until entries.length()) {
                val obj = entries.optJSONObject(i) ?: continue
                var timeMs = obj.optLong("timeMillis", 0L)
                if (timeMs <= 0L) continue
                val info = NextPrayerInfo(
                    nameEn = obj.optString("nameEn", "Prayer"),
                    nameAr = obj.optString("nameAr", "الصلاة"),
                    formattedTime = obj.optString("formattedTime", "--:--"),
                    targetMillis = timeMs
                )
                if (timeMs > nowMs) {
                    if (best == null || timeMs < best.targetMillis) {
                        best = info
                    }
                } else {
                    while (timeMs <= nowMs) {
                        timeMs += DAY_MS
                    }
                    val rolled = info.copy(targetMillis = timeMs)
                    if (earliestFallback == null || rolled.targetMillis < earliestFallback.targetMillis) {
                        earliestFallback = rolled
                    }
                }
            }
            return best ?: earliestFallback
        }

        private fun formatRemaining(remainingMs: Long, isArabic: Boolean): String {
            val totalMins = (remainingMs / 60_000L).coerceAtLeast(0L)
            val hrs = totalMins / 60L
            val mins = totalMins % 60L
            return if (isArabic) {
                if (hrs > 0L) "بعد ${hrs}س ${mins}د" else "بعد ${mins}د"
            } else {
                if (hrs > 0L) "in ${hrs}h ${mins}m" else "in ${mins}m"
            }
        }

        private fun updateWidgetInstance(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val views = RemoteViews(context.packageName, R.layout.sakinah_prayer_widget)
            val prefs = context.getSharedPreferences(AdhanPlayer.PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_WIDGET_PAYLOAD, null)
            val payload = try {
                if (raw.isNullOrBlank()) null else JSONObject(raw)
            } catch (_: Exception) {
                null
            }

            val language = payload?.optString("language", "en") ?: "en"
            val isArabic = language == "ar"
            val cityName = payload?.optString("cityName", "")?.takeIf { it.isNotBlank() }
                ?: if (isArabic) "تونس" else "Sakinah"
            val muezzinLabel = payload?.optString("muezzinLabel", "")?.takeIf { it.isNotBlank() }
                ?: if (isArabic) "أذان مكة المكرمة" else "Makkah Adhan"

            views.setTextViewText(R.id.widget_city, cityName)
            views.setTextViewText(
                R.id.widget_next_label,
                if (isArabic) "الأذان القادم" else "NEXT ADHAN"
            )
            views.setTextViewText(R.id.widget_muezzin_hint, muezzinLabel)
            views.setTextViewText(
                R.id.widget_play_quran_btn,
                if (isArabic) "▶ تشغيل القرآن" else "▶ Play Quran"
            )

            val nowMs = System.currentTimeMillis()
            val next = resolveNextPrayer(payload, nowMs)
            if (next != null) {
                val prayerLabel = if (isArabic) {
                    next.nameAr
                } else {
                    "${next.nameEn} • ${next.nameAr}"
                }
                val timeLabel = if (isArabic) {
                    "الساعة ${next.formattedTime}"
                } else {
                    "At ${next.formattedTime}"
                }
                views.setTextViewText(R.id.widget_prayer_name, prayerLabel)
                views.setTextViewText(R.id.widget_prayer_time, timeLabel)

                val remainingMs = (next.targetMillis - nowMs).coerceAtLeast(0L)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    val base = SystemClock.elapsedRealtime() + remainingMs
                    views.setViewVisibility(R.id.widget_countdown_chronometer, View.VISIBLE)
                    views.setViewVisibility(R.id.widget_countdown_fallback, View.GONE)
                    views.setChronometerCountDown(R.id.widget_countdown_chronometer, true)
                    views.setChronometer(R.id.widget_countdown_chronometer, base, null, true)
                } else {
                    views.setViewVisibility(R.id.widget_countdown_chronometer, View.GONE)
                    views.setViewVisibility(R.id.widget_countdown_fallback, View.VISIBLE)
                    views.setTextViewText(
                        R.id.widget_countdown_fallback,
                        formatRemaining(remainingMs, isArabic)
                    )
                }
            } else {
                views.setTextViewText(
                    R.id.widget_prayer_name,
                    if (isArabic) "افتح سكينة" else "Open Sakinah"
                )
                views.setTextViewText(
                    R.id.widget_prayer_time,
                    if (isArabic) "لمزامنة مواقيت الصلاة" else "Tap to sync prayer times"
                )
                views.setViewVisibility(R.id.widget_countdown_chronometer, View.GONE)
                views.setViewVisibility(R.id.widget_countdown_fallback, View.VISIBLE)
                views.setTextViewText(R.id.widget_countdown_fallback, "--:--")
            }

            // Clicking widget body opens Salat & Adhan screen inside Sakinah.
            val openSalatIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_SAKINAH_ACTION, ACTION_OPEN_SALAT)
            }
            val openSalatPending = PendingIntent.getActivity(
                context,
                4310 + appWidgetId,
                openSalatIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, openSalatPending)

            // 1-tap Play Quran button launches Sakinah and starts/resumes Quran immediately.
            val playQuranIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_SAKINAH_ACTION, ACTION_PLAY_QURAN)
            }
            val playQuranPending = PendingIntent.getActivity(
                context,
                4410 + appWidgetId,
                playQuranIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_play_quran_btn, playQuranPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        fun mapToPayloadJson(
            cityName: String,
            language: String,
            muezzinLabel: String,
            rawEntries: List<Map<String, Any?>>
        ): JSONObject {
            val arr = JSONArray()
            for (item in rawEntries) {
                val obj = JSONObject()
                for ((k, v) in item) {
                    obj.put(k, v)
                }
                arr.put(obj)
            }
            return JSONObject().apply {
                put("cityName", cityName)
                put("language", language)
                put("muezzinLabel", muezzinLabel)
                put("entries", arr)
                put("updatedAt", System.currentTimeMillis())
            }
        }
    }
}
