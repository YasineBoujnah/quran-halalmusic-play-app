package com.noorify.app.quran_app

import android.animation.ValueAnimator
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.view.WindowManager
import android.view.animation.LinearInterpolator
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.sin

class AdhanRingActivity : Activity() {
    companion object {
        @Volatile
        var isVisible: Boolean = false
    }

    private var notificationId: Int = 4190
    private var language: String = "en"
    private var prayerNameEn: String = ""
    private var prayerNameAr: String = ""
    private var formattedTime: String = ""
    private var cityName: String = ""
    private var fallbackTitle: String = "Salat Time"
    private var fallbackBody: String = "حيّ على الصلاة"
    private var isPreAlert: Boolean = false

    private lateinit var clockView: TextView
    private lateinit var dateView: TextView
    private lateinit var titleView: TextView
    private lateinit var subtitleView: TextView
    private lateinit var silenceButton: TextView
    private lateinit var hintView: TextView
    private lateinit var rippleView: AdhanRippleView

    private val clockHandler = Handler(Looper.getMainLooper())
    private val clockRunnable = object : Runnable {
        override fun run() {
            updateClockAndDate()
            clockHandler.postDelayed(this, 1_000L)
        }
    }

    private var receiverRegistered = false
    private var screenOffRegistered = false
    private var createdElapsedMs: Long = 0L

