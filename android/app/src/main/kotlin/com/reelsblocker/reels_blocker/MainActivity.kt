package com.reelsblocker.reels_blocker

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.reelsblocker.app/blocker"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAccessibilityEnabled" ->
                        result.success(isAccessibilityServiceEnabled())

                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    }

                    "isOverlayPermissionGranted" ->
                        result.success(Settings.canDrawOverlays(this))

                    "openOverlaySettings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                        )
                        result.success(true)
                    }

                    "enableBlocking" -> {
                        BlockerPreferences.setBlockingEnabled(this, true)
                        result.success(true)
                    }

                    "disableBlocking" -> {
                        BlockerPreferences.setBlockingEnabled(this, false)
                        result.success(true)
                    }

                    "isBlockingActive" ->
                        result.success(BlockerPreferences.isBlockingEnabled(this))

                    else -> result.notImplemented()
                }
            }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val prefString = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false

        val colonSplitter = TextUtils.SimpleStringSplitter(':')
        colonSplitter.setString(prefString)
        val target = "$packageName/${packageName}.ReelsBlockerAccessibilityService"

        while (colonSplitter.hasNext()) {
            if (colonSplitter.next().equals(target, ignoreCase = true)) return true
        }
        return false
    }
}