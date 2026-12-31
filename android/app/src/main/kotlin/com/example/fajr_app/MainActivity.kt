package com.example.fajr_app

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "fajr_app/volume"
    private var channel: MethodChannel? = null
    private var compass: CompassStream? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        )

        compass = CompassStream(applicationContext).also {
            EventChannel(
                flutterEngine.dartExecutor.binaryMessenger,
                "ishraq/compass"
            ).setStreamHandler(it)
        }

        RingGuard.onQuietChanged = { quiet ->
            channel?.invokeMethod("quietForCall", quiet)
        }

        // Handle calls coming FROM Flutter (full-screen-intent permission).
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "isQuietForCall" -> result.success(RingGuard.isQuiet)
                "isFullScreenIntentAllowed" -> result.success(canUseFullScreenIntent())
                "openFullScreenIntentSettings" -> {
                    openFullScreenIntentSettings()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        compass?.stop()
        RingGuard.onQuietChanged = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun canUseFullScreenIntent(): Boolean {
        // Only restricted on Android 14 (API 34) and higher.
        if (Build.VERSION.SDK_INT >= 34) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            return nm.canUseFullScreenIntent()
        }
        return true
    }

    private fun openFullScreenIntentSettings() {
        if (Build.VERSION.SDK_INT >= 34) {
            try {
                val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                intent.data = Uri.parse("package:$packageName")
                startActivity(intent)
            } catch (e: Exception) {
                // Fallback: open the app's notification settings.
                val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                intent.putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                startActivity(intent)
            }
        }
    }

    // Forward volume key presses to Flutter (used to dismiss a ringing alarm).
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_UP ||
            keyCode == KeyEvent.KEYCODE_VOLUME_DOWN
        ) {
            channel?.invokeMethod("volumeButtonPressed", null)
        }
        return super.onKeyDown(keyCode, event)
    }
}
