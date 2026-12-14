package bd.howlader.staff_app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** FR-M-090: the native tracking service's state rules (contract 1.58.0 `LocationStateEvent`). */
class TrackingStatesTest {

    @Test
    fun gpsChange_reportsOffAtFirstLookButNotOn() {
        assertEquals(TrackingStates.GPS_OFF, TrackingStates.gpsChange(null, false))
        assertNull(TrackingStates.gpsChange(null, true))
    }

    @Test
    fun gpsChange_reportsRealChangesOnly() {
        assertEquals(TrackingStates.GPS_OFF, TrackingStates.gpsChange(true, false))
        assertEquals(TrackingStates.GPS_ON, TrackingStates.gpsChange(false, true))
        assertNull(TrackingStates.gpsChange(true, true))
        assertNull(TrackingStates.gpsChange(false, false))
    }

    @Test
    fun permissionWire_matchesTheContract() {
        assertEquals("denied", TrackingStates.permissionWire(fine = false, coarse = false, background = false, sdkInt = 34))
        assertEquals("while_in_use", TrackingStates.permissionWire(fine = true, coarse = true, background = false, sdkInt = 34))
        assertEquals("always", TrackingStates.permissionWire(fine = true, coarse = true, background = true, sdkInt = 34))
        // Before Android 10 a granted location permission works in the background.
        assertEquals("always", TrackingStates.permissionWire(fine = true, coarse = false, background = false, sdkInt = 28))
        assertEquals("while_in_use", TrackingStates.permissionWire(fine = false, coarse = true, background = false, sdkInt = 30))
    }

    @Test
    fun preciseWire_falseOnlyForApproximate() {
        assertEquals(true, TrackingStates.preciseWire(fine = true, coarse = true))
        assertEquals(false, TrackingStates.preciseWire(fine = false, coarse = true))
        assertNull(TrackingStates.preciseWire(fine = false, coarse = false))
    }

    @Test
    fun permissionKey_switchToApproximateIsAChange() {
        // A value stored by an older build is the permission word alone: precise location keeps it equal.
        assertEquals("always", TrackingStates.permissionKey("always", true))
        assertEquals("denied", TrackingStates.permissionKey("denied", null))
        assertEquals("while_in_use:approximate", TrackingStates.permissionKey("while_in_use", false))
        assertFalse(TrackingStates.permissionChanged("always", TrackingStates.permissionKey("always", true)))
        assertTrue(TrackingStates.permissionChanged("always", TrackingStates.permissionKey("always", false)))
        assertTrue(TrackingStates.permissionChanged("always:approximate", TrackingStates.permissionKey("always", true)))
    }

    @Test
    fun permissionChanged_needsAKnownEarlierValue() {
        assertFalse(TrackingStates.permissionChanged(null, "always"))
        assertFalse(TrackingStates.permissionChanged("always", "always"))
        assertTrue(TrackingStates.permissionChanged("always", "while_in_use"))
        assertTrue(TrackingStates.permissionChanged("while_in_use", "denied"))
    }

    @Test
    fun killedDetected_onlyWhenMarkedRunningInANewProcess() {
        assertTrue(TrackingStates.killedDetected(markedRunning = true, freshProcess = true))
        assertFalse(TrackingStates.killedDetected(markedRunning = false, freshProcess = true))
        assertFalse(TrackingStates.killedDetected(markedRunning = true, freshProcess = false))
    }

    @Test
    fun startReason_namesStickyRestarts() {
        assertEquals("restarted_by_system", TrackingStates.startReason(null, intentWasNull = true))
        assertEquals("app", TrackingStates.startReason(null, intentWasNull = false))
        assertEquals("app", TrackingStates.startReason(" ", intentWasNull = false))
        assertEquals("wake", TrackingStates.startReason("wake", intentWasNull = false))
    }

    @Test
    fun gpsAlert_repeatsEveryFewMinutesWhileOff() {
        val every = TrackingStates.GPS_ALERT_EVERY_MS
        assertTrue(TrackingStates.gpsAlertDue(gpsOn = false, lastAlertAtMs = null, nowMs = 1_000))
        assertFalse(TrackingStates.gpsAlertDue(gpsOn = false, lastAlertAtMs = 1_000, nowMs = 1_000 + every - 1))
        assertTrue(TrackingStates.gpsAlertDue(gpsOn = false, lastAlertAtMs = 1_000, nowMs = 1_000 + every))
        assertFalse(TrackingStates.gpsAlertDue(gpsOn = true, lastAlertAtMs = null, nowMs = 1_000))
    }

