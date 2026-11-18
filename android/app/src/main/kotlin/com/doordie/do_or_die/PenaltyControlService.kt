package com.doordie.do_or_die

import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.Notification
import android.app.PendingIntent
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
import android.os.SystemClock
import android.view.Gravity
import android.view.WindowManager
import android.widget.TextView
import androidx.core.content.ContextCompat

/**
 * 사용 정보로 앞에 나온 앱을 보고, 막힌 앱이면 통제 화면으로 연다.
 * 그 화면이 앞에 오기 전에는 같은 문구의 오버레이로 막힌 앱을 가린다.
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
    private var lastOpenAt = 0L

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
        if (ControlPreferences.penalty(this) == PenaltyEnforcement.CODE_NONE) {
            cancelRestart(this)
        } else {
            scheduleRestart(this)
        }
        super.onDestroy()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        if (ControlPreferences.penalty(this) != PenaltyEnforcement.CODE_NONE) {
            scheduleRestart(this)
        }
        super.onTaskRemoved(rootIntent)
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
            .setContentText("막힌 앱을 열면 통제 화면으로 이동합니다")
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
        val freshOverlay = try {
            showOverlay()
        } catch (_: RuntimeException) {
            false
        }
        if (freshOverlay) {
            handler.post { openControlScreen() }
        } else {
            openControlScreen()
        }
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

    private fun openControlScreen() {
        val now = android.os.SystemClock.elapsedRealtime()
        if (now - lastOpenAt < OPEN_INTERVAL_MS) {
            return
        }
        lastOpenAt = now
        try {
            startActivity(
                Intent(this, MainActivity::class.java)
                    .putExtra(MainActivity.EXTRA_OPEN_CONTROL, true)
                    .putExtra("route", CONTROL_SCREEN_ROUTE)
                    .addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP,
                    ),
            )
        } catch (_: RuntimeException) {
            // 화면을 당장 못 열어도 오버레이가 같은 문구를 유지한다.
        }
    }

    private fun showOverlay(): Boolean {
        val windowManager = getSystemService(WindowManager::class.java)
        if (overlay != null) {
            return false
        }
        val view = TextView(this).apply {
            text = CONTROL_MESSAGE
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
        return true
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
        private const val OPEN_INTERVAL_MS = 800L
        private const val CONTROL_MESSAGE = "통제중입니다"
        private const val CONTROL_SCREEN_ROUTE = "/control"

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

        fun startIfActive(context: Context) {
            if (ControlPreferences.penalty(context) == PenaltyEnforcement.CODE_NONE) {
                return
            }
            try {
                ContextCompat.startForegroundService(
                    context,
                    Intent(context, PenaltyControlService::class.java),
                )
            } catch (_: RuntimeException) {
                // 백그라운드 시작이 막히면 다음 알람이나 부팅에서 다시 시도한다.
            }
        }

        fun scheduleRestart(context: Context) {
            if (ControlPreferences.penalty(context) == PenaltyEnforcement.CODE_NONE) {
                return
            }
            val alarm = context.getSystemService(AlarmManager::class.java) ?: return
            val triggerAt = SystemClock.elapsedRealtime() + RESTART_DELAY_MS
            val pending = restartPendingIntent(context)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarm.canScheduleExactAlarms()) {
                alarm.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pending)
                return
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarm.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pending)
            } else {
                alarm.setExact(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pending)
            }
        }

        fun cancelRestart(context: Context) {
            val alarm = context.getSystemService(AlarmManager::class.java) ?: return
            alarm.cancel(restartPendingIntent(context))
        }

        private fun restartPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, PenaltyRestartReceiver::class.java)
            return PendingIntent.getBroadcast(
                context,
                RESTART_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private const val RESTART_DELAY_MS = 3_000L
        private const val RESTART_REQUEST_CODE = 4202
    }
}
