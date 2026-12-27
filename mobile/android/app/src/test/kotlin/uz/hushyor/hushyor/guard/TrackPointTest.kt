package uz.hushyor.hushyor.guard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TrackPointTest {
    private fun p(minute: Int, lat: Double = 41.3) =
        TrackPoint(time = minute * 60_000L, lat = lat, lon = 69.2, accuracy = 10f)

    @Test
    fun distance() {
        assertEquals(111_195.0, p(0, 41.0).distanceTo(p(0, 42.0)), 5.0)
    }

    @Test
    fun savesFirstMovedAndOldPoints() {
        assertTrue(p(0).worthSaving(null))
        assertFalse("bir joyda, 5 daqiqa", p(5).worthSaving(p(0)))
        assertTrue("bir joyda, 15 daqiqa", p(15).worthSaving(p(0)))
        assertTrue("~111 m siljigan", p(5, 41.301).worthSaving(p(0)))
        assertFalse("eski yoki takror nuqta", p(0, 41.4).worthSaving(p(0)))
    }
}
