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

        /** [reason] goes into `service_started.reason` (duty_start, app_open, wake, boot, …). */
        fun start(context: Context, title: String, text: String, reason: String? = null) {
            val intent = Intent(context, LocationTrackingService::class.java).apply {
                putExtra("title", title)
                putExtra("text", text)
                if (reason != null) putExtra("reason", reason)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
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
            startForegroundCompat(currentNotification())
            stopForSelf()
            return START_NOT_STICKY
        }
        notifTitle = intent?.getStringExtra("title") ?: notifTitle
        notifText = intent?.getStringExtra("text") ?: notifText

        startForegroundCompat(currentNotification())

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
            val permission = permissionWire(this)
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
        val now = permissionWire(this)
        if (!TrackingStates.permissionChanged(lastPermission, now)) {
            lastPermission = now
            return
        }
        lastPermission = now
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().putString(PREF_PERMISSION, now).apply()
        recordState(this, currentStateEvent(this, TrackingStates.PERMISSION_CHANGED))
        if (now != TrackingStates.PERMISSION_DENIED) startLocationUpdates()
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

    private fun onFix(location: Location) {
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
                put("acc", location.accuracy.toDouble())
                if (location.hasSpeed()) put("spd", location.speed.toDouble())
                if (location.hasBearing()) put("hdg", location.bearing.toDouble())
                if (location.hasAltitude()) put("alt", location.altitude)
                @Suppress("DEPRECATION")
                put("mock", if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) location.isMock else location.isFromMockProvider)
            }
            val file = File(filesDir, POINTS_FILE)
            file.appendText(json.toString() + "\n")
        } catch (_: Exception) {}
    }

    private val uploadLock = Any()

    /** One upload at a time (timer, GPS back on, start, stop may overlap). */
    private fun uploadBufferedPoints() {
        synchronized(uploadLock) { uploadOnce() }
    }

    private fun uploadOnce() {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val apiBaseUrl = prefs.getString("api_base_url", null) ?: return
        val deviceId = prefs.getString("device_id", null) ?: return
        // FR-M-077: points go up only with the tracking token. None, or past its expiry: keep every point
        // buffered and ask (in the notification) for the app to be opened, which renews the token.
        val trackingToken = prefs.getString("tracking_token", null)
        val expiresAt = prefs.getLong("tracking_token_expires_at", 0L)
        if (trackingToken == null || (expiresAt > 0L && System.currentTimeMillis() >= expiresAt)) {
            setAuthFailed(true)
            return
        }

        val file = File(filesDir, POINTS_FILE)
        val lines: List<String>
        synchronized(this) {
            lines = if (file.exists()) file.readLines().filter { it.isNotBlank() } else emptyList()
            if (lines.isNotEmpty()) file.writeText("")
        }
        // FR-M-090: state events ride along (contract 1.58.0 `states`, at most 100 per request).
        val allStates = takeStates(this)
        val states = allStates.take(TrackingStates.MAX_EVENTS_PER_UPLOAD)
        restoreStates(this, allStates.drop(TrackingStates.MAX_EVENTS_PER_UPLOAD))
        if (lines.isEmpty() && states.isEmpty()) return

        val pointsArray = JSONArray()
        for (line in lines) {
            try {
                val p = JSONObject(line)
                val point = JSONObject().apply {
                    put("t", p.getString("t"))
                    put("lat", p.getDouble("lat"))
                    put("lng", p.getDouble("lng"))
                    put("acc", p.getDouble("acc"))
                    if (p.has("spd")) put("spd", p.getDouble("spd"))
                    if (p.has("hdg")) put("hdg", p.getDouble("hdg"))
                    if (p.has("alt")) put("alt", p.getDouble("alt"))
                    if (p.has("mock")) put("mock", p.getBoolean("mock"))
                }
                pointsArray.put(point)
            } catch (_: Exception) {}
        }
        val statesArray = JSONArray()
        for (line in states) {
            try { statesArray.put(JSONObject(line)) } catch (_: Exception) {}
        }
        if (pointsArray.length() == 0 && statesArray.length() == 0) return

        // Points (with any states) on /location/points; states alone on /location/state (both take the tracking token).
        val withPoints = pointsArray.length() > 0
        val body = JSONObject().apply {
            put("deviceId", deviceId)
            if (withPoints) {
                put("points", pointsArray)
                if (statesArray.length() > 0) put("states", statesArray)
            } else {
                put("events", statesArray)
            }
        }

        fun putBack() {
            synchronized(this) {
                val existing = if (file.exists()) file.readLines().filter { it.isNotBlank() } else emptyList()
                val restored = lines + existing
                if (restored.isNotEmpty()) file.writeText(restored.joinToString("\n") + "\n")
            }
            restoreStates(this, states)
        }

        try {
            val request = Request.Builder()
                .url(if (withPoints) "$apiBaseUrl/location/points" else "$apiBaseUrl/location/state")
                // Contract 1.49.0 / 1.58.0 (field-api ADR-067, ADR-076): the tracking scheme, accepted only by these routes.
                .addHeader("Authorization", "Tracking $trackingToken")
                .addHeader("Content-Type", "application/json")
                .post(body.toString().toRequestBody("application/json".toMediaType()))
                .build()

            val response = httpClient.newCall(request).execute()
            if (response.isSuccessful) {
                response.close()
                setAuthFailed(false)
                if (withPoints) {
                    // FR-M-132: "last sent" in the notification.
                    getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().putLong(PREF_LAST_SENT_MS, System.currentTimeMillis()).apply()
                    handler.post { refreshNotification() }
                }
                return
            }

            val code = response.code
            response.close()
            // Refused token (401 TRACKING_TOKEN_INVALID / _EXPIRED; never refreshed here): points stay buffered
            // and the notification asks to open the app, which issues a new one.
            if (code == 401 || code == 403) setAuthFailed(true)
            // 400 on states alone would repeat for ever: those are dropped (points are never dropped here).
            if (code == 400 && !withPoints) return
            putBack()
        } catch (_: Exception) {
            putBack()
        }
    }
}
