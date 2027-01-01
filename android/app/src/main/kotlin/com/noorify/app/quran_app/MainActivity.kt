package com.noorify.app.quran_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.noorify.app.quran_app/platform"
    private var pendingNotifResult: MethodChannel.Result? = null
    private val notifReqCode = 4199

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
                    "playAdhanPreview" -> {
                        val title = call.argument<String>("title") ?: "Adhan Preview • أذان الصلاة"
                        val body = call.argument<String>("body") ?: "Sakinah Adhan alert preview."
                        AdhanPlayer.showNotificationAndPlay(
                            applicationContext,
                            notificationId = 4190,
                            title = title,
                            body = body,
                            playAdhan = true,
                            isPreAlert = false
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
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }
}
