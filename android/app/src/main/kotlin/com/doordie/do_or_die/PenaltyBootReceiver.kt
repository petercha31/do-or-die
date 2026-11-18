package com.doordie.do_or_die

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * 재부팅이나 앱 업데이트 뒤에 저장된 패널티가 있으면 통제 서비스를 다시 켠다.
 */
class PenaltyBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        when (intent?.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            ACTION_QUICKBOOT,
            ACTION_HTC_QUICKBOOT,
            -> PenaltyControlService.startIfActive(context)
        }
    }

    companion object {
        private const val ACTION_QUICKBOOT = "android.intent.action.QUICKBOOT_POWERON"
        private const val ACTION_HTC_QUICKBOOT = "com.htc.intent.action.QUICKBOOT_POWERON"
    }
}
