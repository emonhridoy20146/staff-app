package bd.howlader.staff_app

/**
 * FR-M-132 (owner report 2026-12-13): what the ongoing duty notification says. Before, it was one fixed line ("On
 * duty · location shared / Stops when you end work"). Now it shows when duty began, the GPS state (on with its
 * accuracy, weak, off), when a point last reached the server and how much is waiting to sync.
 *
 * Pure Kotlin (JVM unit tests in `src/test/.../DutyStatusTest.kt`). The words come from the app in its language
 * ([Labels], from `app_bn.arb` / `app_en.arb`); the English defaults below are used only before the app has sent
 * them (a start after a reboot). Only ever shown while on duty (CLAUDE.md §2.6): the service runs only then.
 */
object DutyStatus {
    /** A fix less accurate than this, or older than [STALE_FIX_MS], counts as a weak GPS. */
    const val WEAK_ACCURACY_M = 50f
    const val STALE_FIX_MS = 10 * 60_000L
    private const val DHAKA_OFFSET_MS = 6 * 60 * 60_000L

    enum class Gps { ON, WEAK, OFF }

    /** The app's words; `{time}`, `{m}` and `{n}` are filled in here. */
    data class Labels(
        val title: String = "On duty",
        val since: String = "On duty since {time}",
        val gpsOn: String = "GPS on (±{m} m)",
        val gpsWeak: String = "GPS weak",
        val gpsOff: String = "GPS off",
        val lastSent: String = "Last sent {time}",
        val notSent: String = "Nothing sent yet",
        val waiting: String = "{n} waiting to sync",
        val footer: String = "Stops when you end work.",
        val banglaDigits: Boolean = false,
    ) {
        companion object {
            /** From the map the app sends (missing keys keep the default). */
            fun of(m: Map<String, String?>): Labels {
                val d = Labels()
                fun v(k: String, def: String) = m[k]?.takeIf { it.isNotBlank() } ?: def
                return Labels(
                    title = v("title", d.title),
                    since = v("since", d.since),
                    gpsOn = v("gpsOn", d.gpsOn),
                    gpsWeak = v("gpsWeak", d.gpsWeak),
                    gpsOff = v("gpsOff", d.gpsOff),
                    lastSent = v("lastSent", d.lastSent),
                    notSent = v("notSent", d.notSent),
                    waiting = v("waiting", d.waiting),
                    footer = v("footer", d.footer),
                    banglaDigits = m["digits"] == "bn",
                )
            }
        }
    }

    data class Text(val title: String, val line: String, val big: String)

    fun gpsOf(gpsOn: Boolean, accuracyM: Float?, lastFixAtMs: Long?, nowMs: Long): Gps = when {
        !gpsOn -> Gps.OFF
        accuracyM == null || lastFixAtMs == null -> Gps.WEAK
        accuracyM > WEAK_ACCURACY_M || nowMs - lastFixAtMs > STALE_FIX_MS -> Gps.WEAK
        else -> Gps.ON
    }

    /** `9:05 AM` in Dhaka time, like the app (`formatTimeDhaka`), with Bangla digits when the app uses them. */
    fun clock(utcMs: Long, banglaDigits: Boolean): String {
        val minutesOfDay = (((utcMs + DHAKA_OFFSET_MS) / 60_000L) % (24 * 60) + 24 * 60) % (24 * 60)
        val h24 = (minutesOfDay / 60).toInt()
        val m = (minutesOfDay % 60).toInt()
        val h = if (h24 % 12 == 0) 12 else h24 % 12
        val s = "$h:${m.toString().padStart(2, '0')}"
        return "${digits(s, banglaDigits)} ${if (h24 < 12) "AM" else "PM"}"
    }

    fun digits(s: String, bangla: Boolean): String =
        if (!bangla) s else s.map { c -> if (c in '0'..'9') '০' + (c - '0') else c }.joinToString("")

    fun text(
        labels: Labels,
        sinceMs: Long?,
        gps: Gps,
        accuracyM: Float?,
        lastSentAtMs: Long?,
        waiting: Int,
    ): Text {
        val bn = labels.banglaDigits
        val title = if (sinceMs != null && sinceMs > 0) labels.since.replace("{time}", clock(sinceMs, bn)) else labels.title
        val gpsLine = when (gps) {
            Gps.ON -> labels.gpsOn.replace("{m}", digits(Math.round(accuracyM ?: 0f).toString(), bn))
            Gps.WEAK -> labels.gpsWeak
            Gps.OFF -> labels.gpsOff
        }
        val sentLine = if (lastSentAtMs != null && lastSentAtMs > 0) labels.lastSent.replace("{time}", clock(lastSentAtMs, bn)) else labels.notSent
        val parts = listOfNotNull(gpsLine, sentLine, if (waiting > 0) labels.waiting.replace("{n}", digits(waiting.toString(), bn)) else null)
        return Text(title = title, line = parts.joinToString(" · "), big = (parts + labels.footer).joinToString("\n"))
    }
}
