package uz.hushyor.hushyor.guard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import uz.hushyor.hushyor.R
import uz.hushyor.hushyor.guard.BlockScreen.Action
import java.time.LocalTime
import java.time.ZonedDateTime

class BlockScreenTest {
    private val until = ZonedDateTime.parse("2026-12-27T07:00:00+05:00[Asia/Tashkent]")

    private fun content(reason: PolicyEngine.Reason, kind: String? = null) =
        BlockScreen.contentFor(
            "Instagram",
            PolicyEngine.Decision.Block(
                reason, until,
                kind?.let { Policy.Schedule(it, "", LocalTime.NOON, LocalTime.NOON) },
            ),
        )

    @Test
    fun `bloklangan ilovada qo'shimcha vaqt so'ralmaydi`() {
        val c = content(PolicyEngine.Reason.BLOCKED)
        assertEquals("Instagram bloklangan", c.title)
        assertEquals(listOf(Action.CLOSE), c.actions)
    }

    @Test
    fun `limitda asosiy tugma - vaqt so'rash`() {
        val c = content(PolicyEngine.Reason.LIMIT)
        assertEquals(Action.REQUEST, c.actions.first())
        assertTrue(c.text.contains("Instagram"))
    }

    @Test
    fun `qulfda asosiy tugma - qo'ng'iroq, vaqt so'ralmaydi`() {
        val c = content(PolicyEngine.Reason.LOCKED)
        assertEquals(listOf(Action.CALL, Action.CLOSE), c.actions)
        assertEquals("07:00", c.opens)
    }

    @Test
    fun `kun tartibida belgi turiga mos, ochilish vaqti ko'rinadi`() {
        val sleep = content(PolicyEngine.Reason.SCHEDULE, "sleep")
        assertEquals(R.drawable.ic_block_sleep, sleep.icon)
        assertEquals("07:00", sleep.opens)
        val school = content(PolicyEngine.Reason.SCHEDULE, "school")
        assertEquals(R.drawable.ic_block_study, school.icon)
        assertEquals("Kun tartibi", school.title)
    }
}
