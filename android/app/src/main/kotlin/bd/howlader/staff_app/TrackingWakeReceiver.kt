package bd.howlader.staff_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * FR-M-091 (ADR-M52, contract 1.58.0 `tracking.wake`): restarts [LocationTrackingService] when field-api's
 * watchdog sends a data-only wake push, also while the app is not running.
 *
 * FCM delivers every message to the app as the `com.google.android.c2dm.intent.RECEIVE` broadcast (data keys are
 * intent extras); firebase_messaging's own receiver gets the same broadcast and hands it to Dart. This receiver
 * only looks at `type == tracking.wake` and acts only on duty (the duty flag file, CLAUDE.md §2.6). A high-priority
 * FCM message lets the app start a foreground service from the background; the service then reports
 * `service_started` (reason `wake`), the GPS state and a fresh point with its tracking token. When the app is
 * open as well, the Dart side does the same through the push router; a second start is harmless (the running
 * service only flushes and takes a fresh fix).
 */
class TrackingWakeReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_RECEIVE = "com.google.android.c2dm.intent.RECEIVE"
        const val TYPE_WAKE = "tracking.wake"

        /** True when this message should (re)start tracking. Pure, unit tested. */
        fun shouldStart(action: String?, type: String?, onDuty: Boolean): Boolean =
            action == ACTION_RECEIVE && type == TYPE_WAKE && onDuty
    }

    override fun onReceive(context: Context, intent: Intent) {
        val type = intent.getStringExtra("type")
        if (!shouldStart(intent.action, type, TrackingBootReceiver.isOnDuty(context))) return
        try {
            // Same default words as after a reboot; the app replaces them when it opens.
            LocationTrackingService.start(context, "On duty", "Location is being tracked", "wake")
        } catch (e: Exception) {
            // Android may still refuse a background start (normal-priority message, OEM limits); the watchdog
            // keeps its incident open and the visible tracking.alert asks the person to open the app.
            Log.w("TrackingWakeReceiver", "wake start refused: ${e.javaClass.simpleName}")
        }
    }
}
