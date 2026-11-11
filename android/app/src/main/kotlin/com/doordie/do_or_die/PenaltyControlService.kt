package com.doordie.do_or_die

import android.app.AppOpsManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.view.Gravity
import android.view.WindowManager
import android.widget.TextView

/**
 * 사용 정보로 앞에 나온 앱을 보고, 막힌 앱이면 홈으로 보낸 뒤 차단 화면을 띄운다.
 */
class PenaltyControlService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val tick = object : Runnable {
        override fun run() {
            watchForeground()
            handler.postDelayed(this, POLL_INTERVAL_MS)
        }
    }
    private var overlay: TextView? = null
    private var lastHomeAt = 0L

    override fun onCreate() {
        super.onCreate()
        startInForeground()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startInForeground()
        handler.removeCallbacks(tick)
        if (ControlPreferences.penalty(this) == PenaltyEnforcement.CODE_NONE) {
            stopSelf()
            return START_NOT_STICKY
        }
        handler.post(tick)
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        hideOverlay()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?) = null

    private fun startInForeground() {
        val notification = ongoingNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun ongoingNotification(): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                getString(R.string.penalty_control_notification),
                NotificationManager.IMPORTANCE_LOW,
            )
            manager.createNotificationChannel(channel)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setContentTitle("패널티 통제 중")
            .setContentText("막힌 앱을 열면 홈으로 돌아갑니다")
            .setOngoing(true)
            .build()
    }

    private fun watchForeground() {
        val plan = PenaltyEnforcement.plan(this, ControlPreferences.penalty(this))
        if (plan.code == PenaltyEnforcement.CODE_NONE) {
            hideOverlay()
            stopSelf()
            return
        }
        val foreground = foregroundPackage()
        if (foreground == null || !PenaltyEnforcement.blocks(plan, foreground)) {
            hideOverlay()
            return
        }
        sendHome()
        showOverlay(plan.code)
    }

    private fun foregroundPackage(): String? {
        val usage = getSystemService(UsageStatsManager::class.java) ?: return null
        val now = System.currentTimeMillis()
        val events = usage.queryEvents(now - EVENT_WINDOW_MS, now)
        val resumed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_RESUMED
        } else {
            @Suppress("DEPRECATION")
            UsageEvents.Event.MOVE_TO_FOREGROUND
        }
        var latest: String? = null
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == resumed) {
                latest = event.packageName
            }
        }
        return latest
    }

    private fun sendHome() {
        val now = android.os.SystemClock.elapsedRealtime()
        if (now - lastHomeAt < HOME_INTERVAL_MS) {
            return
        }
        lastHomeAt = now
        startActivity(
            Intent(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_HOME)
                .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    private fun showOverlay(code: String) {
        val windowManager = getSystemService(WindowManager::class.java)
        val existing = overlay
        if (existing != null) {
            existing.text = blockMessage(code)
            return
        }
        val view = TextView(this).apply {
            text = blockMessage(code)
            setTextColor(Color.WHITE)
            textSize = 20f
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#F2101218"))
            setPadding(48, 48, 48, 48)
        }
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        )
        windowManager.addView(view, params)
        overlay = view
    }

    private fun hideOverlay() {
        val view = overlay ?: return
        overlay = null
        val windowManager = getSystemService(WindowManager::class.java)
        try {
            windowManager.removeView(view)
        } catch (_: IllegalArgumentException) {
            // 이미 빠져 있다.
        }
    }

    companion object {
        private const val CHANNEL_ID = "penalty_control"
        private const val NOTIFICATION_ID = 42
        private const val POLL_INTERVAL_MS = 400L
        private const val EVENT_WINDOW_MS = 5_000L
        private const val HOME_INTERVAL_MS = 800L

        fun hasUsageAccess(context: Context): Boolean {
            val appOps = context.getSystemService(AppOpsManager::class.java) ?: return false
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                @Suppress("DEPRECATION")
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
            } else {
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
            }
            return mode == AppOpsManager.MODE_ALLOWED
        }

        private fun blockMessage(code: String): String {
            return when (code) {
                PenaltyEnforcement.CODE_YOUTUBE -> "통제 중에는 유튜브를 열 수 없습니다"
                PenaltyEnforcement.CODE_SNS -> "통제 중에는 유튜브, 인스타그램, 페이스북을 열 수 없습니다"
                PenaltyEnforcement.CODE_COMMUNICATION -> "통제 중에는 허용된 앱만 열 수 있습니다"
                else -> "통제 중에는 이 앱을 열 수 없습니다"
            }
        }
    }
}