    private val dismissReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == AdhanPlayer.ACTION_DISMISS_UI) {
                finishCleanly()
            }
        }
    }

    private val screenOffReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == Intent.ACTION_SCREEN_OFF) {
                // Physical Power/Shut button pressed while Adhan screen is visible -> silence immediately.
                if (SystemClock.elapsedRealtime() - createdElapsedMs >= 800L) {
                    silenceAndDismiss()
                }
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        requestWindowFeature(Window.FEATURE_NO_TITLE)
        super.onCreate(savedInstanceState)
        createdElapsedMs = SystemClock.elapsedRealtime()

        configureLockScreenWindow()
        extractIntentExtras(intent)
        setContentView(buildContentView())
        applyTexts()
        updateClockAndDate()

        val filter = IntentFilter(AdhanPlayer.ACTION_DISMISS_UI)
        ContextCompat.registerReceiver(
            this,
            dismissReceiver,
            filter,
            ContextCompat.RECEIVER_NOT_EXPORTED
        )
        receiverRegistered = true

        val screenOffFilter = IntentFilter(Intent.ACTION_SCREEN_OFF)
        ContextCompat.registerReceiver(
            this,
            screenOffReceiver,
            screenOffFilter,
            ContextCompat.RECEIVER_EXPORTED
        )
        screenOffRegistered = true

        clockHandler.post(clockRunnable)
        rippleView.startAnimations()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        createdElapsedMs = SystemClock.elapsedRealtime()
        setIntent(intent)
        extractIntentExtras(intent)
        applyTexts()
        updateClockAndDate()
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val code = event.keyCode
        val isStopKey = code == KeyEvent.KEYCODE_VOLUME_UP ||
            code == KeyEvent.KEYCODE_VOLUME_DOWN ||
            code == KeyEvent.KEYCODE_VOLUME_MUTE ||
            code == KeyEvent.KEYCODE_POWER ||
            code == KeyEvent.KEYCODE_HEADSETHOOK ||
            code == KeyEvent.KEYCODE_MEDIA_STOP
        if (isStopKey) {
            if (event.action == KeyEvent.ACTION_DOWN) {
                silenceAndDismiss()
            }
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_UP ||
            keyCode == KeyEvent.KEYCODE_VOLUME_DOWN ||
            keyCode == KeyEvent.KEYCODE_VOLUME_MUTE ||
            keyCode == KeyEvent.KEYCODE_BACK
        ) {
            silenceAndDismiss()
            return true
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun onResume() {
        super.onResume()
        isVisible = true
    }

    override fun onPause() {
        isVisible = false
        super.onPause()
    }

    override fun onDestroy() {
        isVisible = false
        clockHandler.removeCallbacks(clockRunnable)
        if (::rippleView.isInitialized) {
            rippleView.stopAnimations()
        }
        if (receiverRegistered) {
            try {
                unregisterReceiver(dismissReceiver)
            } catch (_: Exception) {
            }
            receiverRegistered = false
        }
        if (screenOffRegistered) {
            try {
                unregisterReceiver(screenOffReceiver)
            } catch (_: Exception) {
            }
            screenOffRegistered = false
        }
        super.onDestroy()
    }

    private fun configureLockScreenWindow() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        @Suppress("DEPRECATION")
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_ALLOW_LOCK_WHILE_SCREEN_ON
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            @Suppress("DEPRECATION")
            window.statusBarColor = Color.parseColor("#050908")
            @Suppress("DEPRECATION")
            window.navigationBarColor = Color.parseColor("#050908")
        }
    }

    private fun extractIntentExtras(src: Intent?) {
        if (src == null) return
        notificationId = src.getIntExtra("notificationId", 4190)
        language = src.getStringExtra("language") ?: "en"
        prayerNameEn = src.getStringExtra("prayerNameEn") ?: ""
        prayerNameAr = src.getStringExtra("prayerNameAr") ?: ""
        formattedTime = src.getStringExtra("formattedTime") ?: ""
        cityName = src.getStringExtra("cityName") ?: ""
        fallbackTitle = src.getStringExtra("title") ?: "Salat Time"
        fallbackBody = src.getStringExtra("body") ?: "حيّ على الصلاة"
        isPreAlert = src.getBooleanExtra("isPreAlert", false)
    }

    private fun buildContentView(): View {
        val root = FrameLayout(this).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(Color.parseColor("#050908"))
        }

        // Ambient Sakinah OLED emerald + warm gold radial glow background.
        root.addView(
            AmbientGlowView(this).apply {
                layoutParams = FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.MATCH_PARENT,
                    FrameLayout.LayoutParams.MATCH_PARENT
                )
            }
        )

        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(54), dp(24), dp(42))
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        }

        // Upper center: large thin digital clock + date line.
        val topBlock = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        clockView = TextView(this).apply {
            setTextColor(Color.parseColor("#F7FAF8"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 76f)
            typeface = Typeface.create("sans-serif-thin", Typeface.NORMAL)
            letterSpacing = 0.04f
            gravity = Gravity.CENTER
            includeFontPadding = false
        }
        topBlock.addView(clockView)

        dateView = TextView(this).apply {
            setTextColor(Color.parseColor("#B8CFC4"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            typeface = Typeface.create("sans-serif-light", Typeface.NORMAL)
            gravity = Gravity.CENTER
            setPadding(0, dp(8), 0, 0)
        }
        topBlock.addView(dateView)

        column.addView(topBlock)

        // Center: expanding translucent concentric ripples + rocking icon.
        rippleView = AdhanRippleView(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                0,
                1f
            ).apply {
                topMargin = dp(12)
                bottomMargin = dp(12)
            }
        }
        column.addView(rippleView)

        // Lower area: prayer title, subtitle, wide light pill Silence button.
        val bottomBlock = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        titleView = TextView(this).apply {
            setTextColor(Color.parseColor("#F7FAF8"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            gravity = Gravity.CENTER
            maxLines = 2
        }
        bottomBlock.addView(titleView)

        subtitleView = TextView(this).apply {
            setTextColor(Color.parseColor("#A7C4B7"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
            gravity = Gravity.CENTER
            setPadding(0, dp(6), 0, dp(26))
            maxLines = 2
        }
        bottomBlock.addView(subtitleView)

        val pillShape = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dp(999).toFloat()
            setColor(Color.parseColor("#E8EFEA"))
        }
        val pillBackground = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            RippleDrawable(
                ColorStateList.valueOf(Color.parseColor("#33154D3A")),
                pillShape,
                null
            )
        } else {
            pillShape
        }

        silenceButton = TextView(this).apply {
            setTextColor(Color.parseColor("#07140F"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 19f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            gravity = Gravity.CENTER
            background = pillBackground
            isClickable = true
            isFocusable = true
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                elevation = dp(6).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(62)
            ).apply {
                leftMargin = dp(8)
                rightMargin = dp(8)
            }
            setOnClickListener { silenceAndDismiss() }
        }
        bottomBlock.addView(silenceButton)

        hintView = TextView(this).apply {
            setTextColor(Color.parseColor("#6E8C7E"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            gravity = Gravity.CENTER
            setPadding(0, dp(14), 0, 0)
        }
        bottomBlock.addView(hintView)

        column.addView(bottomBlock)
        root.addView(column)
        return root
    }

    private fun applyTexts() {
        val isArabic = language == "ar"

        val primaryTitle = when {
            isPreAlert -> fallbackTitle
            prayerNameEn.isNotBlank() && prayerNameAr.isNotBlank() -> {
                if (isArabic) "أذان $prayerNameAr • $prayerNameEn"
                else "$prayerNameEn • أذان $prayerNameAr"
            }
            else -> fallbackTitle
        }

        val secondarySubtitle = when {
            isPreAlert -> fallbackBody
            cityName.isNotBlank() -> {
                if (formattedTime.isNotBlank()) "حيّ على الصلاة • $cityName ($formattedTime)"
                else "حيّ على الصلاة • $cityName"
            }
            else -> fallbackBody
        }

        titleView.text = primaryTitle
        subtitleView.text = secondarySubtitle
        silenceButton.text = if (isArabic) "إيقاف الأذان" else "Silence"
        hintView.text = if (isArabic) {
            "أو اضغط زر الصوت أو زر الإغلاق لإيقاف الأذان"
        } else {
            "Or press Volume or Power button to silence"
        }
    }

    private fun updateClockAndDate() {
        val now = Date()
        val timeFormat = SimpleDateFormat("HH:mm", Locale.US)
        clockView.text = timeFormat.format(now)

        val dateFormat = if (language == "ar") {
            SimpleDateFormat("EEEE d MMMM", Locale.forLanguageTag("ar"))
        } else {
            SimpleDateFormat("MMM dd EEEE", Locale.ENGLISH)
        }
        dateView.text = dateFormat.format(now)
    }

    private fun silenceAndDismiss() {
        AdhanPlayer.stop(applicationContext, notificationId)
        finishCleanly()
    }

    private fun finishCleanly() {
        if (!isFinishing && !isDestroyed) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                finishAndRemoveTask()
            } else {
                finish()
            }
        }
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).toInt()

    /** Pure black OLED canvas with centered soft radial emerald & warm gold glow. */
    private class AmbientGlowView(context: Context) : View(context) {
        private val emeraldPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val goldPaint = Paint(Paint.ANTI_ALIAS_FLAG)

        override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
            super.onSizeChanged(w, h, oldw, oldh)
            if (w <= 0 || h <= 0) return
            val cx = w * 0.5f
            val cy = h * 0.48f
            val emeraldRadius = min(w, h) * 0.72f
            emeraldPaint.shader = RadialGradient(
                cx,
                cy,
                emeraldRadius,
                intArrayOf(
                    Color.parseColor("#B0154D3A"),
                    Color.parseColor("#55154D3A"),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.48f, 1f),
                Shader.TileMode.CLAMP
            )

            val goldRadius = min(w, h) * 0.36f
            goldPaint.shader = RadialGradient(
                cx,
                cy,
                goldRadius,
                intArrayOf(
                    Color.parseColor("#38D4AF37"),
                    Color.parseColor("#14D4AF37"),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.5f, 1f),
                Shader.TileMode.CLAMP
            )
        }

        override fun onDraw(canvas: Canvas) {
            canvas.drawColor(Color.parseColor("#050908"))
            canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), emeraldPaint)
            canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), goldPaint)
        }
    }

    /** Expanding concentric emerald/gold ripples + gently rocking mosque/bell medallion. */
    private class AdhanRippleView(context: Context) : View(context) {
        private var ripplePhase = 0f
        private var rockPhase = 0f

        private var rippleAnimator: ValueAnimator? = null
        private var rockAnimator: ValueAnimator? = null

        private val rippleFillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
        }
        private val rippleStrokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2.5f * resources.displayMetrics.density
        }
        private val coreFillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
            color = Color.parseColor("#123C2D")
        }
        private val coreRingPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2f * resources.displayMetrics.density
            color = Color.parseColor("#99D4AF37")
        }
        private val iconPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL
            color = Color.parseColor("#F5E6B3")
        }
        private val iconPath = Path()
        private val domeRect = RectF()

        fun startAnimations() {
            stopAnimations()
            rippleAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
                duration = 2_600L
                repeatCount = ValueAnimator.INFINITE
                interpolator = LinearInterpolator()
                addUpdateListener { anim ->
                    ripplePhase = anim.animatedValue as Float
                    invalidate()
                }
                start()
            }
            rockAnimator = ValueAnimator.ofFloat(0f, (2.0 * PI).toFloat()).apply {
                duration = 1_500L
                repeatCount = ValueAnimator.INFINITE
                interpolator = LinearInterpolator()
                addUpdateListener { anim ->
                    rockPhase = anim.animatedValue as Float
                }
                start()
            }
        }

        fun stopAnimations() {
            rippleAnimator?.cancel()
            rippleAnimator = null
            rockAnimator?.cancel()
            rockAnimator = null
        }

        override fun onDetachedFromWindow() {
            stopAnimations()
            super.onDetachedFromWindow()
        }

        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            val w = width.toFloat()
            val h = height.toFloat()
            if (w <= 0f || h <= 0f) return

            val cx = w * 0.5f
            val cy = h * 0.5f
            val maxRadius = min(w, h) * 0.44f
            val coreRadius = min(maxRadius * 0.34f, 48f * resources.displayMetrics.density)

            // Draw 3 smooth expanding concentric translucent ripples.
            for (i in 0 until 3) {
                val p = (ripplePhase + i / 3f) % 1f
                val radius = coreRadius + (maxRadius - coreRadius) * p
                val fade = (1f - p) * (1f - p)
                val fillAlpha = (fade * 72f).toInt().coerceIn(0, 255)
                val strokeAlpha = (fade * 145f).toInt().coerceIn(0, 255)

                rippleFillPaint.color = Color.argb(fillAlpha, 26, 122, 90)
                rippleStrokePaint.color = if (i == 1) {
                    Color.argb((strokeAlpha * 0.7f).toInt(), 212, 175, 55)
                } else {
                    Color.argb(strokeAlpha, 52, 184, 134)
                }

                canvas.drawCircle(cx, cy, radius, rippleFillPaint)
                canvas.drawCircle(cx, cy, radius, rippleStrokePaint)
            }

            // Inner glowing medallion.
            canvas.drawCircle(cx, cy, coreRadius, coreFillPaint)
            canvas.drawCircle(cx, cy, coreRadius, coreRingPaint)

            // Rocking mosque/bell silhouette icon in center.
            val angleDeg = (sin(rockPhase.toDouble()) * 11.0).toFloat()
            canvas.save()
            canvas.rotate(angleDeg, cx, cy)
            drawBellSilhouette(canvas, cx, cy, coreRadius * 0.54f)
            canvas.restore()
        }

        private fun drawBellSilhouette(canvas: Canvas, cx: Float, cy: Float, r: Float) {
            iconPath.reset()
            // Top finial / crescent knob.
            canvas.drawCircle(cx, cy - r * 0.88f, r * 0.14f, iconPaint)

            // Classic dome / bell silhouette body.
            domeRect.set(cx - r * 0.62f, cy - r * 0.72f, cx + r * 0.62f, cy + r * 0.52f)
            iconPath.moveTo(cx - r * 0.82f, cy + r * 0.56f)
            iconPath.cubicTo(
                cx - r * 0.64f, cy + r * 0.36f,
                cx - r * 0.62f, cy - r * 0.68f,
                cx, cy - r * 0.74f
            )
            iconPath.cubicTo(
                cx + r * 0.62f, cy - r * 0.68f,
                cx + r * 0.64f, cy + r * 0.36f,
                cx + r * 0.82f, cy + r * 0.56f
            )
            iconPath.close()
            canvas.drawPath(iconPath, iconPaint)

            // Rounded rim bar.
            val rimRect = RectF(cx - r * 0.86f, cy + r * 0.48f, cx + r * 0.86f, cy + r * 0.64f)
            canvas.drawRoundRect(rimRect, r * 0.08f, r * 0.08f, iconPaint)

            // Bottom clapper dot.
            canvas.drawCircle(cx, cy + r * 0.80f, r * 0.16f, iconPaint)
        }
    }
}
