package uz.hushyor.hushyor.guard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import uz.hushyor.hushyor.guard.PolicyEngine.Decision
import uz.hushyor.hushyor.guard.PolicyEngine.Reason
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime

class PolicyEngineTest {
    private val zone = ZoneId.of("Asia/Tashkent")
    private val app = "com.google.android.youtube"
    private val dialer = "com.android.dialer"

    private val sleep = Policy.Schedule(
        "sleep", "Uyqu vaqti", LocalTime.of(22, 0), LocalTime.of(7, 0),
    )

    /** 2026-12-21 — dushanba. */
    private fun at(day: Int, hour: Int, minute: Int = 0) =
        ZonedDateTime.of(2026, 12, day, hour, minute, 0, 0, zone)

    private fun decide(
        policy: Policy,
        now: ZonedDateTime,
        used: Long = 0,
        pkg: String = app,
        launchable: Boolean = true,
    ) = PolicyEngine.decide(policy, pkg, now, setOf(dialer), launchable) { used }

    private fun reason(d: Decision) = (d as? Decision.Block)?.reason

    private fun extra(start: ZonedDateTime, minutes: Int, pkg: String? = app) = Policy.Override(
        "extra_time", pkg, minutes, start.toInstant(),
        maxOf(
            start.toLocalDate().plusDays(1).atStartOfDay(zone).toInstant(),
            start.plusMinutes(minutes.toLong()).toInstant(),
        ),
    )

    private fun lock(from: ZonedDateTime, minutes: Long) = Policy.Override(
        "lock", null, minutes.toInt(), from.toInstant(), from.plusMinutes(minutes).toInstant(),
    )

    @Test
    fun `yarim tundan otadigan jadval`() {
        val p = Policy(schedules = listOf(sleep))
        assertEquals(Decision.Allow, decide(p, at(21, 21, 59)))
        val evening = decide(p, at(21, 22, 0)) as Decision.Block
        assertEquals(Reason.SCHEDULE, evening.reason)
        assertEquals(at(22, 7), evening.until)
        val morning = decide(p, at(22, 6, 59)) as Decision.Block
        assertEquals(at(22, 7), morning.until)
        assertEquals(Decision.Allow, decide(p, at(22, 7, 0)))
    }

    @Test
    fun `jadval kuni boshlangan kun boyicha`() {
        // Faqat dushanba: seshanba tongida ham amal qiladi, dushanba tongida yo'q.
        val p = Policy(schedules = listOf(sleep.copy(days = 1)))
        assertEquals(Decision.Allow, decide(p, at(21, 3)))
        assertEquals(Reason.SCHEDULE, reason(decide(p, at(21, 23))))
        assertEquals(Reason.SCHEDULE, reason(decide(p, at(22, 3))))
        assertEquals(Decision.Allow, decide(p, at(22, 23)))
    }

    @Test
    fun `kunduzgi jadval va ruxsat etilgan ilova`() {
        val school = Policy.Schedule(
            "school", "Dars", LocalTime.of(8, 0), LocalTime.of(13, 0), 31, setOf("uz.kundalik"),
        )
        val p = Policy(schedules = listOf(school))
        assertEquals(Reason.SCHEDULE, reason(decide(p, at(21, 8))))
        assertEquals(Decision.Allow, decide(p, at(21, 13)))
        assertEquals(Decision.Allow, decide(p, at(26, 10))) // shanba
        assertEquals(Decision.Allow, decide(p, at(21, 10), pkg = "uz.kundalik"))
        // Boshqa jadval ruxsat bermasa, ilova baribir yopiq.
        val both = Policy(schedules = listOf(school, school.copy(allowedPackages = emptySet())))
        assertEquals(Reason.SCHEDULE, reason(decide(both, at(21, 10), pkg = "uz.kundalik")))
    }

    @Test
    fun `ustma-ust jadvallarda eng kech tugaydigani`() {
        val nap = sleep.copy(start = LocalTime.of(23, 0), end = LocalTime.of(9, 0))
        val p = Policy(schedules = listOf(nap, sleep))
        assertEquals(at(22, 9), PolicyEngine.activeSchedule(p, at(21, 23, 30))?.until)
    }

    @Test
    fun `telefon boshqa vaqt mintaqasida bolsa ham Toshkent vaqti`() {
        val p = Policy(schedules = listOf(sleep))
        val utc = at(21, 22, 30).withZoneSameInstant(ZoneId.of("UTC"))
        assertEquals(Reason.SCHEDULE, reason(decide(p, utc)))
    }

    @Test
    fun `doim ruxsat etilgan ilova hech qachon bloklanmaydi`() {
        val now = at(21, 23)
        val p = Policy(
            apps = mapOf(dialer to Policy.AppRule("blocked", null)),
            schedules = listOf(sleep),
            overrides = listOf(lock(now, 60)),
        )
        assertEquals(Decision.Allow, decide(p, now, pkg = dialer))
    }

