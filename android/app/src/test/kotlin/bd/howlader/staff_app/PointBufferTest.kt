package bd.howlader.staff_app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** FR-M-141: the native point buffer and upload rules (no silent point loss, contract limits, one source at a time). */
class PointBufferTest {
    private fun lines(n: Int) = (1..n).map { "{\"i\":$it}" }

    @Test
    fun nextBatch_neverMoreThanTheContractLimit() {
        assertEquals(500, PointBuffer.MAX_POINTS_PER_UPLOAD)
        assertEquals(500, PointBuffer.nextBatch(lines(1234)).size)
        assertEquals("{\"i\":1}", PointBuffer.nextBatch(lines(1234)).first())
        assertEquals(37, PointBuffer.nextBatch(lines(37)).size)
        assertTrue(PointBuffer.nextBatch(emptyList()).isEmpty())
        // 1 234 points go up in three requests of ≤ 500, oldest first.
        var rest = lines(1234)
        val sizes = mutableListOf<Int>()
        while (rest.isNotEmpty()) {
            val b = PointBuffer.nextBatch(rest)
            sizes += b.size
            rest = rest.drop(b.size)
        }
        assertEquals(listOf(500, 500, 234), sizes)
        assertTrue(PointBuffer.MAX_BATCHES_PER_PASS * PointBuffer.MAX_POINTS_PER_UPLOAD >= PointBuffer.MAX_POINTS_KEPT)
    }

    @Test
    fun badRequest_splitOnceThenSetAside() {
        assertEquals(PointBuffer.BadBatch.SPLIT, PointBuffer.onBadRequest(500, alreadySplit = false))
        assertEquals(PointBuffer.BadBatch.SET_ASIDE, PointBuffer.onBadRequest(250, alreadySplit = true))
        // A single point cannot be split: set aside at once.
        assertEquals(PointBuffer.BadBatch.SET_ASIDE, PointBuffer.onBadRequest(1, alreadySplit = false))
    }

    @Test
    fun halves_keepEveryPointOnce() {
        val (a, b) = PointBuffer.halves(lines(5))
        assertEquals(3, a.size)
        assertEquals(2, b.size)
        assertEquals(lines(5), a + b)
        val (c, d) = PointBuffer.halves(lines(1))
        assertEquals(1, c.size)
        assertTrue(d.isEmpty())
    }

    @Test
    fun refused_retryTrueIsHeldAndResentThenSetAsideNeverDiscarded() {
        // field-api 1.96.0: OFF_DUTY because the work-in has not synced yet comes with retry: true.
        assertEquals(PointBuffer.Refused.RETRY, PointBuffer.onRefused("OFF_DUTY", retry = true, attempts = 0))
        assertEquals(PointBuffer.Refused.RETRY, PointBuffer.onRefused("LOW_ACCURACY", retry = true, attempts = PointBuffer.MAX_RETRIES - 1))
        assertEquals(PointBuffer.Refused.SET_ASIDE, PointBuffer.onRefused("OFF_DUTY", retry = true, attempts = PointBuffer.MAX_RETRIES))
    }

    @Test
    fun refused_withoutRetryTrueIsFinal_setAside() {
        for (r in listOf("OFF_DUTY", "LOW_ACCURACY", "IMPOSSIBLE_SPEED", "FUTURE_TIME", "SOMETHING_NEW", null)) {
            assertEquals(r, PointBuffer.Refused.SET_ASIDE, PointBuffer.onRefused(r, retry = false, attempts = 0))
        }
        assertEquals(PointBuffer.Refused.SET_ASIDE, PointBuffer.onRefused("LOW_ACCURACY", retry = null, attempts = 0))
        assertEquals(PointBuffer.Refused.SET_ASIDE, PointBuffer.onRefused("IMPOSSIBLE_SPEED", retry = null, attempts = 0))
        // The server already holds a duplicate: nothing is lost.
        assertEquals(PointBuffer.Refused.DONE, PointBuffer.onRefused("DUPLICATE", retry = null, attempts = 0))
        assertEquals(PointBuffer.Refused.DONE, PointBuffer.onRefused("DUPLICATE", retry = false, attempts = 0))
    }

    @Test
    fun refused_olderServerWithoutRetryField_offDutyAndFutureTimeAreRetriedBounded() {
        assertEquals(PointBuffer.Refused.RETRY, PointBuffer.onRefused("OFF_DUTY", retry = null, attempts = 0))
        assertEquals(PointBuffer.Refused.RETRY, PointBuffer.onRefused("FUTURE_TIME", retry = null, attempts = 3))
        assertEquals(PointBuffer.Refused.SET_ASIDE, PointBuffer.onRefused("OFF_DUTY", retry = null, attempts = PointBuffer.MAX_RETRIES))
    }

