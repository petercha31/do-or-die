package com.doordie.do_or_die

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * 프로세스가 죽은 뒤 예약된 알람으로 통제 서비스를 다시 켠다.
 */
class PenaltyRestartReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        PenaltyControlService.startIfActive(context)
    }
}