    @Test
    fun `tizim oynalari qulf va jadvalda toosilmaydi`() {
        val now = at(21, 23)
        val p = Policy(schedules = listOf(sleep), overrides = listOf(lock(now, 60)))
        assertEquals(
            Decision.Allow, decide(p, now, pkg = "com.android.incallui", launchable = false),
        )
    }

    @Test
    fun `qulf muddati tugaguncha`() {
        val p = Policy(overrides = listOf(lock(at(21, 15), 60)))
        val d = decide(p, at(21, 15, 59)) as Decision.Block
        assertEquals(Reason.LOCKED, d.reason)
        assertEquals(at(21, 16), d.until)
        assertEquals(Decision.Allow, decide(p, at(21, 16)))
    }

    @Test
    fun `limit va qoshimcha vaqt`() {
        val limited = mapOf(app to Policy.AppRule("limited", 60))
        val p = Policy(apps = limited)
        assertEquals(Decision.Allow, decide(p, at(21, 15), used = 3599))
        val d = decide(p, at(21, 15), used = 3600) as Decision.Block
        assertEquals(Reason.LIMIT, d.reason)
        assertEquals(at(22, 0), d.until)

        val more = Policy(apps = limited, overrides = listOf(extra(at(21, 15), 30)))
        // Kun oxirigacha limitga qo'shiladi, faqat 30 daqiqa ichida emas.
        assertEquals(Decision.Allow, decide(more, at(21, 20), used = 89 * 60))
        assertEquals(Reason.LIMIT, reason(decide(more, at(21, 20), used = 90 * 60)))
        assertEquals(60, PolicyEngine.limitMinutes(more, app, at(22, 10)))
        // Boshqa ilovaga berilgan vaqt hisobga olinmaydi, umumiysi olinadi.
        val other = Policy(apps = limited, overrides = listOf(extra(at(21, 15), 30, "x")))
        assertEquals(60, PolicyEngine.limitMinutes(other, app, at(21, 16)))
        val all = Policy(apps = limited, overrides = listOf(extra(at(21, 15), 30, null)))
        assertEquals(90, PolicyEngine.limitMinutes(all, app, at(21, 16)))
    }

    @Test
    fun `qoshimcha vaqt jadvalni vaqtincha ochadi`() {
        val p = Policy(schedules = listOf(sleep), overrides = listOf(extra(at(21, 23, 45), 30)))
        assertEquals(Decision.Allow, decide(p, at(21, 23, 50)))
        assertEquals(Decision.Allow, decide(p, at(22, 0, 14)))
        assertEquals(Reason.SCHEDULE, reason(decide(p, at(22, 0, 15))))
        assertEquals(Reason.SCHEDULE, reason(decide(p, at(21, 23, 50), pkg = "x")))
    }

    @Test
    fun `qoshimcha vaqt qulf va bloklangan ilovani ochmaydi`() {
        val now = at(21, 15)
        val e = extra(now, 30)
        val locked = Policy(overrides = listOf(e, lock(now, 60)))
        assertEquals(Reason.LOCKED, reason(decide(locked, now)))
        val blocked = Policy(mapOf(app to Policy.AppRule("blocked", null)), overrides = listOf(e))
        assertEquals(Reason.BLOCKED, reason(decide(blocked, now)))
    }

    @Test
    fun `qoida faqat tanlangan kunlarda`() {
        val p = Policy(apps = mapOf(app to Policy.AppRule("blocked", null, days = 1)))
        assertEquals(Reason.BLOCKED, reason(decide(p, at(21, 15))))
        assertEquals(Decision.Allow, decide(p, at(22, 15)))
    }

    @Test
    fun `server javobini oqish`() {
        val p = Policy.parse(
            """{"version":4,"timezone":"Asia/Tashkent","child":{"name":"Ali","avatar":"boy_1"},
            "apps":[{"package":"a","mode":"limited","daily_limit_minutes":45,"days":127},
                    {"mode":"blocked"}],
            "schedules":[{"kind":"sleep","title":"Uyqu","start":"22:00","end":"07:00","days":127,
                          "allowed_packages":["b"]}],
            "overrides":[{"kind":"lock","package":null,"minutes":30,
              "starts_at":"2026-12-21T10:00:00.123456Z","ends_at":"2026-12-21T10:30:00.123456Z"}]}""",
        )
        assertEquals("Ali", p.childName)
        assertEquals(setOf("a"), p.apps.keys) // buzuq element tashlab ketiladi
        assertEquals(45, p.apps["a"]?.dailyLimitMinutes)
        assertEquals(setOf("b"), p.schedules.single().allowedPackages)
        assertNull(p.overrides.single().pkg)
        assertEquals(Reason.LOCKED, reason(decide(p, at(21, 15, 10))))
        assertTrue(Policy.parse("buzuq").apps.isEmpty())
    }
}
