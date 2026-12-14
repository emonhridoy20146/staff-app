package bd.howlader.staff_app

import android.app.*
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.*
import java.util.concurrent.TimeUnit

class LocationTrackingService : Service() {

    companion object {
        /** FR-M-132: default importance without sound, so it sits in the status bar (the old LOW "duty_tracking"
         *  channel was filed under "Silent" and easily missed). A channel's importance can't change once made. */
        const val CHANNEL_ID = "duty_status"
        private const val OLD_CHANNEL_ID = "duty_tracking"
        const val CHANNEL_ID_WARNING = "duty_tracking_warning"
        const val NOTIFICATION_ID = 7701
        const val POINTS_FILE = "native_location_points.jsonl"
        /** FR-M-090: location state events waiting for upload (JSON lines, `LocationStateEvent`). */
        const val STATES_FILE = "native_location_states.jsonl"
        /** FR-M-090: the repeating "GPS বন্ধ" alert, apart from the ongoing duty notification. */
        const val GPS_ALERT_NOTIFICATION_ID = 7702
        /** Extra on the launch intent: open the one-tap "turn on location" dialog (MainActivity). */
        const val EXTRA_APP_ACTION = "howlader_action"
        const val ACTION_ENABLE_GPS = "enable_gps"
        private const val PREFS_NAME = "tracking_prefs"
        private const val MIN_INTERVAL_MS = 15_000L
        private const val MIN_DISTANCE_M = 10f
        private const val UPLOAD_INTERVAL_MS = 120_000L
        private const val GPS_CHECK_INTERVAL_MS = 10_000L
        private const val HEARTBEAT_CHECK_MS = 60_000L
        /** "Marked running" flag: set while the service runs, cleared by an orderly stop (killed-service detection). */
        private const val PREF_RUNNING = "service_running"
        private const val PREF_PERMISSION = "last_permission"
        /** FR-M-132: what the ongoing notification shows (see [DutyStatus]). */
        private const val PREF_SINCE_MS = "duty_since_ms"
        private const val PREF_LAST_SENT_MS = "last_sent_ms"
        private const val PREF_WAITING = "waiting_sync"
        private const val PREF_LABELS = "status_labels"

        /** FR-M-141: batches (or single points) the server refused for good (400), kept with the reason, never
         *  retried and never deleted without a trace (JSON lines: the buffered point plus `_why`). */
        const val REJECTED_FILE = "native_location_points_rejected.jsonl"
        /** FR-M-141 (M2): the batch being sent right now; back into the buffer if the process dies mid-upload. */
        private const val INFLIGHT_FILE = "native_location_points_inflight.jsonl"
        /** FR-M-141 (M1): points the server refused as "not on duty yet" in this pass; back into the buffer after it. */
        private const val DEFER_FILE = "native_location_points_deferred.jsonl"
        /** FR-M-141 (M2): points the app has read but not yet confirmed as saved in its own database. */
        private const val CLAIM_FILE = "native_location_points_claimed.jsonl"
        /** FR-M-141: a short local log of what happened to points (dropped oldest, set aside). Last 200 lines. */
        const val LOG_FILE = "native_tracking_log.txt"
        /** FR-M-090: state events the server refused with 400, kept with the reason (JSON lines plus `_why`), never
         *  retried and never deleted without a trace; the newest [TrackingStates.MAX_EVENTS_KEPT] are kept. */
        const val STATES_REJECTED_FILE = "native_location_states_rejected.jsonl"
        private const val PREF_STATES_SET_ASIDE = "states_set_aside"
        private const val PREF_SET_ASIDE = "points_set_aside"
        private const val PREF_DROPPED = "points_dropped"
        private const val PREF_COUNTS_DATE = "points_counts_date"
        /** FR-M-141 (M1): the business date for which the app said the work-in is on the server. */
        private const val PREF_WORKIN_DATE = "workin_confirmed_date"
        private const val PREF_HOLD_DATE = "workin_hold_date"
        private const val PREF_HOLD_SINCE = "workin_hold_since_ms"

        /**
         * FR-M-141 (M2): one lock for every read or write of the point files — the service's location callback (main
         * thread), its upload thread and MainActivity (the app importing points). Before, the upload read then
         * emptied the file while a new point was appended unlocked, and that point was lost.
         */
        private val pointsLock = Any()

        /** One upload pass at a time (timer, GPS back on, start, stop, the app's word may overlap). */
        private val uploadLock = Any()

        private fun linesOf(file: File): List<String> =
            if (file.exists()) file.readLines().filter { it.isNotBlank() } else emptyList()

        private fun writeLines(file: File, lines: List<String>) {
            if (lines.isEmpty()) file.writeText("") else file.writeText(lines.joinToString("\n") + "\n")
        }

        private fun pointsFile(context: Context, name: String) = File(context.filesDir, name)

        /** Appends one buffered point (JSON line). */
        fun appendPoint(context: Context, line: String) {
            synchronized(pointsLock) { pointsFile(context, POINTS_FILE).appendText(line + "\n") }
        }

        /**
         * Puts orphaned points back at the head of the buffer: a batch in flight or deferred when the process died,
         * and points the app claimed but never confirmed ([PointBuffer.claimStale]). Duplicates are possible (the
         * server answers DUPLICATE), losses are not.
         */
        fun recoverPoints(context: Context) {
            synchronized(pointsLock) {
                val buffer = pointsFile(context, POINTS_FILE)
                val inflight = pointsFile(context, INFLIGHT_FILE)
                val deferred = pointsFile(context, DEFER_FILE)
                val claim = pointsFile(context, CLAIM_FILE)
                val claimBack = claim.exists() && PointBuffer.claimStale(claim.lastModified(), System.currentTimeMillis())
                val back = linesOf(inflight) + linesOf(deferred) + (if (claimBack) linesOf(claim) else emptyList())
                if (back.isNotEmpty()) writeLines(buffer, back + linesOf(buffer))
                // Deleted only after the buffer holds them again.
                inflight.delete()
                deferred.delete()
                if (claimBack) claim.delete()
            }
        }

        /**
         * FR-M-141 (M2): the app reads the buffered points without removing them: they move to [CLAIM_FILE], and stay
         * there until the app confirms it saved them ([confirmClaim]). A claim not yet confirmed is handed out again.
         */
        fun claimPoints(context: Context): List<String> = synchronized(pointsLock) {
            val claim = pointsFile(context, CLAIM_FILE)
            val claimed = linesOf(claim)
            if (claimed.isNotEmpty()) return claimed
            val buffer = pointsFile(context, POINTS_FILE)
            val lines = linesOf(buffer)
            if (lines.isEmpty()) return emptyList()
            writeLines(claim, lines)
            writeLines(buffer, emptyList())
            lines
        }

        /** The app saved the [count] claimed points in its own database: they leave the phone's native files. */
        fun confirmClaim(context: Context, count: Int): Boolean = synchronized(pointsLock) {
            val claim = pointsFile(context, CLAIM_FILE)
            if (linesOf(claim).size != count) return false
            claim.delete()
            true
        }

        /** FR-M-141: what waits in the buffer, what was set aside and what was dropped today (for the Me card). */
        fun bufferStats(context: Context): Map<String, Int> {
            val buffered = synchronized(pointsLock) {
                var n = 0
                for (name in listOf(POINTS_FILE, INFLIGHT_FILE, DEFER_FILE, CLAIM_FILE)) {
                    n += try { linesOf(pointsFile(context, name)).size } catch (_: Exception) { 0 }
                }
                n
            }
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val today = PointBuffer.businessDate(System.currentTimeMillis())
            val date = prefs.getString(PREF_COUNTS_DATE, null)
            return mapOf(
                "buffered" to buffered,
                "setAside" to PointBuffer.countToday(prefs.getInt(PREF_SET_ASIDE, 0), date, today),
                "dropped" to PointBuffer.countToday(prefs.getInt(PREF_DROPPED, 0), date, today),
                "statesSetAside" to PointBuffer.countToday(prefs.getInt(PREF_STATES_SET_ASIDE, 0), date, today),
            )
        }

        /** Adds [n] to today's counter [key] (set aside / dropped). */
        private fun addToCount(context: Context, key: String, n: Int) {
            if (n <= 0) return
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val today = PointBuffer.businessDate(System.currentTimeMillis())
            val date = prefs.getString(PREF_COUNTS_DATE, null)
            val e = prefs.edit().putString(PREF_COUNTS_DATE, today)
            for (k in listOf(PREF_SET_ASIDE, PREF_DROPPED, PREF_STATES_SET_ASIDE)) {
                val now = PointBuffer.countToday(prefs.getInt(k, 0), date, today)
                e.putInt(k, if (k == key) now + n else now)
            }
            e.apply()
        }

        /** One line in the local log (and logcat): what happened to points, so nothing is lost without a trace. */
        private fun log(context: Context, message: String) {
            android.util.Log.w("LocationTracking", message)
            try {
                synchronized(pointsLock) {
                    val file = pointsFile(context, LOG_FILE)
                    writeLines(file, (linesOf(file) + "${nowIso()} $message").takeLast(200))
                }
            } catch (_: Exception) {}
        }

        /** FR-M-090: state events refused with 400 go to [STATES_REJECTED_FILE] with the reason, counted; only that
         *  batch, never a point. */
        private fun setAsideStates(context: Context, states: List<String>, why: String) {
            if (states.isEmpty()) return
            synchronized(statesLock) {
                val file = pointsFile(context, STATES_REJECTED_FILE)
                val tagged = states.map { line ->
                    try {
                        JSONObject(line).put("_why", why).toString()
                    } catch (_: Exception) {
                        JSONObject().put("raw", line).put("_why", why).toString()
                    }
                }
                writeLines(file, TrackingStates.capped(linesOf(file) + tagged))
            }
            addToCount(context, PREF_STATES_SET_ASIDE, states.size)
            log(context, "set aside ${states.size} state event(s): $why")
        }

        /** FR-M-141: points refused for good go to [REJECTED_FILE] with the reason, counted (never retried). */
        private fun setAside(context: Context, lines: List<String>, why: String) {
            if (lines.isEmpty()) return
            var overflow = 0
            synchronized(pointsLock) {
                val file = pointsFile(context, REJECTED_FILE)
                val tagged = lines.map { line ->
                    try {
                        JSONObject(line).put("_why", why).toString()
                    } catch (_: Exception) {
                        JSONObject().put("raw", line).put("_why", why).toString()
                    }
                }
                val (kept, dropped) = PointBuffer.capOldest(linesOf(file) + tagged)
                writeLines(file, kept)
                overflow = dropped
            }
            addToCount(context, PREF_SET_ASIDE, lines.size)
            log(context, "set aside ${lines.size} point(s): $why")
            if (overflow > 0) {
                addToCount(context, PREF_DROPPED, overflow)
                log(context, "set-aside file full: dropped the $overflow oldest set-aside point(s)")
            }
        }

        /** After an upload could not happen: at most [PointBuffer.MAX_POINTS_KEPT] points stay, the oldest go (counted). */
        private fun capBuffer(context: Context) {
            var dropped = 0
            synchronized(pointsLock) {
                val file = pointsFile(context, POINTS_FILE)
                val lines = linesOf(file)
                if (PointBuffer.overflow(lines.size) > 0) {
                    val (kept, n) = PointBuffer.capOldest(lines)
                    writeLines(file, kept)
                    dropped = n
                }
            }
            if (dropped == 0) return
            addToCount(context, PREF_DROPPED, dropped)
            log(context, "buffer full after failed uploads: dropped the $dropped oldest point(s)")
        }

        /**
         * FR-M-141 (M1): the app says the day's work-in is on the server ([date] = its business date; null = not yet,
         * e.g. duty ended or a break began). Until then the service keeps points on the phone (at most
         * [PointBuffer.WORK_IN_HOLD_MAX_MS]); when it comes, they go at once.
         */
        fun setWorkInConfirmed(context: Context, date: String?) {
            val e = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
            if (date == null) e.remove(PREF_WORKIN_DATE) else e.putString(PREF_WORKIN_DATE, date)
            e.apply()
            val s = instance ?: return
            if (date != null) Thread { s.uploadBufferedPoints() }.start()
        }

        /**
         * [reason] goes into `service_started.reason` (duty_start, app_open, wake, boot, …). False when Android refused
         * the start (L4: a foreground start from the background on Android 12+, or without the location permission on
         * 14+, throws): recorded as `service_stopped` instead of crashing the app or the boot receiver.
         */
        fun start(context: Context, title: String, text: String, reason: String? = null): Boolean {
            val intent = Intent(context, LocationTrackingService::class.java).apply {
                putExtra("title", title)
                putExtra("text", text)
                if (reason != null) putExtra("reason", reason)
            }
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                true
            } catch (e: Exception) {
                recordState(context, currentStateEvent(context, TrackingStates.SERVICE_STOPPED, "start refused: ${e.javaClass.simpleName}"))
                false
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, LocationTrackingService::class.java))
        }

        fun isRunning(context: Context): Boolean {
            val manager = context.getSystemService(ACTIVITY_SERVICE) as ActivityManager
            @Suppress("DEPRECATION")
            for (service in manager.getRunningServices(Int.MAX_VALUE)) {
                if (service.service.className == LocationTrackingService::class.java.name) {
                    return true
                }
            }
            return false
        }

        /** Latest running instance, so a new token can refresh the notification at once. */
        @Volatile
        private var instance: LocationTrackingService? = null

        /**
         * FR-M-077 (contract 1.49.0): the service uploads with a long-lived, points-only tracking token bound to
         * the device — never the 15-minute access token, which nothing can refresh while the app is closed.
         */
        fun storeCredentials(
            context: Context,
            apiBaseUrl: String,
            trackingToken: String,
            expiresAtMs: Long,
            deviceId: String,
            reauthText: String?,
        ) {
            val editor = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
                .putString("api_base_url", apiBaseUrl)
                .putString("tracking_token", trackingToken)
                .putLong("tracking_token_expires_at", expiresAtMs)
                .putString("device_id", deviceId)
                .putBoolean("auth_failed", false)
                .remove("access_token") // written by builds before FR-M-077
            if (!reauthText.isNullOrBlank()) editor.putString("reauth_text", reauthText)
            editor.apply()
            instance?.refreshNotification()
        }

        /**
         * FR-M-132: what the ongoing notification shows, from the app: when duty began ([sinceMs], 0 = unknown), how
         * much is waiting to sync ([waiting], null = unchanged) and the words in the app's language ([labels]).
         */
        fun updateStatus(context: Context, sinceMs: Long?, waiting: Int?, labels: Map<String, String?>?) {
            val e = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
            if (sinceMs != null) e.putLong(PREF_SINCE_MS, sinceMs)
            if (waiting != null) e.putInt(PREF_WAITING, waiting)
            if (labels != null) e.putString(PREF_LABELS, JSONObject(labels.filterValues { it != null }).toString())
            e.apply()
            instance?.let { s -> s.handler.post { s.refreshNotification() } }
        }

        /** Duty end / logout: forget the token. Buffered points stay in [POINTS_FILE]. */
        fun clearCredentials(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
                .remove("tracking_token")
                .remove("tracking_token_expires_at")
                .remove("access_token")
                .putBoolean("auth_failed", false)
                .apply()
        }

        fun isAuthFailed(context: Context): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).getBoolean("auth_failed", false)

        private val statesLock = Any()

        /**
         * FR-M-090: queues one location state event — only while on duty (CLAUDE.md §2.6: nothing about location is
         * kept off duty). The service uploads the queue with the tracking token; the app also sends it with the
         * access token when it is open ([readAndClearStates]).
         */
        fun recordState(context: Context, event: TrackingStates.StateEvent) {
            if (!TrackingBootReceiver.isOnDuty(context)) return
            try {
                synchronized(statesLock) {
                    val file = File(context.filesDir, STATES_FILE)
                    val lines = if (file.exists()) file.readLines().filter { it.isNotBlank() } else emptyList()
                    val kept = TrackingStates.capped(lines + event.toJsonLine())
                    file.writeText(kept.joinToString("\n") + "\n")
                }
            } catch (_: Exception) {}
        }

        /** Takes every queued state event out of the queue (the caller sends them, or puts them back). */
        fun takeStates(context: Context): List<String> = synchronized(statesLock) {
            val file = File(context.filesDir, STATES_FILE)
            if (!file.exists()) return emptyList()
            val lines = try { file.readLines().filter { it.isNotBlank() } } catch (_: Exception) { emptyList() }
            file.writeText("")
            lines
        }

        /** Puts events back in front of the queue after a failed upload. */
        fun restoreStates(context: Context, lines: List<String>) {
            if (lines.isEmpty()) return
            synchronized(statesLock) {
                val file = File(context.filesDir, STATES_FILE)
                val existing = if (file.exists()) file.readLines().filter { it.isNotBlank() } else emptyList()
                file.writeText(TrackingStates.capped(lines + existing).joinToString("\n") + "\n")
            }
        }

        /** Duty ended: an orderly stop, also when the service process is already gone (no killed-service report later). */
        fun markStopped(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().putBoolean(PREF_RUNNING, false).apply()
        }

        /** For MainActivity: the queued events as one JSON array, removed from the queue. */
        fun readAndClearStates(context: Context): String = "[${takeStates(context).joinToString(",")}]"

        fun nowIso(): String = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
            .apply { timeZone = TimeZone.getTimeZone("UTC") }.format(Date())

        fun permissionWire(context: Context): String {
            fun granted(p: String) = ContextCompat.checkSelfPermission(context, p) == PackageManager.PERMISSION_GRANTED
            val bg = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && granted(android.Manifest.permission.ACCESS_BACKGROUND_LOCATION)
            return TrackingStates.permissionWire(
                fine = granted(android.Manifest.permission.ACCESS_FINE_LOCATION),
                coarse = granted(android.Manifest.permission.ACCESS_COARSE_LOCATION),
                background = bg,
                sdkInt = Build.VERSION.SDK_INT,
            )
        }

        /** FR-M-144: false when only approximate location is allowed (Android 12+); null when none is allowed. */
        fun preciseWire(context: Context): Boolean? {
            fun granted(p: String) = ContextCompat.checkSelfPermission(context, p) == PackageManager.PERMISSION_GRANTED
            return TrackingStates.preciseWire(
                fine = granted(android.Manifest.permission.ACCESS_FINE_LOCATION),
                coarse = granted(android.Manifest.permission.ACCESS_COARSE_LOCATION),
            )
        }

        /** The value compared for `permission_changed`: the permission word plus approximate-only (FR-M-144). */
        fun permissionKey(context: Context): String = TrackingStates.permissionKey(permissionWire(context), preciseWire(context))

        fun isGpsOn(context: Context): Boolean = try {
            (context.getSystemService(LOCATION_SERVICE) as LocationManager).isProviderEnabled(LocationManager.GPS_PROVIDER)
        } catch (_: Exception) { true }

        fun isBatteryOptimized(context: Context): Boolean? {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
            return try {
                !(context.getSystemService(POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(context.packageName)
            } catch (_: Exception) { null }
        }

        /** The current state, for an event that reports it (gpsOn, permission, batteryOptimized). */
        fun currentStateEvent(context: Context, kind: String, reason: String? = null) = TrackingStates.StateEvent(
            at = nowIso(),
            kind = kind,
            permission = permissionWire(context),
            precise = preciseWire(context),
            gpsOn = isGpsOn(context),
            batteryOptimized = isBatteryOptimized(context),
            reason = reason,
        )
    }

    private var locationManager: LocationManager? = null
    private var wakeLock: PowerManager.WakeLock? = null
    internal val handler = Handler(Looper.getMainLooper())
    private var gpsWasOn: Boolean? = null
    private var lastPermission: String? = null
    private var lastMock = false
    private var lastPointAtMs: Long? = null
    private var lastAccuracyM: Float? = null
    private var lastGpsAlertAtMs: Long? = null
    private var started = false
    private var notifTitle = "On duty"
    private var notifText = "Location is being tracked"
    private val isoFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
        timeZone = TimeZone.getTimeZone("UTC")
    }

    private val httpClient by lazy {
        OkHttpClient.Builder()
            .connectTimeout(30, TimeUnit.SECONDS)
            .writeTimeout(30, TimeUnit.SECONDS)
            .readTimeout(30, TimeUnit.SECONDS)
            .build()
    }

    private val uploadRunnable = object : Runnable {
        override fun run() {
            Thread { uploadBufferedPoints() }.start()
            handler.postDelayed(this, UPLOAD_INTERVAL_MS)
        }
    }

    /** Set when the service stops because the shift is over (FR-M-118), not killed by Android. */
    private var shiftEnded = false

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    /** The shift is over (FR-M-118): the duty flag is already gone ([TrackingBootReceiver.isOnDuty]); stop for good. */
    private fun stopForSelf() {
        shiftEnded = true
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().putBoolean(PREF_RUNNING, false).apply()
        androidx.core.app.ServiceCompat.stopForeground(this, androidx.core.app.ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private val gpsCheckRunnable = object : Runnable {
        override fun run() {
            // FR-M-118: the app may be closed when the shift ends; the service checks the limit itself.
            if (!TrackingBootReceiver.isOnDuty(this@LocationTrackingService)) {
                stopForSelf()
                return
            }
            checkGpsAndUpdateNotification()
            checkPermission()
            maybeRepeatGpsAlert()
            handler.postDelayed(this, GPS_CHECK_INTERVAL_MS)
        }
    }

    /** FR-M-090: a standing phone gets no location updates (distance filter); one fresh fix every few minutes keeps
     *  the office's "last seen" current, so standing still is not mistaken for a dead app. */
    private val heartbeatRunnable = object : Runnable {
        override fun run() {
            if (TrackingStates.heartbeatFixDue(lastPointAtMs, System.currentTimeMillis())) requestOneFix()
            // FR-M-132: "GPS weak" and the times stay current while nothing else changes.
            refreshNotification()
            handler.postDelayed(this, HEARTBEAT_CHECK_MS)
        }
    }

    private val powerSaveReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != PowerManager.ACTION_POWER_SAVE_MODE_CHANGED) return
            val on = try { (getSystemService(POWER_SERVICE) as PowerManager).isPowerSaveMode } catch (_: Exception) { return }
            recordState(this@LocationTrackingService, currentStateEvent(
                this@LocationTrackingService,
                if (on) TrackingStates.BATTERY_SAVER_ON else TrackingStates.BATTERY_SAVER_OFF,
            ))
        }
    }

    private val gpsReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == LocationManager.PROVIDERS_CHANGED_ACTION) {
                checkGpsAndUpdateNotification()
            }
        }
    }

    private val locationListener = object : LocationListener {
        override fun onLocationChanged(location: Location) {
            onFix(location)
        }

        @Deprecated("Deprecated in Java")
        override fun onStatusChanged(provider: String?, status: Int, extras: android.os.Bundle?) {}
        override fun onProviderEnabled(provider: String) {
            checkGpsAndUpdateNotification()
            startLocationUpdates()
        }
        override fun onProviderDisabled(provider: String) {
            checkGpsAndUpdateNotification()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        createNotificationChannels()
        registerReceiver(gpsReceiver, IntentFilter(LocationManager.PROVIDERS_CHANGED_ACTION))
        try { registerReceiver(powerSaveReceiver, IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED)) } catch (_: Exception) {}
        // FR-M-090: marked running but this is a new process without an orderly stop → it was killed.
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (TrackingStates.killedDetected(prefs.getBoolean(PREF_RUNNING, false), freshProcess = true)) {
            recordState(this, currentStateEvent(this, TrackingStates.APP_KILLED_DETECTED, "service was not stopped in order"))
        }
        prefs.edit().putBoolean(PREF_RUNNING, true).apply()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // FR-M-118: past the end of the shift (+3 h) the service does not start again, whoever asks (Android's sticky
        // restart included); a foreground start must still show its notification before it stops.
        if (!TrackingBootReceiver.isOnDuty(this)) {
            try { startForegroundCompat(currentNotification()) } catch (_: Exception) {}
            stopForSelf()
            return START_NOT_STICKY
        }
        notifTitle = intent?.getStringExtra("title") ?: notifTitle
        notifText = intent?.getStringExtra("text") ?: notifText

        // L4: Android 14+ refuses a location foreground service without the location permission (and 12+ one started
        // from the background) with an exception; it crashed the app, at boot too. Now it is reported and the
        // service stops cleanly; the app starts it again when it is opened.
        try {
            startForegroundCompat(currentNotification())
        } catch (e: Exception) {
            recordState(this, currentStateEvent(this, TrackingStates.SERVICE_STOPPED, "foreground start refused: ${e.javaClass.simpleName}"))
            shiftEnded = true // not "stopped while on duty" by Android: it never ran
            getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().putBoolean(PREF_RUNNING, false).apply()
            stopSelf()
            return START_NOT_STICKY
        }

        val reason = TrackingStates.startReason(intent?.getStringExtra("reason"), intentWasNull = intent == null)
        if (!started) {
            started = true
            acquireWakeLock()
            startLocationUpdates()
            handler.postDelayed(uploadRunnable, UPLOAD_INTERVAL_MS)
            handler.postDelayed(gpsCheckRunnable, GPS_CHECK_INTERVAL_MS)
            handler.postDelayed(heartbeatRunnable, HEARTBEAT_CHECK_MS)
            // FR-M-090: report the start with the state it starts in; a GPS that is already off is said at once.
            recordState(this, currentStateEvent(this, TrackingStates.SERVICE_STARTED, reason))
            val gpsOn = isGpsEnabled()
            TrackingStates.gpsChange(null, gpsOn)?.let { recordState(this, currentStateEvent(this, it)) }
            gpsWasOn = gpsOn
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val permission = permissionKey(this)
            // A permission changed while the service was down (Android kills the app when it is taken away).
            if (TrackingStates.permissionChanged(prefs.getString(PREF_PERMISSION, null), permission)) {
                recordState(this, currentStateEvent(this, TrackingStates.PERMISSION_CHANGED))
            }
            lastPermission = permission
            prefs.edit().putString(PREF_PERMISSION, permission).apply()
            maybeRepeatGpsAlert()
        } else {
            // Already running (a wake push, the app opened): flush at once and take a fresh fix.
            requestOneFix()
        }
        Thread { uploadBufferedPoints() }.start()

        return START_STICKY
    }

    override fun onDestroy() {
        // Still on duty = not stopped by the app (Android, the battery manager or the user's settings did it).
        if (!shiftEnded) recordState(this, currentStateEvent(this, TrackingStates.SERVICE_STOPPED, "stopped while on duty"))
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().putBoolean(PREF_RUNNING, false).apply()
        super.onDestroy()
        if (instance === this) instance = null
        handler.removeCallbacks(uploadRunnable)
        handler.removeCallbacks(gpsCheckRunnable)
        handler.removeCallbacks(heartbeatRunnable)
        try { unregisterReceiver(gpsReceiver) } catch (_: Exception) {}
        try { unregisterReceiver(powerSaveReceiver) } catch (_: Exception) {}
        cancelGpsAlert()
        stopLocationUpdates()
        Thread { uploadBufferedPoints() }.start()
        releaseWakeLock()
    }

    /** The app was swiped away from recents: the service keeps running (stopWithTask=false); nothing else to do. */
    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
    }

    private fun isGpsEnabled(): Boolean {
        val lm = locationManager ?: getSystemService(LOCATION_SERVICE) as LocationManager
        return lm.isProviderEnabled(LocationManager.GPS_PROVIDER)
    }

    private fun checkGpsAndUpdateNotification() {
        val gpsOn = isGpsEnabled()
        val change = TrackingStates.gpsChange(gpsWasOn, gpsOn)
        if (gpsWasOn == gpsOn) return
        gpsWasOn = gpsOn
        // FR-M-090: the office sees "GPS switched off" apart from "not moving".
        if (change != null) recordState(this, currentStateEvent(this, change))

        refreshNotification()

        if (gpsOn) {
            cancelGpsAlert()
            startLocationUpdates()
            Thread { uploadBufferedPoints() }.start()
        } else {
            lastGpsAlertAtMs = null
            maybeRepeatGpsAlert()
        }
    }

    private fun checkPermission() {
        val now = permissionKey(this)
        if (!TrackingStates.permissionChanged(lastPermission, now)) {
            lastPermission = now
            return
        }
        lastPermission = now
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().putString(PREF_PERMISSION, now).apply()
        recordState(this, currentStateEvent(this, TrackingStates.PERMISSION_CHANGED))
        if (permissionWire(this) != TrackingStates.PERMISSION_DENIED) startLocationUpdates()
    }

    /** Tap target of the GPS alerts: the app, asked to show the one-tap "turn on location" dialog. */
    private fun enableGpsPendingIntent(): PendingIntent {
        val launch = (packageManager.getLaunchIntentForPackage(packageName) ?: Intent(this, MainActivity::class.java)).apply {
            putExtra(EXTRA_APP_ACTION, ACTION_ENABLE_GPS)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        return PendingIntent.getActivity(
            this, 2, launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /**
     * FR-M-090: while GPS stays off on duty, a high-priority alert sounds again every [TrackingStates.GPS_ALERT_EVERY_MS]
     * ("GPS বন্ধ — এখনই চালু করুন"); a tap opens the one-tap enable dialog. Stops as soon as GPS is back on.
     */
    private fun maybeRepeatGpsAlert() {
        val now = System.currentTimeMillis()
        if (!TrackingStates.gpsAlertDue(isGpsEnabled(), lastGpsAlertAtMs, now)) return
        lastGpsAlertAtMs = now
        val title = "GPS বন্ধ — এখনই চালু করুন / GPS is off — turn it on now"
        val body = "ডিউটিতে লোকেশন দরকার। চাপ দিন, এক চাপে চালু করুন।\nYou are on duty: location is needed. Tap to turn it on."
        val n = NotificationCompat.Builder(this, CHANNEL_ID_WARNING)
            .setContentTitle(title)
            .setContentText(body.substringBefore('\n'))
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(false)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setContentIntent(enableGpsPendingIntent())
            .setColor(Color.parseColor("#F44336"))
            .build()
        try {
            val nm = getSystemService(NotificationManager::class.java)
            nm.cancel(GPS_ALERT_NOTIFICATION_ID) // re-post, so it sounds again
            nm.notify(GPS_ALERT_NOTIFICATION_ID, n)
        } catch (_: Exception) {}
    }

    private fun cancelGpsAlert() {
        lastGpsAlertAtMs = null
        try { getSystemService(NotificationManager::class.java).cancel(GPS_ALERT_NOTIFICATION_ID) } catch (_: Exception) {}
    }

    /** GPS off wins (high-priority warning); otherwise the duty notification, with the "open the app" line
     *  while the server refuses the tracking token. */
    private fun currentNotification(): Notification =
        if (!isGpsEnabled()) buildWarningNotification() else buildOkNotification()

    fun refreshNotification() {
        try {
            getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, currentNotification())
        } catch (_: Exception) {}
    }

    private fun setAuthFailed(failed: Boolean) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getBoolean("auth_failed", false) == failed) return
        prefs.edit().putBoolean("auth_failed", failed).apply()
        handler.post { refreshNotification() }
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val normalChannel = NotificationChannel(
                CHANNEL_ID,
                "Duty status",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Shows while you are on duty: GPS, last location sent, items waiting to sync"
                setShowBadge(false)
                setSound(null, null)
                enableVibration(false)
            }

            val warningChannel = NotificationChannel(
                CHANNEL_ID_WARNING,
                "Location warning",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Warning when GPS is turned off during duty"
                setShowBadge(true)
                enableLights(true)
                lightColor = Color.RED
                enableVibration(true)
            }

            val nm = getSystemService(NotificationManager::class.java)
            try { nm.deleteNotificationChannel(OLD_CHANNEL_ID) } catch (_: Exception) {}
            nm.createNotificationChannel(normalChannel)
            nm.createNotificationChannel(warningChannel)
        }
    }

    private fun buildOkNotification(): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val authFailed = isAuthFailed(this)
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val reauth = prefs.getString("reauth_text", null)
            ?: "লাইভ লোকেশন পাঠানো যাচ্ছে না। অ্যাপটি একবার খুলুন। / Live location can't be sent. Please open the app once."
        // FR-M-132: on duty since, GPS state, last sent, waiting to sync.
        val sinceMs = prefs.getLong(PREF_SINCE_MS, 0L).takeIf { it > 0L }
        val status = DutyStatus.text(
            labels = statusLabels(),
            sinceMs = sinceMs,
            gps = DutyStatus.gpsOf(isGpsEnabled(), lastAccuracyM, lastPointAtMs, System.currentTimeMillis()),
            accuracyM = lastAccuracyM,
            // A point sent on an earlier duty (yesterday) is not "last sent" of this one.
            lastSentAtMs = prefs.getLong(PREF_LAST_SENT_MS, 0L).takeIf { it > 0L && (sinceMs == null || it >= sinceMs) },
            waiting = prefs.getInt(PREF_WAITING, 0),
        )
        val text = if (authFailed) reauth else status.line
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(if (authFailed) "⚠️ ${status.title}" else "✅ ${status.title}")
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(if (authFailed) "${status.big}\n$reauth" else status.big))
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setOngoing(true)
            .setContentIntent(pendingIntent)
            .setColor(Color.parseColor(if (authFailed) "#B45309" else "#4CAF50"))
            .setColorized(true)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .build()
    }

    private fun statusLabels(): DutyStatus.Labels {
        val json = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).getString(PREF_LABELS, null)
            ?: return DutyStatus.Labels(title = notifTitle, footer = notifText)
        return try {
            val o = JSONObject(json)
            DutyStatus.Labels.of(o.keys().asSequence().associateWith { k -> o.optString(k) })
        } catch (_: Exception) {
            DutyStatus.Labels(title = notifTitle, footer = notifText)
        }
    }

    private fun buildWarningNotification(): Notification {
        val gpsPending = enableGpsPendingIntent()
        return NotificationCompat.Builder(this, CHANNEL_ID_WARNING)
            .setContentTitle("⚠️ GPS বন্ধ আছে! / GPS is OFF!")
            .setContentText("লোকেশন ডাটা পাঠানো যাচ্ছে না। অনুগ্রহ করে GPS চালু করুন।")
            .setStyle(NotificationCompat.BigTextStyle()
                .bigText("লোকেশন ডাটা পাঠানো যাচ্ছে না। অনুগ্রহ করে GPS চালু করুন।\nLocation data cannot be sent. Please turn on GPS."))
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setOngoing(true)
            .setContentIntent(gpsPending)
            .setColor(Color.parseColor("#F44336"))
            .setColorized(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .build()
    }

    private fun acquireWakeLock() {
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "howlader:tracking").apply {
            acquire()
        }
    }

    private fun releaseWakeLock() {
        wakeLock?.let {
            if (it.isHeld) it.release()
        }
        wakeLock = null
    }

    private fun startLocationUpdates() {
        try {
            locationManager = getSystemService(LOCATION_SERVICE) as LocationManager
            val providers = listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)
            for (provider in providers) {
                if (locationManager?.isProviderEnabled(provider) == true) {
                    try {
                        @Suppress("MissingPermission")
                        locationManager?.requestLocationUpdates(
                            provider, MIN_INTERVAL_MS, MIN_DISTANCE_M, locationListener
                        )
                    } catch (_: SecurityException) {}
                }
            }
        } catch (_: Exception) {}
    }

    private fun stopLocationUpdates() {
        try {
            locationManager?.removeUpdates(locationListener)
        } catch (_: Exception) {}
        locationManager = null
    }

    /** Time of the last GPS fix (`Location.time`), so a network fix around it can be left out (M3). */
    private var lastGpsFixTimeMs: Long? = null

    private fun onFix(location: Location) {
        // M3: one source at a time — a network fix next to a recent GPS fix only made the route zig-zag.
        val isNetwork = location.provider == LocationManager.NETWORK_PROVIDER
        if (!PointBuffer.keepFix(isNetwork, location.time, lastGpsFixTimeMs)) return
        if (location.provider == LocationManager.GPS_PROVIDER) lastGpsFixTimeMs = location.time
        val firstFix = lastPointAtMs == null
        lastPointAtMs = System.currentTimeMillis()
        val wasWeak = lastAccuracyM == null || lastAccuracyM!! > DutyStatus.WEAK_ACCURACY_M
        lastAccuracyM = if (location.hasAccuracy()) location.accuracy else null
        // FR-M-132: the GPS line follows the fix at once when it turns weak or good again.
        if (wasWeak != (lastAccuracyM == null || lastAccuracyM!! > DutyStatus.WEAK_ACCURACY_M)) refreshNotification()
        @Suppress("DEPRECATION")
        val mock = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) location.isMock else location.isFromMockProvider
        if (TrackingStates.mockChange(lastMock, mock)) {
            recordState(this, currentStateEvent(this, TrackingStates.MOCK_DETECTED))
        }
        lastMock = mock
        writePoint(location)
        // The office sees the staff member within seconds of the start, not after the first two-minute timer.
        if (firstFix) Thread { uploadBufferedPoints() }.start()
    }

    /** One fresh fix (heartbeat point, wake push); GPS first, the network provider as well when it is on. */
    private fun requestOneFix() {
        val lm = (locationManager ?: getSystemService(LOCATION_SERVICE) as LocationManager)
        for (provider in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)) {
            try {
                if (!lm.isProviderEnabled(provider)) continue
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    @Suppress("MissingPermission")
                    lm.getCurrentLocation(provider, null, ContextCompat.getMainExecutor(this)) { loc -> if (loc != null) onFix(loc) }
                } else {
                    @Suppress("MissingPermission", "DEPRECATION")
                    lm.requestSingleUpdate(provider, locationListener, Looper.getMainLooper())
                }
            } catch (_: Exception) {}
        }
    }

    private fun writePoint(location: Location) {
        try {
            val json = JSONObject().apply {
                put("t", isoFormat.format(Date(location.time)))
                put("lat", location.latitude)
                put("lng", location.longitude)
                // M3: no accuracy = absent, never 0.0 ("perfect"); see PointBuffer.wireAccuracy for the upload.
                PointBuffer.bufferedAccuracy(location.hasAccuracy(), location.accuracy)?.let { put("acc", it) }
                if (location.hasSpeed()) put("spd", location.speed.toDouble())
                if (location.hasBearing()) put("hdg", location.bearing.toDouble())
                if (location.hasAltitude()) put("alt", location.altitude)
                @Suppress("DEPRECATION")
                put("mock", if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) location.isMock else location.isFromMockProvider)
            }
            appendPoint(this, json.toString())
        } catch (_: Exception) {}
    }

    /** One upload pass at a time ([uploadLock] is shared with every caller in this process). */
    internal fun uploadBufferedPoints() {
        synchronized(uploadLock) {
            try {
                uploadOnce()
            } finally {
                // Points deferred in this pass ("not on duty yet") go back into the buffer for the next one.
                recoverPoints(this)
            }
        }
    }

    /** Result of one request. */
    private sealed class Sent {
        /** 200: the indexes of the points the server refused, with the reason. */
        class Ok(val refused: List<Refusal>) : Sent()
        /** 400: the body is invalid; sending it again would fail again. */
        object BadRequest : Sent()
        /** Offline, a server error, a refused token: everything stays for the next pass. */
        object Failed : Sent()
    }

    /** One entry of the 200 answer's `rejected[]`: index, reason and (field-api 1.96.0) `retry`, null when absent. */
    private class Refusal(val index: Int, val reason: String, val retry: Boolean?)

    private class Upload(val baseUrl: String, val token: String, val deviceId: String)

    /**
     * FR-M-141 (H2, M1, M2): sends the buffer in batches of at most [PointBuffer.MAX_POINTS_PER_UPLOAD] (the contract's
     * limit; before, one request carried everything and a buffer over 500 points failed with 400 for the rest of the
     * day). Each batch sits in [INFLIGHT_FILE] while it is out, so a killed process loses nothing. A batch answered 400
     * is split once and a half refused again is set aside ([REJECTED_FILE], counted), never retried for ever. Points
     * the server refuses as "not on duty yet" are kept and sent again later (bounded, [PointBuffer.onRefused]).
     */
    private fun uploadOnce() {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        recoverPoints(this)
        val apiBaseUrl = prefs.getString("api_base_url", null)
        val deviceId = prefs.getString("device_id", null)
        if (apiBaseUrl == null || deviceId == null) {
            capBuffer(this)
            return
        }
        // FR-M-077: points go up only with the tracking token. None, or past its expiry: keep every point
        // buffered and ask (in the notification) for the app to be opened, which renews the token.
        val trackingToken = prefs.getString("tracking_token", null)
        val expiresAt = prefs.getLong("tracking_token_expires_at", 0L)
        if (trackingToken == null || (expiresAt > 0L && System.currentTimeMillis() >= expiresAt)) {
            setAuthFailed(true)
            capBuffer(this)
            return
        }
        // M1: until the app says the day's work-in is on the server, points (and states) wait on the phone, else
        // the server refuses them as OFF_DUTY. At most an hour, so nothing waits for ever.
        val now = System.currentTimeMillis()
        val today = PointBuffer.businessDate(now)
        val holdSince = if (prefs.getString(PREF_HOLD_DATE, null) == today) prefs.getLong(PREF_HOLD_SINCE, 0L).takeIf { it > 0L } else null
        if (PointBuffer.holdForWorkIn(prefs.getString(PREF_WORKIN_DATE, null), today, holdSince, now)) {
            if (holdSince == null) prefs.edit().putString(PREF_HOLD_DATE, today).putLong(PREF_HOLD_SINCE, now).apply()
            capBuffer(this)
            return
        }
        val up = Upload(apiBaseUrl, trackingToken, deviceId)

        // FR-M-090: state events ride along with the first batch (contract 1.58.0 `states`, at most 100 per request).
        val allStates = takeStates(this)
        var states = allStates.take(TrackingStates.MAX_EVENTS_PER_UPLOAD)
        restoreStates(this, allStates.drop(TrackingStates.MAX_EVENTS_PER_UPLOAD))

        var batches = 0
        while (batches < PointBuffer.MAX_BATCHES_PER_PASS) {
            batches++
            val batch = takeInflight(PointBuffer.MAX_POINTS_PER_UPLOAD)
            if (batch.isEmpty() && states.isEmpty()) return
            val points = parsePoints(batch)
            if (points.isEmpty()) {
                clearInflight()
                // States alone go on /location/state; a 400 there would repeat for ever, so that batch is set aside.
                if (states.isNotEmpty()) {
                    when (post(up, emptyList(), states)) {
                        is Sent.Failed -> restoreStates(this, states)
                        is Sent.BadRequest -> setAsideStates(this, states, "BAD_REQUEST")
                        else -> {}
                    }
                    states = emptyList()
                }
                if (batch.size < PointBuffer.MAX_POINTS_PER_UPLOAD) return
                continue
            }
            when (val r = post(up, points, states)) {
                is Sent.Ok -> {
                    afterAnswer(points, r.refused)
                    clearInflight()
                }
                is Sent.BadRequest -> {
                    if (states.isNotEmpty()) {
                        // The states may be what the server refused: they are set aside (as on /location/state) and
                        // the same points go again on their own; no point is touched by this.
                        setAsideStates(this, states, "BAD_REQUEST_WITH_POINTS")
                        states = emptyList()
                        putInflightBack()
                        continue
                    }
                    if (!sendRefusedBatch(up, points)) {
                        putInflightBack()
                        capBuffer(this)
                        return
                    }
                    clearInflight()
                }
                is Sent.Failed -> {
                    putInflightBack()
                    restoreStates(this, states)
                    capBuffer(this)
                    return
                }
            }
            states = emptyList()
            if (batch.size < PointBuffer.MAX_POINTS_PER_UPLOAD) return
        }
    }

    /** One point of a batch: the buffer line and the point as the contract wants it. */
    private class Point(val line: String, val wire: JSONObject)

    /** Turns buffer lines into contract points; a line that cannot be read is set aside (never dropped). */
    private fun parsePoints(lines: List<String>): List<Point> {
        val out = ArrayList<Point>(lines.size)
        val unreadable = ArrayList<String>()
        for (line in lines) {
            try {
                val p = JSONObject(line)
                val point = JSONObject().apply {
                    put("t", p.getString("t"))
                    put("lat", p.getDouble("lat"))
                    put("lng", p.getDouble("lng"))
                    put("acc", PointBuffer.wireAccuracy(if (p.has("acc")) p.getDouble("acc") else null))
                    if (p.has("spd")) put("spd", p.getDouble("spd"))
                    if (p.has("hdg")) put("hdg", p.getDouble("hdg"))
                    if (p.has("alt")) put("alt", p.getDouble("alt"))
                    if (p.has("mock")) put("mock", p.getBoolean("mock"))
                }
                out.add(Point(line, point))
            } catch (_: Exception) {
                unreadable.add(line)
            }
        }
        if (unreadable.isNotEmpty()) {
            setAside(this, unreadable, "UNREADABLE")
            // The in-flight copy now holds only what is still to be sent.
            setInflight(out.map { it.line })
        }
        return out
    }

    /**
     * A batch the server answered 400 ([PointBuffer.onBadRequest]): split once in halves and each half sent on its
     * own; a half refused again (or a single point) is set aside. False when a half could not be sent (offline):
     * the in-flight copy then holds what is still to be sent.
     */
    private fun sendRefusedBatch(up: Upload, points: List<Point>): Boolean {
        if (PointBuffer.onBadRequest(points.size, alreadySplit = false) == PointBuffer.BadBatch.SET_ASIDE) {
            setAside(this, points.map { it.line }, "BAD_REQUEST")
            return true
        }
        val (first, second) = PointBuffer.halves(points)
        for ((i, half) in listOf(first, second).withIndex()) {
            if (half.isEmpty()) continue
            when (val r = post(up, half, emptyList())) {
                is Sent.Ok -> afterAnswer(half, r.refused)
                is Sent.BadRequest -> setAside(this, half.map { it.line }, "BAD_REQUEST")
                is Sent.Failed -> return false
            }
            // What is left in flight: the halves not yet answered.
            setInflight(if (i == 0) second.map { it.line } else emptyList())
        }
        return true
    }

    /** A 200 answer: refused points are done, kept for another try (deferred) or set aside ([PointBuffer.onRefused]). */
    private fun afterAnswer(points: List<Point>, refused: List<Refusal>) {
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().putLong(PREF_LAST_SENT_MS, System.currentTimeMillis()).apply()
        handler.post { refreshNotification() }
        val retry = ArrayList<String>()
        val aside = HashMap<String, MutableList<String>>()
        for (r in refused) {
            val reason = r.reason
            val p = points.getOrNull(r.index) ?: continue
            val attempts = try { JSONObject(p.line).optInt("_r", 0) } catch (_: Exception) { 0 }
            when (PointBuffer.onRefused(reason, r.retry, attempts)) {
                PointBuffer.Refused.RETRY -> retry.add(try { JSONObject(p.line).put("_r", attempts + 1).toString() } catch (_: Exception) { p.line })
                PointBuffer.Refused.SET_ASIDE -> aside.getOrPut(if (attempts > 0) "$reason after $attempts tries" else reason) { mutableListOf() }.add(p.line)
                PointBuffer.Refused.DONE -> {}
            }
        }
        if (retry.isNotEmpty()) {
            synchronized(pointsLock) { File(filesDir, DEFER_FILE).appendText(retry.joinToString("\n") + "\n") }
        }
        for ((reason, lines) in aside) setAside(this, lines, reason)
    }

    /** Moves the oldest [max] points from the buffer to [INFLIGHT_FILE] (written first: a crash makes a duplicate, never a loss). */
    private fun takeInflight(max: Int): List<String> = synchronized(pointsLock) {
        val buffer = File(filesDir, POINTS_FILE)
        val lines = linesOf(buffer)
        val batch = PointBuffer.nextBatch(lines, max)
        if (batch.isEmpty()) return emptyList()
        writeLines(File(filesDir, INFLIGHT_FILE), batch)
        writeLines(buffer, lines.drop(batch.size))
        batch
    }

    private fun setInflight(lines: List<String>) {
        synchronized(pointsLock) { writeLines(File(filesDir, INFLIGHT_FILE), lines) }
    }

    private fun clearInflight() {
        synchronized(pointsLock) { File(filesDir, INFLIGHT_FILE).delete() }
    }

    /** The batch in flight goes back to the head of the buffer (then the in-flight copy is removed). */
    private fun putInflightBack() {
        synchronized(pointsLock) {
            val inflight = File(filesDir, INFLIGHT_FILE)
            val back = linesOf(inflight)
            if (back.isNotEmpty()) {
                val buffer = File(filesDir, POINTS_FILE)
                writeLines(buffer, back + linesOf(buffer))
            }
            inflight.delete()
        }
    }

    /** One request: points (with any states) on /location/points, states alone on /location/state. */
    private fun post(up: Upload, points: List<Point>, states: List<String>): Sent {
        val statesArray = JSONArray()
        for (line in states) {
            try { statesArray.put(JSONObject(line)) } catch (_: Exception) {}
        }
        val withPoints = points.isNotEmpty()
        if (!withPoints && statesArray.length() == 0) return Sent.Ok(emptyList())
        val body = JSONObject().apply {
            put("deviceId", up.deviceId)
            if (withPoints) {
                put("points", JSONArray().apply { for (p in points) put(p.wire) })
                if (statesArray.length() > 0) put("states", statesArray)
            } else {
                put("events", statesArray)
            }
        }
        return try {
            val request = Request.Builder()
                .url(if (withPoints) "${up.baseUrl}/location/points" else "${up.baseUrl}/location/state")
                // Contract 1.49.0 / 1.58.0 (field-api ADR-067, ADR-076): the tracking scheme, accepted only by these routes.
                .addHeader("Authorization", "Tracking ${up.token}")
                .addHeader("Content-Type", "application/json")
                .post(body.toString().toRequestBody("application/json".toMediaType()))
                .build()
            httpClient.newCall(request).execute().use { response ->
                val code = response.code
                when {
                    response.isSuccessful -> {
                        setAuthFailed(false)
                        Sent.Ok(if (withPoints) refusedOf(response.body?.string()) else emptyList())
                    }
                    // Refused token (401 TRACKING_TOKEN_INVALID / _EXPIRED; never refreshed here): points stay buffered
                    // and the notification asks to open the app, which issues a new one.
                    code == 401 || code == 403 -> {
                        setAuthFailed(true)
                        Sent.Failed
                    }
                    code == 400 -> Sent.BadRequest
                    else -> Sent.Failed
                }
            }
        } catch (_: Exception) {
            Sent.Failed
        }
    }

    /** `rejected[]` of the 200 answer (contract `ingestPoints`): index, reason, `retry`. An unreadable answer = none refused. */
    private fun refusedOf(body: String?): List<Refusal> {
        if (body.isNullOrBlank()) return emptyList()
        return try {
            val arr = JSONObject(body).optJSONArray("rejected") ?: return emptyList()
            (0 until arr.length()).mapNotNull { i ->
                val o = arr.optJSONObject(i) ?: return@mapNotNull null
                if (!o.has("index")) null
                else Refusal(o.getInt("index"), o.optString("reason", ""), if (o.has("retry")) o.optBoolean("retry", false) else null)
            }
        } catch (_: Exception) {
            emptyList()
        }
    }
}
