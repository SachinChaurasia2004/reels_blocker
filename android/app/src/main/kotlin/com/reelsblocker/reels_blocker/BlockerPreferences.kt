package com.reelsblocker.reels_blocker

import android.content.Context
import android.content.SharedPreferences

object BlockerPreferences {

    private const val PREF_NAME = "reels_blocker_prefs"
    private const val KEY_BLOCKING_ENABLED = "blocking_enabled"

    private fun getPrefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)

    fun setBlockingEnabled(context: Context, enabled: Boolean) {
        getPrefs(context).edit().putBoolean(KEY_BLOCKING_ENABLED, enabled).apply()
    }

    fun isBlockingEnabled(context: Context): Boolean =
        getPrefs(context).getBoolean(KEY_BLOCKING_ENABLED, false)
}