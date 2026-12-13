package bd.howlader.staff_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.io.File

/**
 * Restarts [LocationTrackingService] after a device reboot if the user was
 * on duty when the phone shut down. The "on duty" flag is a file marker
 * written by the method channel when duty starts and removed on duty end.
 */
class TrackingBootReceiver : BroadcastReceiver() {

    companion object {
        const val DUTY_FLAG_FILE = "on_duty_flag"

        /** [stopAtMs]: when tracking must stop (FR-M-118); 0 = not known. */
        fun setOnDuty(context: Context, onDuty: Boolean, stopAtMs: Long = 0L) {
            val file = File(context.filesDir, DUTY_FLAG_FILE)
            if (onDuty) {
                file.writeText(if (stopAtMs > 0L) stopAtMs.toString() else "1")
            } else {
                file.delete()
            }
        }

        fun stopAt(context: Context): Long = try {
            TrackingStates.stopAtOf(File(context.filesDir, DUTY_FLAG_FILE).readText())
        } catch (e: Exception) {
            0L
        }

        /**
         * On duty: the flag is there and its stop time has not passed. Past it, the flag is removed here, so a
         * reboot or a wake push after the shift never starts tracking again (FR-M-118, CLAUDE.md §2.6).
         */
        fun isOnDuty(context: Context): Boolean {
            val file = File(context.filesDir, DUTY_FLAG_FILE)
            if (!file.exists()) return false
            if (TrackingStates.pastStop(System.currentTimeMillis(), stopAt(context))) {
                file.delete()
                return false
            }
            return true
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return

        // L4: nothing here may crash at boot. Android 14+ refuses a location foreground service without the
        // permission (12+ from the background in some cases); [LocationTrackingService.start] records that, and
        // anything else is caught here.
        try {
            if (!isOnDuty(context)) return

            // FR-M-090: the phone restarted during duty; reported before the service starts (which says service_started).
            val boot = intent.action == Intent.ACTION_BOOT_COMPLETED
            if (boot) {
                LocationTrackingService.recordState(context, LocationTrackingService.currentStateEvent(context, TrackingStates.BOOT))
            }

            // Restart the native location service with default strings.
            // The Flutter engine will update the notification text when it starts.
            LocationTrackingService.start(context, "On duty", "Location is being tracked", if (boot) "boot" else "app_updated")
        } catch (e: Exception) {
            android.util.Log.w("TrackingBootReceiver", "restart after boot failed: ${e.javaClass.simpleName}")
        }
    }
}
