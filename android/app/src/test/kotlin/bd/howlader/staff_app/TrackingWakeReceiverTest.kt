package bd.howlader.staff_app

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** FR-M-091: which pushes restart tracking natively. */
class TrackingWakeReceiverTest {
    private val receive = TrackingWakeReceiver.ACTION_RECEIVE

    @Test
    fun wakeOnDutyStarts() {
        assertTrue(TrackingWakeReceiver.shouldStart(receive, "tracking.wake", onDuty = true))
    }

    @Test
    fun wakeOffDutyDoesNothing() {
        assertFalse(TrackingWakeReceiver.shouldStart(receive, "tracking.wake", onDuty = false))
    }

    @Test
    fun otherTypesDoNothing() {
        for (t in listOf("sync", "tracking.alert", "promise.due", null)) {
            assertFalse(TrackingWakeReceiver.shouldStart(receive, t, onDuty = true))
        }
    }

    @Test
    fun otherActionsDoNothing() {
        assertFalse(TrackingWakeReceiver.shouldStart("android.intent.action.BOOT_COMPLETED", "tracking.wake", onDuty = true))
        assertFalse(TrackingWakeReceiver.shouldStart(null, "tracking.wake", onDuty = true))
    }
}
