package bd.howlader.staff_app

import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * FR-M-141 (GPS audit 2026-12-13): the rules the native tracking service uses for its point buffer and its uploads.
 * Pure Kotlin, no Android classes (and no org.json, which is a stub on the JVM), so every rule is covered by JVM unit
 * tests (`src/test/.../PointBufferTest.kt`).
 *
 * The owner's rules: a buffered point is never dropped silently; a batch the server refuses for good is set aside
 * (kept in its own file and counted), not retried for ever and not deleted without a trace; nothing about location
 * is collected off duty (CLAUDE.md §2.6).
 */
object PointBuffer {
    /** Contract: POST /location/points takes at most 500 points per request. */
    const val MAX_POINTS_PER_UPLOAD = 500

    /** Points kept on the phone at most (like the app's own queue, 04-architecture §5.5); the oldest go first, and
     *  only after uploads failed. A full day of 15-second points is about 3 000. */
    const val MAX_POINTS_KEPT = 20_000

    /** Batches sent in one upload pass at most (40 × 500 = the whole buffer); the next pass sends the rest. */
    const val MAX_BATCHES_PER_PASS = 40

    /**
     * The server refuses a point taken "off duty" until it knows the day's work-in, and a point "from the future"
     * until its clock catches up: both are sent again later, this many times at most (about an hour of uploads every
     * two minutes), then set aside.
     */
    const val MAX_RETRIES = 30

    /** A network (cell / Wi-Fi) fix is dropped when a GPS fix this recent exists: it is rougher and makes zig-zags. */
    const val GPS_PREFERRED_FOR_MS = 30_000L

    /**
     * The contract requires `acc` on every point (field-api `LocationPoint`, required; a missing one fails the whole
     * batch with 400). A fix without an accuracy is therefore sent as this rough value: above `location.maxAccuracyM`
     * so the server keeps it for the live map only (ADR-041), below its 5 km hard limit so it is not refused. Before,
     * such a fix went up as 0.0, "perfectly accurate".
     */
    const val UNKNOWN_ACCURACY_M = 1000.0

    /** Without the app's "work-in is on the server" word, points wait at most this long before they go anyway. */
    const val WORK_IN_HOLD_MAX_MS = 60 * 60_000L

    /** Point rejection reasons (contract `ingestPoints` 200 `rejected[].reason`). */
    const val OFF_DUTY = "OFF_DUTY"
    const val FUTURE_TIME = "FUTURE_TIME"
    const val DUPLICATE = "DUPLICATE"

    /** The next batch to send: the oldest [max] lines. */
    fun nextBatch(lines: List<String>, max: Int = MAX_POINTS_PER_UPLOAD): List<String> = lines.take(max)

    /** What to do with a batch the server answered with 400 (the body is invalid). */
    enum class BadBatch { SPLIT, SET_ASIDE }

    /**
     * A batch answered 400 is never sent again as it is. The first time it is split once in halves, so the good
     * half still goes up and the bad point is narrowed down; a half (or a single point) refused again is set aside.
     */
    fun onBadRequest(batchSize: Int, alreadySplit: Boolean): BadBatch =
        if (batchSize > 1 && !alreadySplit) BadBatch.SPLIT else BadBatch.SET_ASIDE

    /** The two halves of a batch (the first one the bigger when the size is odd). */
    fun <T> halves(batch: List<T>): Pair<List<T>, List<T>> {
        val mid = (batch.size + 1) / 2
        return batch.take(mid) to batch.drop(mid)
    }

    /** What happens to one point the server refused in a 200 answer. */
    enum class Refused { RETRY, SET_ASIDE, DONE }