    @Test
    fun heartbeatFix_dueWhenQuietForFiveMinutes() {
        val every = TrackingStates.HEARTBEAT_FIX_EVERY_MS
        assertTrue(TrackingStates.heartbeatFixDue(null, 0))
        assertFalse(TrackingStates.heartbeatFixDue(10_000, 10_000 + every - 1))
        assertTrue(TrackingStates.heartbeatFixDue(10_000, 10_000 + every))
    }

    @Test
    fun mockChange_reportsOnlyTheStart() {
        assertTrue(TrackingStates.mockChange(previousMock = false, nowMock = true))
        assertFalse(TrackingStates.mockChange(previousMock = true, nowMock = true))
        assertFalse(TrackingStates.mockChange(previousMock = true, nowMock = false))
        assertFalse(TrackingStates.mockChange(previousMock = false, nowMock = false))
    }

    @Test
    fun toJsonLine_writesOnlyContractFields() {
        val e = TrackingStates.StateEvent(at = "2026-11-30T05:10:00.000Z", kind = "gps_off", gpsOn = false)
        assertEquals("{\"at\":\"2026-11-30T05:10:00.000Z\",\"kind\":\"gps_off\",\"gpsOn\":false}", e.toJsonLine())
        val full = TrackingStates.StateEvent(
            at = "2026-11-30T05:12:00.000Z", kind = "permission_changed", permission = "while_in_use", precise = false,
            gpsOn = true, batteryOptimized = false, reason = "user",
        )
        assertEquals(
            "{\"at\":\"2026-11-30T05:12:00.000Z\",\"kind\":\"permission_changed\",\"permission\":\"while_in_use\",\"precise\":false," +
                "\"gpsOn\":true,\"batteryOptimized\":false,\"reason\":\"user\"}",
            full.toJsonLine(),
        )
    }

    @Test
    fun toJsonLine_escapesAndCutsTheReason() {
        val e = TrackingStates.StateEvent(at = "t", kind = "service_stopped", reason = "a\"b\\c\nd" + "x".repeat(300))
        val line = e.toJsonLine()
        assertTrue(line.contains("\"reason\":\"a\\\"b\\\\c\\nd"))
        assertFalse(line.contains("\n"))
        // 200 characters of reason at most (the contract's maxLength).
        val reason = line.substringAfter("\"reason\":\"").substringBeforeLast("\"")
        assertTrue(reason.length < 210)
    }

    @Test
    fun quote_escapesControlCharacters() {
        assertEquals("\"\\u0001\"", TrackingStates.quote("\u0001"))
        assertEquals("\"\\t\"", TrackingStates.quote("\t"))
    }

    @Test
    fun capped_keepsTheNewest() {
        val lines = (1..5).map { "$it" }
        assertEquals(listOf("3", "4", "5"), TrackingStates.capped(lines, max = 3))
        assertEquals(lines, TrackingStates.capped(lines, max = 10))
    }

    // FR-M-118: tracking stops by itself at the end of the shift (+3 h), also with the app closed.
    @Test
    fun stopTimeReadFromTheDutyFlag() {
        assertEquals(1_765_562_400_000L, TrackingStates.stopAtOf("1765562400000"))
        assertEquals(1_765_562_400_000L, TrackingStates.stopAtOf(" 1765562400000\n"))
        assertEquals("older builds wrote 1: no limit known", 0L, TrackingStates.stopAtOf("1"))
        assertEquals(0L, TrackingStates.stopAtOf(""))
        assertEquals(0L, TrackingStates.stopAtOf(null))
        assertEquals(0L, TrackingStates.stopAtOf("on"))
    }

    @Test
    fun pastStopOnlyWhenALimitIsKnownAndHasPassed() {
        assertFalse(TrackingStates.pastStop(nowMs = 100L, stopAtMs = 0L))
        assertFalse(TrackingStates.pastStop(nowMs = 99L, stopAtMs = 100L))
        assertTrue(TrackingStates.pastStop(nowMs = 100L, stopAtMs = 100L))
        assertTrue(TrackingStates.pastStop(nowMs = 5_000L, stopAtMs = 100L))
    }
}
