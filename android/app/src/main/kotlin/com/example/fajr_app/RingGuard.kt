package com.example.fajr_app

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.Settings
import android.util.Log
import com.gdelataillade.alarm.alarm.AlarmService
import com.gdelataillade.alarm.services.AlarmRingingLiveData
import com.gdelataillade.alarm.services.VibrationService
import java.util.Timer

/**
 * Looks after an alarm that rings while the phone is in use.
 *
 * Android opens the alarm screen by itself only when the phone is locked or its
 * screen is off. Otherwise it shows a notification, so this opens the screen,
 * if the user allowed "Appear on top", and goes back afterwards.
 *
 * During a call the sound is held back: the phone buzzes now and then, and the
 * adhan continues when the call ends. The alarm library has no pause, so its
 * player is reached by name and silenced. If a later version of the library
 * names things differently, the alarm simply sounds during a call as before.
 * Whatever goes wrong here must end in sound, never in silence.
 */
object RingGuard {
    private const val TAG = "RingGuard"
    private const val CHECK_EVERY_MS = 1_000L
    private const val BUZZ_EVERY_MS = 20_000L
    private const val LONGEST_HOLD_MS = 30 * 60_000L
    private const val CHECKS_AFTER_CALL = 2

    private lateinit var app: Application
    private val handler = Handler(Looper.getMainLooper())
    private var front: Activity? = null // our own screen, when it is in front
    private var openedOverOtherApp = false

    /** Told whenever [isQuiet] changes. */
    var onQuietChanged: ((Boolean) -> Unit)? = null

    /** True while a call holds back the sound. */
    val isQuiet: Boolean get() = held != null

    private class Held(val id: Int, val player: MediaPlayer, val position: Int) {
        val since = SystemClock.elapsedRealtime()
        var lastBuzz = 0L
        var checksWithoutCall = 0
    }

    private var held: Held? = null
    private var wakeLock: PowerManager.WakeLock? = null

    fun start(application: Application) {
        app = application
        app.registerActivityLifecycleCallbacks(FrontWatcher)
        AlarmRingingLiveData.instance.observeForever { ringing ->
            if (ringing == true) onRinging() else onEnded()
        }
    }

    private fun onRinging() {
        openScreen()
        check()
    }

    private fun onEnded() {
        handler.removeCallbacksAndMessages(null)
        forget()
        if (openedOverOtherApp) {
            openedOverOtherApp = false
            // Back to the call, or whatever was on the screen before.
            front?.moveTaskToBack(true)
        }
    }

    // ---------------- Screen ----------------

    private fun openScreen() {
        if (front != null) return // already there
        val power = app.getSystemService(Context.POWER_SERVICE) as PowerManager
        if (!power.isInteractive) return // Android opens it by itself
        if (!Settings.canDrawOverlays(app)) return
        try {
            val intent = app.packageManager.getLaunchIntentForPackage(app.packageName) ?: return
            app.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            openedOverOtherApp = true
        } catch (e: Exception) {
            Log.e(TAG, "Could not open the alarm screen", e)
        }
    }

    // ---------------- Calls ----------------

    private val checkAgain = Runnable { check() }

    /** Once a second while an alarm rings. */
    private fun check() {
        handler.removeCallbacks(checkAgain)
        val id = AlarmService.ringingAlarmIds.firstOrNull()
        if (id == null) {
            forget()
            return
        }
        if (held != null && held?.id != id) forget()

        val inCall = isInCall()
        val current = held
        if (current == null) {
            if (inCall) hold(id)
        } else if (!inCall) {
            // Switching between two calls looks like the end for a moment.
            current.checksWithoutCall++
            if (current.checksWithoutCall >= CHECKS_AFTER_CALL) letSound(current)
        } else {
            current.checksWithoutCall = 0
            stayQuiet(current)
        }
        handler.postDelayed(checkAgain, CHECK_EVERY_MS)
    }