    /**
     * What happens to a point the server refused in a 200 answer. [retry] is the answer's `retry` flag (field-api
     * 1.96.0: `true` = "not yet", e.g. OFF_DUTY because the work-in has not synced); null when the server does not
     * send it (older servers).
     * - `retry: true`: kept and sent again, [maxRetries] times at most, then set aside (never discarded).
     * - no flag (older server): OFF_DUTY and FUTURE_TIME (the phone's clock runs ahead) are taken as "not yet" the same
     *   way, bounded.
     * - otherwise the refusal is final: the point is set aside and counted (owner rule: never dropped without a
     *   trace). DUPLICATE is the one exception: the server already holds that point, so nothing is lost (done).
     */
    fun onRefused(reason: String?, retry: Boolean?, attempts: Int, maxRetries: Int = MAX_RETRIES): Refused {
        val notYet = retry == true || (retry == null && (reason == OFF_DUTY || reason == FUTURE_TIME))
        return when {
            notYet -> if (attempts < maxRetries) Refused.RETRY else Refused.SET_ASIDE
            reason == DUPLICATE -> Refused.DONE
            else -> Refused.SET_ASIDE
        }
    }

    /** How many of the oldest lines must go so that at most [max] stay. */
    fun overflow(size: Int, max: Int = MAX_POINTS_KEPT): Int = if (size > max) size - max else 0

    /**
     * The buffer after a failed upload: at most [max] lines, the oldest dropped first. Returns the lines kept and how
     * many were dropped (the caller counts them and writes a log line: never silent).
     */
    fun capOldest(lines: List<String>, max: Int = MAX_POINTS_KEPT): Pair<List<String>, Int> {
        val n = overflow(lines.size, max)
        return (if (n == 0) lines else lines.drop(n)) to n
    }

    /**
     * Whether a fix is kept. A network fix is dropped while a GPS fix taken at most [windowMs] before it (or after
     * it) exists: two sources at once made the route zig-zag between the GPS and the cell-tower position.
     */
    fun keepFix(isNetwork: Boolean, fixTimeMs: Long, lastGpsFixTimeMs: Long?, windowMs: Long = GPS_PREFERRED_FOR_MS): Boolean =
        !isNetwork || lastGpsFixTimeMs == null || fixTimeMs - lastGpsFixTimeMs > windowMs

    /** `acc` as buffered: null when the fix has no accuracy (written as absent, never as 0.0). */
    fun bufferedAccuracy(hasAccuracy: Boolean, accuracyM: Float): Double? = if (hasAccuracy) accuracyM.toDouble() else null

    /** `acc` as sent: the buffered value, or [UNKNOWN_ACCURACY_M] when there was none (the contract requires it). */
    fun wireAccuracy(buffered: Double?): Double = buffered ?: UNKNOWN_ACCURACY_M

    /** Today's business date in Dhaka (`yyyy-MM-dd`, UTC+6, no DST). */
    fun businessDate(nowMs: Long): String = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        .apply { timeZone = TimeZone.getTimeZone("GMT+06:00") }
        .format(Date(nowMs))

    /**
     * M1: whether points wait on the phone now. The server keeps only points taken on duty, and learns that duty
     * began from the work-in; points sent before it come back refused (OFF_DUTY). The app says when the work-in is on
     * the server ([confirmedDate], the business date it was confirmed for). Until then points wait, at most
     * [maxHoldMs] from [holdSinceMs] (when the wait began), so nothing waits for ever.
     */
    fun holdForWorkIn(confirmedDate: String?, today: String, holdSinceMs: Long?, nowMs: Long, maxHoldMs: Long = WORK_IN_HOLD_MAX_MS): Boolean =
        confirmedDate != today && (holdSinceMs == null || nowMs - holdSinceMs < maxHoldMs)

    /** A per-day counter: [stored] while [storedDate] is [today], else it starts again from 0. */
    fun countToday(stored: Int, storedDate: String?, today: String): Int = if (storedDate == today) stored else 0

    /**
     * M2: points the app took out of the buffer ("claimed") but did not confirm in this long (the app died between
     * reading and saving them) go back to the buffer, so the service uploads them.
     */
    const val CLAIM_STALE_MS = 10 * 60_000L

    fun claimStale(claimedAtMs: Long, nowMs: Long, staleMs: Long = CLAIM_STALE_MS): Boolean = nowMs - claimedAtMs >= staleMs
}
