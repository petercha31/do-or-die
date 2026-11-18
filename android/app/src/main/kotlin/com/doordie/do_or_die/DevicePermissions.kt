package com.doordie.do_or_die

import android.app.AlarmManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.content.ContextCompat

object DevicePermissions {
    fun status(context: Context): Map<String, Boolean> {
        return mapOf(
            "usageAccess" to PenaltyControlService.hasUsageAccess(context),
            "overlay" to Settings.canDrawOverlays(context),
            "camera" to (
                ContextCompat.checkSelfPermission(context, android.Manifest.permission.CAMERA) ==
                    PackageManager.PERMISSION_GRANTED
                ),
            "exactAlarm" to canScheduleExactAlarm(context),
            "batteryUnrestricted" to isBatteryUnrestricted(context),
        )
    }

    private fun isBatteryUnrestricted(context: Context): Boolean {
        val power = context.getSystemService(PowerManager::class.java) ?: return false
        return power.isIgnoringBatteryOptimizations(context.packageName)
    }

    private fun canScheduleExactAlarm(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return true
        }
        val alarm = context.getSystemService(AlarmManager::class.java) ?: return false
        return alarm.canScheduleExactAlarms()
    }
}