    private fun isInCall(): Boolean {
        val audio = app.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return when (audio.mode) {
            AudioManager.MODE_IN_CALL -> true
            // Calls in WhatsApp and similar apps. Some apps leave this mode on by
            // mistake; a real call also uses the microphone.
            AudioManager.MODE_IN_COMMUNICATION ->
                audio.activeRecordingConfigurations.isNotEmpty()
            else -> false
        }
    }

    private fun hold(id: Int) {
        try {
            val service = AlarmService.instance ?: return
            val sounds = read(service, "audioService") ?: return
            val player = (read(sounds, "mediaPlayers") as Map<*, *>)[id] as MediaPlayer

            ((read(sounds, "timers") as Map<*, *>)[id] as? Timer)?.cancel()
            val now = Held(id, player, player.currentPosition)
            held = now // first, so that any failure below brings the sound back
            player.setVolume(0f, 0f)
            // Playing on without sound keeps the alarm alive until the call ends.
            player.isLooping = true
            (read(service, "vibrationService") as? VibrationService)?.stopVibrating()

            val power = app.getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ishraq:call")
                .apply { acquire(LONGEST_HOLD_MS + 60_000L) }
            stayQuiet(now)
            onQuietChanged?.invoke(true)
        } catch (e: Exception) {
            Log.e(TAG, "Could not hold the sound during the call", e)
            held?.let { letSound(it) }
        }
    }

    private fun stayQuiet(current: Held) {
        val now = SystemClock.elapsedRealtime()
        // Another alarm is waiting for this one, or the prayer time is long past.
        if (AlarmService.queuedAlarmIds.isNotEmpty() || now - current.since > LONGEST_HOLD_MS) {
            forget()
            AlarmService.instance?.handleStopAlarmCommand(current.id)
            return
        }
        runCatching { current.player.setVolume(0f, 0f) }
        if (current.lastBuzz == 0L || now - current.lastBuzz >= BUZZ_EVERY_MS) {
            current.lastBuzz = now
            buzz()
        }
    }

    /** The call is over: continue where the sound was held. */
    private fun letSound(current: Held) {
        forget()
        val player = current.player
        runCatching { player.seekTo(current.position) }
        runCatching { player.isLooping = false }
        for (step in 1..20) {
            handler.postDelayed({
                if (held == null) runCatching { player.setVolume(step / 20f, step / 20f) }
            }, step * 150L)
        }
        val settings = app.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (settings.getBoolean("flutter.vibration_enabled", true)) {
            runCatching {
                val service = AlarmService.instance ?: return@runCatching
                (read(service, "vibrationService") as? VibrationService)
                    ?.startVibrating(longArrayOf(0, 500, 500), 1)
            }
        }
    }

    private fun forget() {
        val wasQuiet = held != null
        held = null
        runCatching { wakeLock?.takeIf { it.isHeld }?.release() }
        wakeLock = null
        if (wasQuiet) onQuietChanged?.invoke(false)
    }

    private fun buzz() {
        val vibrator = app.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        val pattern = longArrayOf(0, 400, 250, 400)
        val asAlarm = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .build()
        runCatching {
            if (Build.VERSION.SDK_INT >= 26) {
                vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1), asAlarm)
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(pattern, -1, asAlarm)
            }
        }
    }

    private fun read(owner: Any, name: String): Any? =
        owner.javaClass.getDeclaredField(name).apply { isAccessible = true }.get(owner)

    private object FrontWatcher : Application.ActivityLifecycleCallbacks {
        override fun onActivityResumed(activity: Activity) {
            if (activity is MainActivity) front = activity
        }

        override fun onActivityPaused(activity: Activity) {
            if (front === activity) front = null
        }

        override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
        override fun onActivityStarted(activity: Activity) {}
        override fun onActivityStopped(activity: Activity) {}
        override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
        override fun onActivityDestroyed(activity: Activity) {}
    }
}
