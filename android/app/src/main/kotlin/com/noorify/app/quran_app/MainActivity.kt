package com.noorify.app.quran_app

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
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
import androidx.core.content.FileProvider
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.noorify.app.quran_app/platform"
    private val compassChannelName = "com.noorify.app.quran_app/compass"
    private val shareChannelName = "com.noorify.app.quran_app/share"

    private var pendingNotifResult: MethodChannel.Result? = null
    private var pendingLocResult: MethodChannel.Result? = null
    private val notifReqCode = 4199
    private val locReqCode = 4201

    private val locationHandler = Handler(Looper.getMainLooper())
    private var activeLocationCancellation: CancellationSignal? = null
    private var activeLocationListener: LocationListener? = null
    private var activeLocationTimeout: Runnable? = null

    private var compassSensorManager: SensorManager? = null
    private var activeCompassListener: SensorEventListener? = null
    private var pendingLaunchAction: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureLaunchAction(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureLaunchAction(intent)
    }

    private fun captureLaunchAction(src: Intent?) {
        val action = src?.getStringExtra(SakinahPrayerWidgetProvider.EXTRA_SAKINAH_ACTION)
        if (!action.isNullOrBlank()) {
            pendingLaunchAction = action
            src.removeExtra(SakinahPrayerWidgetProvider.EXTRA_SAKINAH_ACTION)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AdhanPlayer.ensureChannel(this)

        // 1. Core platform channel (Adhan alarms, permissions, GPS location, widget sync, URL launcher).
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
                    "consumeLaunchAction" -> {
                        val action = pendingLaunchAction
                        pendingLaunchAction = null
                        result.success(action)
                    }
                    "notifInsert" -> {
                        @Suppress("UNCHECKED_CAST")
                        val data = call.arguments as? Map<String, Any?> ?: emptyMap()
                        val showBanner = (data["showSystemBanner"] as? Boolean) == true
                        val helper = NotificationDbHelper.getInstance(applicationContext)
                        val ok = helper.upsertNotification(data)
                        if (ok && showBanner) {
                            NotificationDbHelper.showSystemNotification(
                                context = applicationContext,
                                id = (data["id"] as? String).orEmpty(),
                                title = (data["title"] as? String).orEmpty(),
                                body = (data["body"] as? String).orEmpty(),
                                isImportant = (data["isImportant"] as? Boolean) == true
                            )
                        }
                        result.success(ok)
                    }
                    "notifList" -> {
                        val limit = call.argument<Int>("limit") ?: 200
                        val helper = NotificationDbHelper.getInstance(applicationContext)
                        result.success(helper.listNotifications(limit))
                    }
                    "notifMarkRead" -> {
                        val id = call.argument<String>("id").orEmpty()
                        val isRead = call.argument<Boolean>("isRead") ?: true
                        val helper = NotificationDbHelper.getInstance(applicationContext)
                        result.success(helper.markRead(id, isRead))
                    }
                    "notifMarkAllRead" -> {
                        val helper = NotificationDbHelper.getInstance(applicationContext)
                        result.success(helper.markAllRead())
                    }
                    "notifMarkSynced" -> {
                        @Suppress("UNCHECKED_CAST")
                        val ids = call.argument<List<String>>("ids") ?: emptyList()
                        val helper = NotificationDbHelper.getInstance(applicationContext)
                        result.success(helper.markSynced(ids))
                    }
                    "notifDelete" -> {
                        val id = call.argument<String>("id").orEmpty()
                        val helper = NotificationDbHelper.getInstance(applicationContext)
                        result.success(helper.deleteById(id))
                    }
                    "notifClearAll" -> {
                        val helper = NotificationDbHelper.getInstance(applicationContext)
                        result.success(helper.clearAll())
                    }
                    "updatePrayerWidget" -> {
                        val cityName = call.argument<String>("cityName") ?: "Sakinah"
                        val language = call.argument<String>("language") ?: "en"
                        val muezzinLabel = call.argument<String>("muezzinLabel") ?: ""
                        @Suppress("UNCHECKED_CAST")
                        val rawEntries = call.argument<List<Map<String, Any?>>>("entries") ?: emptyList()
                        val payload = SakinahPrayerWidgetProvider.mapToPayloadJson(
                            cityName = cityName,
                            language = language,
                            muezzinLabel = muezzinLabel,
                            rawEntries = rawEntries
                        )
                        SakinahPrayerWidgetProvider.savePayloadAndRefresh(applicationContext, payload)
                        result.success(true)
                    }
                    "getCachedAdhanFiles" -> {
                        @Suppress("UNCHECKED_CAST")
                        val fileNames = call.argument<List<String>>("fileNames") ?: emptyList()
                        result.success(AdhanPlayer.getCachedAdhanFiles(applicationContext, fileNames))
                    }
                    "cacheAdhanAudio" -> {
                        val audioUrl = call.argument<String>("adhanUrl") ?: ""
                        val fileName = call.argument<String>("adhanFile") ?: ""
                        Thread {
                            val ok = AdhanPlayer.cacheAudioFile(applicationContext, audioUrl, fileName)
                            runOnUiThread {
                                result.success(ok)
                            }
                        }.start()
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
                    "canUseFullScreenIntent" -> {
                        val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                            nm.canUseFullScreenIntent()
                        } else {
                            true
                        }
                        result.success(allowed)
                    }
                    "openFullScreenIntentSettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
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
                                result.error("OPEN_FSI_FAILED", ex.message, null)
                            }
                        }
                    }
                    "openLockScreenPermissionSettings" -> {
                        // Opens Xiaomi/MIUI/HyperOS Other Permissions ("Show on Lock screen" +
                        // "Display pop-up windows in background"), falling back to App Info on other OEMs.
                        try {
                            val miuiIntent = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                                setClassName(
                                    "com.miui.securitycenter",
                                    "com.miui.permcenter.permissions.PermissionsEditorActivity"
                                )
                                putExtra("extra_pkgname", packageName)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(miuiIntent)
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
                                result.error("OPEN_LOCK_SETTINGS_FAILED", ex.message, null)
                            }
                        }
                    }
                    "scheduleLockScreenAdhanTest" -> {
                        val delaySeconds = call.argument<Int>("delaySeconds") ?: 5
                        val title = call.argument<String>("title") ?: "Adhan Lock-Screen Test • أذان الصلاة"
                        val body = call.argument<String>("body") ?: "حيّ على الصلاة"
                        val prayerNameEn = call.argument<String>("prayerNameEn") ?: ""
                        val prayerNameAr = call.argument<String>("prayerNameAr") ?: ""
                        val formattedTime = call.argument<String>("formattedTime") ?: ""
                        val cityName = call.argument<String>("cityName") ?: ""
                        val language = call.argument<String>("language") ?: "en"
                        val adhanUrl = call.argument<String>("adhanUrl") ?: ""
                        val adhanFile = call.argument<String>("adhanFile") ?: ""
                        val softVolume = call.argument<Boolean>("softVolume") ?: false
                        AdhanPlayer.scheduleDelayedTestAlarm(
                            context = applicationContext,
                            delaySeconds = delaySeconds,
                            title = title,
                            body = body,
                            prayerNameEn = prayerNameEn,
                            prayerNameAr = prayerNameAr,
                            formattedTime = formattedTime,
                            cityName = cityName,
                            language = language,
                            adhanUrl = adhanUrl,
                            adhanFile = adhanFile,
                            softVolume = softVolume
                        )
                        result.success(true)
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
                        val adhanUrl = call.argument<String>("adhanUrl") ?: ""
                        val adhanFile = call.argument<String>("adhanFile") ?: ""
                        val softVolume = call.argument<Boolean>("softVolume") ?: false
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
                            language = language,
                            adhanUrl = adhanUrl,
                            adhanFile = adhanFile,
                            softVolume = softVolume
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

        // 2. Live Qibla compass EventChannel (pure Android SensorManager, zero extra dependencies).
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, compassChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events == null) return
                    startCompassListener(events)
                }

                override fun onCancel(arguments: Any?) {
                    stopCompassListener()
                }
            })

        // 3. Native Android image share MethodChannel (FileProvider + ACTION_SEND chooser).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shareImageFile" -> {
                        val filePath = call.argument<String>("filePath")
                        val text = call.argument<String>("text")
                        val subject = call.argument<String>("subject")
                        result.success(shareImageFile(filePath, text, subject))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startCompassListener(events: EventChannel.EventSink) {
        stopCompassListener()
        val sm = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        if (sm == null) {
            events.success(null)
            events.endOfStream()
            return
        }

        val rotationVector = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val accelerometer = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val magnetometer = sm.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

        if (rotationVector == null && (accelerometer == null || magnetometer == null)) {
            events.success(null)
            events.endOfStream()
            return
        }

        val rotationMatrix = FloatArray(9)
        val orientation = FloatArray(3)
        var gravity: FloatArray? = null
        var geomagnetic: FloatArray? = null
        var smoothedHeading: Double? = null
        var lastEmittedHeading: Double? = null
        var lastEmitMs = 0L

        fun shortestDeltaDeg(from: Double, to: Double): Double {
            var delta = to - from
            if (delta > 180.0) delta -= 360.0
            if (delta < -180.0) delta += 360.0
            return delta
        }

        fun emitSmoothed(rawDegrees: Double) {
            val normalized = ((rawDegrees % 360.0) + 360.0) % 360.0
            val prev = smoothedHeading
            val next = if (prev == null) {
                normalized
            } else {
                val delta = shortestDeltaDeg(prev, normalized)
                (((prev + delta * 0.18) % 360.0) + 360.0) % 360.0
            }
            smoothedHeading = next

            val now = System.currentTimeMillis()
            val lastEmitted = lastEmittedHeading
            if (lastEmitted != null) {
                if (now - lastEmitMs < 60L) return
                if (kotlin.math.abs(shortestDeltaDeg(lastEmitted, next)) < 0.8) return
            }
            lastEmitMs = now
            lastEmittedHeading = next
            runOnUiThread {
                try {
                    events.success(next)
                } catch (_: Exception) {
                }
            }
        }

        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                if (event == null) return
                when (event.sensor.type) {
                    Sensor.TYPE_ROTATION_VECTOR -> {
                        SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                        SensorManager.getOrientation(rotationMatrix, orientation)
                        emitSmoothed(Math.toDegrees(orientation[0].toDouble()))
                    }
                    Sensor.TYPE_ACCELEROMETER -> {
                        gravity = lowPassFilter(event.values, gravity)
                        val g = gravity
                        val m = geomagnetic
                        if (g != null && m != null &&
                            SensorManager.getRotationMatrix(rotationMatrix, null, g, m)
                        ) {
                            SensorManager.getOrientation(rotationMatrix, orientation)
                            emitSmoothed(Math.toDegrees(orientation[0].toDouble()))
                        }
                    }
                    Sensor.TYPE_MAGNETIC_FIELD -> {
                        geomagnetic = lowPassFilter(event.values, geomagnetic)
                        val g = gravity
                        val m = geomagnetic
                        if (g != null && m != null &&
                            SensorManager.getRotationMatrix(rotationMatrix, null, g, m)
                        ) {
                            SensorManager.getOrientation(rotationMatrix, orientation)
                            emitSmoothed(Math.toDegrees(orientation[0].toDouble()))
                        }
                    }
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        compassSensorManager = sm
        activeCompassListener = listener
        if (rotationVector != null) {
            sm.registerListener(listener, rotationVector, SensorManager.SENSOR_DELAY_UI)
        } else {
            sm.registerListener(listener, accelerometer, SensorManager.SENSOR_DELAY_UI)
            sm.registerListener(listener, magnetometer, SensorManager.SENSOR_DELAY_UI)
        }
    }

    private fun lowPassFilter(input: FloatArray, output: FloatArray?): FloatArray {
        if (output == null) return input.clone()
        val alpha = 0.2f
        for (i in input.indices) {
            output[i] = output[i] + alpha * (input[i] - output[i])
        }
        return output
    }

    private fun stopCompassListener() {
        val listener = activeCompassListener
        if (listener != null) {
            try {
                compassSensorManager?.unregisterListener(listener)
            } catch (_: Exception) {
            }
        }
        activeCompassListener = null
        compassSensorManager = null
    }

    private fun shareImageFile(filePath: String?, text: String?, subject: String?): Boolean {
        if (filePath.isNullOrBlank()) return false
        return try {
            val file = File(filePath)
            if (!file.exists()) return false
            val authority = "$packageName.fileprovider"
            val uri = FileProvider.getUriForFile(this, authority, file)
            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                type = "image/png"
                putExtra(Intent.EXTRA_STREAM, uri)
                if (!text.isNullOrBlank()) {
                    putExtra(Intent.EXTRA_TEXT, text)
                }
                if (!subject.isNullOrBlank()) {
                    putExtra(Intent.EXTRA_SUBJECT, subject)
                }
                clipData = ClipData.newUri(contentResolver, subject ?: "Sakinah", uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val chooser = Intent.createChooser(shareIntent, subject ?: "Share").apply {
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(chooser)
            true
        } catch (_: Exception) {
            false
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
        stopCompassListener()
        cleanupActiveLocationRequest()
        pendingLocResult = null
        pendingNotifResult = null
        super.onDestroy()
    }
}
