package com.doordie.do_or_die

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var cameraResult: MethodChannel.Result? = null
    private var channel: MethodChannel? = null
    private var openControlPending = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (intent?.getBooleanExtra(EXTRA_OPEN_CONTROL, false) == true) {
            openControlPending = true
        }
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "startYoutubeBlock" -> applyPenalty(PenaltyEnforcement.CODE_YOUTUBE, result)
                "stopYoutubeBlock" -> applyPenalty(PenaltyEnforcement.CODE_NONE, result)
                "applyPenalty" -> applyPenalty(call.argument<String>("code"), result)
                "consumeOpenControl" -> {
                    val pending = openControlPending
                    openControlPending = false
                    result.success(pending)
                }
                "permissionStatus" -> result.success(DevicePermissions.status(this))
                "openUsageAccessSettings" -> {
                    startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                    result.success(null)
                }
                "openOverlaySettings" -> {
                    startActivity(overlaySettingsIntent())
                    result.success(null)
                }
                "openExactAlarmSettings" -> openExactAlarmSettings(result)
                "openBatterySettings" -> openBatterySettings(result)
                "openAppSettings" -> {
                    startActivity(appSettingsIntent())
                    result.success(null)
                }
                "requestCamera" -> requestCamera(result)
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (!intent.getBooleanExtra(EXTRA_OPEN_CONTROL, false)) {
            return
        }
        openControlPending = true
        channel?.invokeMethod("openControl", null)
    }

    private fun applyPenalty(code: String?, result: MethodChannel.Result) {
        ControlPreferences.setPenalty(this, code)
        val active = ControlPreferences.penalty(this)
        val service = Intent(this, PenaltyControlService::class.java)
        if (active == PenaltyEnforcement.CODE_NONE) {
            PenaltyControlService.cancelRestart(this)
            stopService(service)
            result.success("stopped")
            return
        }
        if (!PenaltyControlService.hasUsageAccess(this)) {
            startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
            result.success("need_usage_access")
            return
        }
        if (!Settings.canDrawOverlays(this)) {
            startActivity(overlaySettingsIntent())
            result.success("need_overlay")
            return
        }
        ContextCompat.startForegroundService(this, service)
        result.success("started")
    }

    private fun openExactAlarmSettings(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            result.success("unsupported")
            return
        }
        startActivity(
            Intent(
                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                Uri.parse("package:$packageName"),
            ),
        )
        result.success(null)
    }

    private fun openBatterySettings(result: MethodChannel.Result) {
        val power = getSystemService(PowerManager::class.java)
        val unrestricted = power?.isIgnoringBatteryOptimizations(packageName) == true
        val direct = Intent(
            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
            Uri.parse("package:$packageName"),
        )
        val list = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
        try {
            startActivity(if (unrestricted) list else direct)
        } catch (_: ActivityNotFoundException) {
            startActivity(list)
        }
        result.success(null)
    }

    private fun requestCamera(result: MethodChannel.Result) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            android.Manifest.permission.CAMERA,
        ) == android.content.pm.PackageManager.PERMISSION_GRANTED
        if (granted) {
            result.success("granted")
            return
        }
        cameraResult?.success("denied")
        cameraResult = result
        requestPermissions(arrayOf(android.Manifest.permission.CAMERA), REQUEST_CAMERA)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_CAMERA) {
            return
        }
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        cameraResult?.success(if (granted) "granted" else "denied")
        cameraResult = null
    }

    private fun appSettingsIntent(): Intent {
        return Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.parse("package:$packageName"),
        )
    }

    private fun overlaySettingsIntent(): Intent {
        return Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:$packageName"),
        )
    }

    companion object {
        const val EXTRA_OPEN_CONTROL = "open_control"
        private const val CHANNEL = "do_or_die/app_block"
        private const val REQUEST_CAMERA = 4101
    }
}
