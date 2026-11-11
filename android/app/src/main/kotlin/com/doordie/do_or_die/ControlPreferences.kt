package com.doordie.do_or_die

import android.content.Context

object ControlPreferences {
    private const val FILE = "control"
    private const val BLOCK_YOUTUBE = "block_youtube"
    private const val PENALTY = "penalty"

    fun setYoutubeBlocked(context: Context, blocked: Boolean) {
        setPenalty(
            context,
            if (blocked) PenaltyEnforcement.CODE_YOUTUBE else PenaltyEnforcement.CODE_NONE,
        )
    }

    fun isYoutubeBlocked(context: Context): Boolean {
        val code = penalty(context)
        return code == PenaltyEnforcement.CODE_YOUTUBE || code == PenaltyEnforcement.CODE_SNS
    }

    fun setPenalty(context: Context, code: String?) {
        val normalized = normalized(code)
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
            .edit()
            .putString(PENALTY, normalized)
            .putBoolean(
                BLOCK_YOUTUBE,
                normalized == PenaltyEnforcement.CODE_YOUTUBE ||
                    normalized == PenaltyEnforcement.CODE_SNS,
            )
            .apply()
    }

    fun penalty(context: Context): String {
        val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
        val stored = prefs.getString(PENALTY, null)
        if (stored != null) {
            return normalized(stored)
        }
        return if (prefs.getBoolean(BLOCK_YOUTUBE, false)) {
            PenaltyEnforcement.CODE_YOUTUBE
        } else {
            PenaltyEnforcement.CODE_NONE
        }
    }

    private fun normalized(code: String?): String {
        return when (code) {
            PenaltyEnforcement.CODE_YOUTUBE,
            PenaltyEnforcement.CODE_SNS,
            PenaltyEnforcement.CODE_COMMUNICATION,
            -> code
            else -> PenaltyEnforcement.CODE_NONE
        }
    }
}
