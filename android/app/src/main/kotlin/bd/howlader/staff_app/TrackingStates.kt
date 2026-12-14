package bd.howlader.staff_app

/**
 * FR-M-090 (contract 1.58.0 `LocationStateEvent`, field-api FR-LOC-014, ADR-M51): the rules the native tracking
 * service uses to report changes of the phone's location state. Pure Kotlin, no Android classes, so it is covered
 * by JVM unit tests (`src/test/.../TrackingStatesTest.kt`).
 *
 * Events are only ever recorded while the staff member is on duty (CLAUDE.md §2.6); the service checks the duty
 * flag before it calls [StateEvent.toJsonLine].
 */
object TrackingStates {
    const val GPS_OFF = "gps_off"
    const val GPS_ON = "gps_on"
    const val PERMISSION_CHANGED = "permission_changed"
    const val SERVICE_STARTED = "service_started"
    const val SERVICE_STOPPED = "service_stopped"
    const val APP_KILLED_DETECTED = "app_killed_detected"
    const val BOOT = "boot"
    const val BATTERY_SAVER_ON = "battery_saver_on"
    const val BATTERY_SAVER_OFF = "battery_saver_off"
    const val MOCK_DETECTED = "mock_detected"

    const val PERMISSION_ALWAYS = "always"
    const val PERMISSION_WHILE_IN_USE = "while_in_use"
    const val PERMISSION_DENIED = "denied"

    /** Contract: at most 100 events per request (POST /location/state, or `states` on POST /location/points). */
    const val MAX_EVENTS_PER_UPLOAD = 100

    /** Events kept on the phone at most (oldest dropped first); a day of toggling stays far below this. */
    const val MAX_EVENTS_KEPT = 2000

    /** The "GPS বন্ধ" alert is raised again this often while GPS stays off on duty. */
    const val GPS_ALERT_EVERY_MS = 3 * 60_000L

    /** With no point for this long, the service asks for one fresh fix (a standing phone reports nothing). */
    const val HEARTBEAT_FIX_EVERY_MS = 5 * 60_000L

    /** One state change, as `LocationStateEvent` (contract 1.58.0). [at] is ISO-8601 UTC. */
    data class StateEvent(
        val at: String,
        val kind: String,
        val permission: String? = null,
        /** Contract 1.96.0 (FR-M-144): false = the user allowed only approximate location; null = not reported. */
        val precise: Boolean? = null,
        val gpsOn: Boolean? = null,
        val batteryOptimized: Boolean? = null,
        val reason: String? = null,
    ) {
        /** One JSON object on one line (the queue file is JSON lines). Unknown fields are refused by the server, so
         *  only the contract's fields are written; [reason] is cut to its 200-character limit. */
        fun toJsonLine(): String {
            val parts = mutableListOf("\"at\":${quote(at)}", "\"kind\":${quote(kind)}")
            if (permission != null) parts += "\"permission\":${quote(permission)}"
            if (precise != null) parts += "\"precise\":$precise"
            if (gpsOn != null) parts += "\"gpsOn\":$gpsOn"
            if (batteryOptimized != null) parts += "\"batteryOptimized\":$batteryOptimized"
            if (reason != null) parts += "\"reason\":${quote(reason.take(200))}"
            return parts.joinToString(",", "{", "}")
        }
    }

    /** JSON string literal with the escapes JSON requires. */
    fun quote(s: String): String {
        val b = StringBuilder(s.length + 2).append('"')
        for (c in s) {
            when (c) {
                '"' -> b.append("\\\"")
                '\\' -> b.append("\\\\")
                '\n' -> b.append("\\n")
                '\r' -> b.append("\\r")
                '\t' -> b.append("\\t")
                else -> if (c < ' ') b.append(String.format("\\u%04x", c.code)) else b.append(c)
            }
        }
        return b.append('"').toString()
    }

