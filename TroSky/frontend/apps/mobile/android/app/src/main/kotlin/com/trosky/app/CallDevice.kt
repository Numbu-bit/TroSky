package com.trosky.app

import android.content.Context
import android.content.Intent
import android.os.PowerManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * What the phone does during a call besides its sound
 * (lib/calls/data/call_device.dart): runs [CallService], and turns the
 * screen off at the ear.
 */
class CallDevice(private val context: Context) {
    private var atEar: PowerManager.WakeLock? = null

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "begin" -> begin(call.argument("title") ?: "", call.argument("text") ?: "")
                "atEar" -> setAtEar(call.arguments == true)
                "end" -> end()
                else -> return result.notImplemented()
            }
            result.success(null)
        } catch (error: RuntimeException) {
            // Android refuses the service when the app isn't open, or
            // without the microphone's permission.
            result.error("CALL_DEVICE", error.javaClass.simpleName, null)
        }
    }

    private fun begin(title: String, text: String) {
        // Not startForegroundService: Android closes the whole app when such
        // a service stops before its notification is up, which is what a call
        // hung up at once does. The app is open here, so this one may start.
        context.startService(
            Intent(context, CallService::class.java)
                .putExtra(CallService.TITLE, title)
                .putExtra(CallService.TEXT, text),
        )
    }

    private fun setAtEar(on: Boolean) {
        if (!on) {
            atEar?.takeIf { it.isHeld }?.release()
            atEar = null
            return
        }
        if (atEar != null) return
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val level = PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK
        if (!power.isWakeLockLevelSupported(level)) return
        atEar = power.newWakeLock(level, "trosky:call").apply {
            setReferenceCounted(false)
            // Longer than any call, in case the end is never heard.
            acquire(LONGEST_CALL_MS)
        }
    }

    fun end() {
        setAtEar(false)
        context.stopService(Intent(context, CallService::class.java))
    }

    companion object {
        const val CHANNEL = "com.trosky.app/call"
        private const val LONGEST_CALL_MS = 15 * 60 * 1000L
    }
}
