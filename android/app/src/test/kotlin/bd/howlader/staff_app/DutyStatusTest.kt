package bd.howlader.staff_app

import org.junit.Assert.assertEquals
import org.junit.Test

/** FR-M-132: the ongoing duty notification's content. */
class DutyStatusTest {
    private val now = 1_765_000_000_000L

    @Test
    fun gps_offWeakOrOn() {
        assertEquals(DutyStatus.Gps.OFF, DutyStatus.gpsOf(false, 5f, now, now))
        assertEquals(DutyStatus.Gps.WEAK, DutyStatus.gpsOf(true, null, null, now))
        assertEquals(DutyStatus.Gps.WEAK, DutyStatus.gpsOf(true, 120f, now, now))
        assertEquals(DutyStatus.Gps.WEAK, DutyStatus.gpsOf(true, 5f, now - DutyStatus.STALE_FIX_MS - 1, now))
        assertEquals(DutyStatus.Gps.ON, DutyStatus.gpsOf(true, 8f, now - 60_000L, now))
    }

    @Test
    fun clock_isDhakaTimeTwelveHour() {
        // 2026-12-13T03:12:00Z = 09:12 in Dhaka; 07:05Z = 1:05 PM; 18:30Z = 12:30 AM next day.
        assertEquals("9:12 AM", DutyStatus.clock(1_797_131_520_000L, false))
        assertEquals("1:05 PM", DutyStatus.clock(1_797_145_500_000L, false))
        assertEquals("12:30 AM", DutyStatus.clock(1_797_186_600_000L, false))
        assertEquals("৯:১২ AM", DutyStatus.clock(1_797_131_520_000L, true))
    }

    @Test
    fun text_showsSinceGpsLastSentAndWaiting() {
        val t = DutyStatus.text(DutyStatus.Labels(), 1_797_131_520_000L, DutyStatus.Gps.ON, 7.6f, 1_797_145_500_000L, 3)
        assertEquals("On duty since 9:12 AM", t.title)
        assertEquals("GPS on (±8 m) · Last sent 1:05 PM · 3 waiting to sync", t.line)
        assertEquals("GPS on (±8 m)\nLast sent 1:05 PM\n3 waiting to sync\nStops when you end work.", t.big)
    }

    @Test
    fun text_withoutStartNothingSentAndNothingWaiting() {
        val t = DutyStatus.text(DutyStatus.Labels(), null, DutyStatus.Gps.WEAK, null, null, 0)
        assertEquals("On duty", t.title)
        assertEquals("GPS weak · Nothing sent yet", t.line)
    }

    @Test
    fun labels_fromTheAppWithBanglaDigits() {
        val l = DutyStatus.Labels.of(mapOf("since" to "ডিউটি শুরু {time}", "waiting" to "{n}টি পাঠানো বাকি", "gpsOn" to "", "digits" to "bn"))
        val t = DutyStatus.text(l, 1_797_131_520_000L, DutyStatus.Gps.ON, 12f, null, 12)
        assertEquals("ডিউটি শুরু ৯:১২ AM", t.title)
        assertEquals("GPS on (±১২ m) · Nothing sent yet · ১২টি পাঠানো বাকি", t.line)
    }
}