    /**
     * The event for a GPS switch change, or null when nothing changed. The first look ([previous] null) reports only
     * "off": an "on" at start is already said by `service_started` (with `gpsOn`).
     */
    fun gpsChange(previous: Boolean?, now: Boolean): String? = when {
        previous == now -> null
        now -> if (previous == null) null else GPS_ON
        else -> GPS_OFF
    }

    /** Location permission as the contract names it. Before Android 10 (API 29) "fine" already works in the background. */
    fun permissionWire(fine: Boolean, coarse: Boolean, background: Boolean, sdkInt: Int): String = when {
        !fine && !coarse -> PERMISSION_DENIED
        sdkInt < 29 || background -> PERMISSION_ALWAYS
        else -> PERMISSION_WHILE_IN_USE
    }

    /**
     * FR-M-144 (contract 1.96.0 `LocationStateEvent.precise`): precise location is allowed when "fine" is granted.
     * Android 12+ lets the user pick "approximate", which grants only "coarse"; null when no location is allowed.
     */
    fun preciseWire(fine: Boolean, coarse: Boolean): Boolean? = if (!fine && !coarse) null else fine

    /**
     * What is compared to see a permission change: the contract's permission word, with ":approximate" when only
     * approximate location is allowed. A value stored by older builds (the word alone) equals the new key for
     * precise location, so an update reports nothing by itself.
     */
    fun permissionKey(permission: String, precise: Boolean?): String = if (precise == false) "$permission:approximate" else permission

    /** A permission change worth reporting: only a real change from a known earlier value. */
    fun permissionChanged(previous: String?, now: String): Boolean = previous != null && previous != now

    /**
     * The service was marked running and its process is new without an orderly stop in between: Android or the
     * phone's battery manager killed it (or the app was force-stopped).
     */
    fun killedDetected(markedRunning: Boolean, freshProcess: Boolean): Boolean = markedRunning && freshProcess

    /** Why the service starts, for `service_started.reason`. A null start intent = Android restarted a sticky service. */
    fun startReason(requested: String?, intentWasNull: Boolean): String = when {
        intentWasNull -> "restarted_by_system"
        requested.isNullOrBlank() -> "app"
        else -> requested
    }

    /**
     * FR-M-118 (CLAUDE.md §2.6): the duty flag file holds the time tracking must stop (epoch ms; shift end + 3 h of
     * the day tracking started). Past it, the service stops itself and nothing restarts it, also with the app
     * closed. "1" (written by builds before this one) or anything unreadable = no limit known, as before.
     */
    fun stopAtOf(flag: String?): Long = flag?.trim()?.toLongOrNull()?.takeIf { it > 1L } ?: 0L

    /** True when tracking must not run at [nowMs] any more: a limit is known and it has passed. */
    fun pastStop(nowMs: Long, stopAtMs: Long): Boolean = stopAtMs > 0L && nowMs >= stopAtMs

    /** Whether the repeating GPS-off alert is due now. */
    fun gpsAlertDue(gpsOn: Boolean, lastAlertAtMs: Long?, nowMs: Long, everyMs: Long = GPS_ALERT_EVERY_MS): Boolean =
        !gpsOn && (lastAlertAtMs == null || nowMs - lastAlertAtMs >= everyMs)

    /** Whether the service should ask for a fresh fix (heartbeat point) because none came for a while. */
    fun heartbeatFixDue(lastPointAtMs: Long?, nowMs: Long, everyMs: Long = HEARTBEAT_FIX_EVERY_MS): Boolean =
        lastPointAtMs == null || nowMs - lastPointAtMs >= everyMs

    /** Mock location: report once when it starts, again only after real fixes came in between. */
    fun mockChange(previousMock: Boolean, nowMock: Boolean): Boolean = nowMock && !previousMock

    /** The newest [max] lines (the queue never grows without bound; unsynced events are dropped oldest first). */
    fun capped(lines: List<String>, max: Int = MAX_EVENTS_KEPT): List<String> = if (lines.size <= max) lines else lines.takeLast(max)
}
