package com.noorify.app.quran_app

import android.Manifest
import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.noorify.app.quran_app/platform"
    private var pendingNotifResult: MethodChannel.Result? = null
    private var pendingLocResult: MethodChannel.Result? = null
    private val notifReqCode = 4199
    private val locReqCode = 4201

    private val locationHandler = Handler(Looper.getMainLooper())
    private var activeLocationCancellation: CancellationSignal? = null
    private var activeLocationListener: LocationListener? = null
    private var activeLocationTimeout: Runnable? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AdhanPlayer.ensureChannel(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrBlank()) {
                            result.error("INVALID_URL", "URL is empty", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("OPEN_FAILED", e.message, null)
                        }
                    }
                    "scheduleAdhanAlarms" -> {
                        @Suppress("UNCHECKED_CAST")
                        val rawList = call.argument<List<Map<String, Any?>>>("alarms") ?: emptyList()
                        val arr = AdhanPlayer.mapListToJsonArray(rawList)
                        AdhanPlayer.scheduleAll(applicationContext, arr)
                        result.success(true)
                    }
                    "cancelAdhanAlarms" -> {
                        AdhanPlayer.cancelAll(applicationContext)
                        result.success(true)
                    }
                    "canScheduleExactAlarms" -> {
                        val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                            alarmManager.canScheduleExactAlarms()
                        } else {
                            true
                        }
                        result.success(allowed)
                    }
                    "openExactAlarmSettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                    data = Uri.parse("package:$packageName")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.parse("package:$packageName")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            try {
                                val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.parse("package:$packageName")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(fallback)
                                result.success(true)
                            } catch (ex: Exception) {
                                result.error("OPEN_SETTINGS_FAILED", ex.message, null)
                            }
                        }
                    }
                    "areNotificationsEnabled" -> {
                        result.success(NotificationManagerCompat.from(this).areNotificationsEnabled())
                    }
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                            result.success(NotificationManagerCompat.from(this).areNotificationsEnabled())
                        } else if (ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                        ) {
                            result.success(true)
                        } else {
                            pendingNotifResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                notifReqCode
                            )
                        }
                    }
                    "getCurrentLocation" -> {
                        handleGetCurrentLocation(result)
                    }
                    "playAdhanPreview" -> {
                        val title = call.argument<String>("title") ?: "Adhan Preview • أذان الصلاة"
                        val body = call.argument<String>("body") ?: "حيّ على الصلاة"
                        val prayerNameEn = call.argument<String>("prayerNameEn") ?: ""
                        val prayerNameAr = call.argument<String>("prayerNameAr") ?: ""
                        val formattedTime = call.argument<String>("formattedTime") ?: ""
                        val cityName = call.argument<String>("cityName") ?: ""
                        val language = call.argument<String>("language") ?: "en"
                        AdhanPlayer.showNotificationAndPlay(
                            context = this,
                            notificationId = 4190,
                            title = title,
                            body = body,
                            playAdhan = true,
                            isPreAlert = false,
                            prayerNameEn = prayerNameEn,
                            prayerNameAr = prayerNameAr,
                            formattedTime = formattedTime,
                            cityName = cityName,
                            language = language
                        )
                        result.success(true)
                    }
                    "stopAdhan" -> {
                        AdhanPlayer.stop(applicationContext, 4190)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasLocationPermission(): Boolean {
        val coarse = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val fine = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return coarse || fine
    }

    private fun handleGetCurrentLocation(result: MethodChannel.Result) {
        pendingLocResult?.let { previous ->
            pendingLocResult = null
            previous.success(mapOf("status" to "cancelled"))
        }
        cleanupActiveLocationRequest()

        if (!hasLocationPermission()) {
            pendingLocResult = result
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                ),
                locReqCode
            )
            return
        }
        fetchCurrentLocation(result)
    }

    private fun fetchCurrentLocation(result: MethodChannel.Result) {
        val replied = AtomicBoolean(false)
        fun replyOnce(payload: Map<String, Any>) {
            if (replied.compareAndSet(false, true)) {
                cleanupActiveLocationRequest()
                runOnUiThread {
                    result.success(payload)
                }
            }
        }

        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val gpsEnabled = try {
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER)
        } catch (_: Exception) {
            false
        }
        val netEnabled = try {
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        } catch (_: Exception) {
            false
        }

        if (!gpsEnabled && !netEnabled) {
            replyOnce(mapOf("status" to "disabled"))
            return
        }

        val providers = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER
        )
        var bestLast: Location? = null
        for (p in providers) {
            try {
                val loc = lm.getLastKnownLocation(p)
                if (loc != null && (bestLast == null || loc.time > bestLast.time)) {
                    bestLast = loc
                }
            } catch (_: SecurityException) {
            } catch (_: Exception) {
            }
        }

        val now = System.currentTimeMillis()
        val thirtyMinMs = 30L * 60L * 1000L
        if (bestLast != null && (now - bestLast.time) in 0..thirtyMinMs) {
            replyOnce(
                mapOf(
                    "status" to "ok",
                    "latitude" to bestLast.latitude,
                    "longitude" to bestLast.longitude
                )
            )
            return
        }

        val provider = if (netEnabled) LocationManager.NETWORK_PROVIDER else LocationManager.GPS_PROVIDER
        val fallbackLast = bestLast

        val timeoutRunnable = Runnable {
            if (fallbackLast != null) {
                replyOnce(
                    mapOf(
                        "status" to "ok",
                        "latitude" to fallbackLast.latitude,
                        "longitude" to fallbackLast.longitude
                    )
                )
            } else {
                replyOnce(mapOf("status" to "timeout"))
            }
        }
        activeLocationTimeout = timeoutRunnable
        locationHandler.postDelayed(timeoutRunnable, 8_000L)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val signal = CancellationSignal()
            activeLocationCancellation = signal
            try {
                lm.getCurrentLocation(provider, signal, mainExecutor) { loc ->
                    if (loc != null) {
                        replyOnce(
                            mapOf(
                                "status" to "ok",
                                "latitude" to loc.latitude,
                                "longitude" to loc.longitude
                            )
                        )
                    } else if (fallbackLast != null) {
                        replyOnce(
                            mapOf(
                                "status" to "ok",
                                "latitude" to fallbackLast.latitude,
                                "longitude" to fallbackLast.longitude
                            )
                        )
                    } else {
                        replyOnce(mapOf("status" to "unavailable"))
                    }
                }
            } catch (_: SecurityException) {
                replyOnce(mapOf("status" to "denied"))
            } catch (_: Exception) {
                if (fallbackLast != null) {
                    replyOnce(
                        mapOf(
                            "status" to "ok",
                            "latitude" to fallbackLast.latitude,
                            "longitude" to fallbackLast.longitude
                        )
                    )
                } else {
                    replyOnce(mapOf("status" to "unavailable"))
                }
            }
        } else {
            val listener = object : LocationListener {
                override fun onLocationChanged(location: Location) {
                    replyOnce(
                        mapOf(
                            "status" to "ok",
                            "latitude" to location.latitude,
                            "longitude" to location.longitude
                        )
                    )
                }

                @Deprecated("Deprecated in Java")
                override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
                override fun onProviderEnabled(provider: String) {}
                override fun onProviderDisabled(provider: String) {}
            }
            activeLocationListener = listener
            try {
                @Suppress("DEPRECATION")
                lm.requestSingleUpdate(provider, listener, Looper.getMainLooper())
            } catch (_: SecurityException) {
                replyOnce(mapOf("status" to "denied"))
            } catch (_: Exception) {
                if (fallbackLast != null) {
                    replyOnce(
                        mapOf(
                            "status" to "ok",
                            "latitude" to fallbackLast.latitude,
                            "longitude" to fallbackLast.longitude
                        )
                    )
                } else {
                    replyOnce(mapOf("status" to "unavailable"))
                }
            }
        }
    }

    private fun cleanupActiveLocationRequest() {
        activeLocationTimeout?.let { locationHandler.removeCallbacks(it) }
        activeLocationTimeout = null

        try {
            activeLocationCancellation?.cancel()
        } catch (_: Exception) {
        }
        activeLocationCancellation = null

        activeLocationListener?.let { listener ->
            try {
                val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
                lm.removeUpdates(listener)
            } catch (_: Exception) {
            }
        }
        activeLocationListener = null
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (requestCode == notifReqCode && pendingNotifResult != null) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotifResult?.success(granted)
            pendingNotifResult = null
            return
        }
        if (requestCode == locReqCode && pendingLocResult != null) {
            val res = pendingLocResult
            pendingLocResult = null
            val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED } || hasLocationPermission()
            if (!granted) {
                res?.success(mapOf("status" to "denied"))
            } else if (res != null) {
                fetchCurrentLocation(res)
            }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onDestroy() {
        cleanupActiveLocationRequest()
        pendingLocResult = null
        pendingNotifResult = null
        super.onDestroy()
    }
}
