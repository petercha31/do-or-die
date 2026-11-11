package com.doordie.do_or_die

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings
import android.provider.Telephony
import android.telecom.TelecomManager

/**
 * 패널티 코드가 막는 앱과, 허용 목록 패널티에서 남겨 둘 앱.
 */
object PenaltyEnforcement {
    const val CODE_NONE = "none"
    const val CODE_YOUTUBE = "youtube"
    const val CODE_SNS = "sns"
    const val CODE_COMMUNICATION = "communication"

    const val YOUTUBE = "com.google.android.youtube"
    const val INSTAGRAM = "com.instagram.android"
    const val FACEBOOK = "com.facebook.katana"
    const val KAKAOTALK = "com.kakao.talk"
    const val SYSTEM_UI = "com.android.systemui"

    private val youtubeBlocked = setOf(YOUTUBE)
    private val snsBlocked = setOf(YOUTUBE, INSTAGRAM, FACEBOOK)

    private val callUiPackages = setOf(
        "com.android.dialer",
        "com.google.android.dialer",
        "com.samsung.android.dialer",
        "com.android.incallui",
        "com.samsung.android.incallui",
        "com.android.server.telecom",
        "com.android.phone",
    )

    private val emergencyPackages = setOf(
        "com.android.emergency",
        "com.samsung.android.emergency",
        "com.sec.android.app.safetyassurance",
    )

    private val permissionControllers = setOf(
        "com.android.permissioncontroller",
        "com.google.android.permissioncontroller",
        "com.samsung.android.permissioncontroller",
    )

    fun plan(context: Context, code: String): PenaltyPlan {
        return when (code) {
            CODE_YOUTUBE -> PenaltyPlan(code = code, blockedPackages = youtubeBlocked)
            CODE_SNS -> PenaltyPlan(code = code, blockedPackages = snsBlocked)
            CODE_COMMUNICATION -> PenaltyPlan(
                code = code,
                allowedPackages = allowedPackages(context),
            )
            else -> PenaltyPlan(code = CODE_NONE)
        }
    }

    fun blocks(plan: PenaltyPlan, packageName: String): Boolean {
        val allowed = plan.allowedPackages
        if (allowed != null) {
            return packageName !in allowed
        }
        return packageName in plan.blockedPackages
    }

    private fun allowedPackages(context: Context): Set<String> {
        val packages = linkedSetOf(context.packageName, SYSTEM_UI, KAKAOTALK)
        packages += homePackages(context)
        defaultDialer(context)?.let { packages += it }
        Telephony.Sms.getDefaultSmsPackage(context)?.let { packages += it }
        packages += installedPackages(context, callUiPackages)
        packages += installedPackages(context, emergencyPackages)
        packages += capturePackages(context)
        packages += installedPackages(context, permissionControllers)
        defaultInputPackage(context)?.let { packages += it }
        return packages
    }

    private fun defaultDialer(context: Context): String? {
        val telecom = context.getSystemService(TelecomManager::class.java) ?: return null
        return telecom.defaultDialerPackage
    }

    private fun homePackages(context: Context): Set<String> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return resolvePackages(context, intent)
            .filter { it != "android" && it != context.packageName }
            .toSet()
    }

    private fun capturePackages(context: Context): Set<String> {
        return resolvePackages(context, Intent(MediaStore.ACTION_IMAGE_CAPTURE))
    }

    private fun defaultInputPackage(context: Context): String? {
        val value = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.DEFAULT_INPUT_METHOD,
        ) ?: return null
        return ComponentName.unflattenFromString(value)?.packageName
    }

    private fun installedPackages(context: Context, names: Set<String>): Set<String> {
        return names.filter { isInstalled(context, it) }.toSet()
    }

    private fun isInstalled(context: Context, packageName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                context.packageManager.getPackageInfo(packageName, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun resolvePackages(context: Context, intent: Intent): Set<String> {
        val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.queryIntentActivities(
                intent,
                PackageManager.ResolveInfoFlags.of(0),
            )
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.queryIntentActivities(intent, 0)
        }
        return resolved.map { it.activityInfo.packageName }.toSet()
    }
}

data class PenaltyPlan(
    val code: String,
    val blockedPackages: Set<String> = emptySet(),
    val allowedPackages: Set<String>? = null,
)