    @Test
    fun cap_dropsOnlyTheOldestAndSaysHowMany() {
        assertEquals(0, PointBuffer.overflow(20_000))
        assertEquals(1, PointBuffer.overflow(20_001))
        val (kept, dropped) = PointBuffer.capOldest(lines(10), max = 7)
        assertEquals(3, dropped)
        assertEquals(lines(10).drop(3), kept)
        val (same, none) = PointBuffer.capOldest(lines(7), max = 7)
        assertEquals(0, none)
        assertEquals(lines(7), same)
    }

    @Test
    fun keepFix_networkFixIsDroppedNextToARecentGpsFix() {
        val gps = 1_000_000L
        assertTrue("GPS fixes are always kept", PointBuffer.keepFix(isNetwork = false, fixTimeMs = gps, lastGpsFixTimeMs = gps))
        assertTrue("no GPS fix yet", PointBuffer.keepFix(isNetwork = true, fixTimeMs = gps, lastGpsFixTimeMs = null))
        assertFalse(PointBuffer.keepFix(isNetwork = true, fixTimeMs = gps + 10_000, lastGpsFixTimeMs = gps))
        assertFalse(PointBuffer.keepFix(isNetwork = true, fixTimeMs = gps + 30_000, lastGpsFixTimeMs = gps))
        assertFalse("a GPS fix newer than the network fix", PointBuffer.keepFix(isNetwork = true, fixTimeMs = gps - 5_000, lastGpsFixTimeMs = gps))
        assertTrue("GPS lost for a while (indoors)", PointBuffer.keepFix(isNetwork = true, fixTimeMs = gps + 30_001, lastGpsFixTimeMs = gps))
    }

    @Test
    fun accuracy_missingIsNeverZero() {
        assertNull(PointBuffer.bufferedAccuracy(hasAccuracy = false, accuracyM = 0f))
        assertEquals(12.5, PointBuffer.bufferedAccuracy(hasAccuracy = true, accuracyM = 12.5f)!!, 0.0001)
        assertEquals(12.5, PointBuffer.wireAccuracy(12.5), 0.0001)
        // The contract requires acc: an unknown one goes as rough (kept for the live map only, never "perfect").
        val unknown = PointBuffer.wireAccuracy(null)
        assertTrue(unknown > 50.0)
        assertTrue(unknown <= 5000.0)
    }

    @Test
    fun businessDate_isDhaka() {
        // 2026-12-13T17:59:59Z = 23:59:59 in Dhaka; 18:00:00Z = 00:00 of the 14th.
        assertEquals("2026-12-13", PointBuffer.businessDate(1_797_184_799_000L))
        assertEquals("2026-12-14", PointBuffer.businessDate(1_797_184_800_000L))
    }

    @Test
    fun holdForWorkIn_waitsForTheAppsWordAtMostAnHour() {
        val now = 1_797_150_000_000L
        assertFalse("confirmed today", PointBuffer.holdForWorkIn("2026-12-13", "2026-12-13", null, now))
        assertTrue("not confirmed, wait begins", PointBuffer.holdForWorkIn(null, "2026-12-13", null, now))
        assertTrue("yesterday's word does not count", PointBuffer.holdForWorkIn("2026-12-12", "2026-12-13", now - 60_000, now))
        assertTrue(PointBuffer.holdForWorkIn(null, "2026-12-13", now - PointBuffer.WORK_IN_HOLD_MAX_MS + 1, now))
        assertFalse("never waits for ever", PointBuffer.holdForWorkIn(null, "2026-12-13", now - PointBuffer.WORK_IN_HOLD_MAX_MS, now))
    }

    @Test
    fun countToday_startsAgainEachDay() {
        assertEquals(7, PointBuffer.countToday(7, "2026-12-13", "2026-12-13"))
        assertEquals(0, PointBuffer.countToday(7, "2026-12-12", "2026-12-13"))
        assertEquals(0, PointBuffer.countToday(7, null, "2026-12-13"))
    }

    @Test
    fun claimStale_afterTenMinutes() {
        assertFalse(PointBuffer.claimStale(0L, PointBuffer.CLAIM_STALE_MS - 1))
        assertTrue(PointBuffer.claimStale(0L, PointBuffer.CLAIM_STALE_MS))
    }
}
