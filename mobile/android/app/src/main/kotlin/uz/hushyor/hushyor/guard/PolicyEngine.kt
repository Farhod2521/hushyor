package uz.hushyor.hushyor.guard

import java.time.LocalDate
import java.time.ZonedDateTime

/**
 * Ilovani hozir ochish mumkinmi (HUSHYOR.md §11.3). Android'ga bog'liq emas,
 * unit testlar bilan tekshiriladi.
 *
 * Tartib: doim ruxsat etilganlar → qulf → bloklangan ilova → kun tartibi →
 * kunlik limit. Qo'shimcha vaqt kun tartibi va limitni yumshatadi, lekin
 * qulf va butunlay bloklangan ilovani ochmaydi.
 */
object PolicyEngine {
    enum class Reason { LOCKED, BLOCKED, SCHEDULE, LIMIT }

    sealed interface Decision {
        data object Allow : Decision

        data class Block(
            val reason: Reason,
            val until: ZonedDateTime? = null,
            val schedule: Policy.Schedule? = null,
        ) : Decision
    }

    data class ActiveSchedule(val schedule: Policy.Schedule, val until: ZonedDateTime)

    /**
     * [launchable] — foydalanuvchi o'zi ochadigan ilova (belgisi bor). Qulf va
     * kun tartibi faqat shularni to'sadi: qo'ng'iroq oynasi, ruxsat so'rovi
     * kabi tizim oynalari ishlayveradi.
     * [usedSeconds] — bugungi foydalanish; faqat limit bor bo'lsa hisoblanadi.
     */
    fun decide(
        policy: Policy,
        pkg: String,
        at: ZonedDateTime,
        alwaysAllowed: Set<String>,
        launchable: Boolean = true,
        usedSeconds: () -> Long,
    ): Decision {
        if (pkg in alwaysAllowed) return Decision.Allow
        val now = at.withZoneSameInstant(policy.zone)

        if (launchable) {
            lockedUntil(policy, now)?.let { return Decision.Block(Reason.LOCKED, it) }
        }

        val rule = ruleFor(policy, pkg, now)
        if (rule?.mode == "blocked") return Decision.Block(Reason.BLOCKED)

        if (launchable && !hasExtraWindow(policy, pkg, now)) {
            activeSchedule(policy, now, pkg)?.let {
                return Decision.Block(Reason.SCHEDULE, it.until, it.schedule)
            }
        }

        val limit = limitMinutes(policy, pkg, now) ?: return Decision.Allow
        if (usedSeconds() < limit * 60L) return Decision.Allow
        val midnight = now.toLocalDate().plusDays(1).atStartOfDay(policy.zone)
        return Decision.Block(Reason.LIMIT, midnight)
    }

    /** Bugun shu ilovaga qoida amal qiladimi. */
    fun ruleFor(policy: Policy, pkg: String, at: ZonedDateTime): Policy.AppRule? =
        policy.apps[pkg]?.takeIf {
            onDay(it.days, at.withZoneSameInstant(policy.zone).toLocalDate())
        }

    /** Bugungi limit, tasdiqlangan qo'shimcha daqiqalar bilan; null — limitsiz. */
    fun limitMinutes(policy: Policy, pkg: String, at: ZonedDateTime): Int? {
        val rule = ruleFor(policy, pkg, at)?.takeIf { it.mode == "limited" } ?: return null
        val limit = rule.dailyLimitMinutes ?: return null
        val today = at.withZoneSameInstant(policy.zone).toLocalDate()
        return limit + extras(policy, pkg)
            .filter { it.startsAt.atZone(policy.zone).toLocalDate() == today }
            .sumOf { it.minutes }
    }

    fun lockedUntil(policy: Policy, at: ZonedDateTime): ZonedDateTime? =
        policy.overrides
            .filter { it.kind == "lock" && it.endsAt > at.toInstant() }
            .maxOfOrNull { it.endsAt }
            ?.atZone(policy.zone)

    /**
     * Hozir amal qilayotgan jadval; bir nechta bo'lsa, eng kech tugaydigani.
     * [pkg] berilsa, shu ilovaga ruxsat bergan jadvallar hisobga olinmaydi.
     */
    fun activeSchedule(policy: Policy, at: ZonedDateTime, pkg: String? = null): ActiveSchedule? {
        val now = at.withZoneSameInstant(policy.zone)
        return policy.schedules
            .filter { pkg == null || pkg !in it.allowedPackages }
            .mapNotNull { s -> endOf(s, now)?.let { ActiveSchedule(s, it) } }
            .maxByOrNull { it.until.toInstant() }
    }

    private fun endOf(s: Policy.Schedule, now: ZonedDateTime): ZonedDateTime? {
        val today = now.toLocalDate()
        val time = now.toLocalTime()
        val endDay = when {
            s.start < s.end ->
                today.takeIf { onDay(s.days, today) && time >= s.start && time < s.end }
            // Yarim tundan o'tadi: kechqurungi qismi bugungi kunga,
            // ertalabki qismi kecha boshlangan jadvalga tegishli.
            onDay(s.days, today) && time >= s.start -> today.plusDays(1)
            onDay(s.days, today.minusDays(1)) && time < s.end -> today
            else -> null
        } ?: return null
        return endDay.atTime(s.end).atZone(now.zone)
    }

    /** Qo'shimcha vaqt tasdiqlangan paytdan shuncha daqiqa kun tartibi to'smaydi. */
    private fun hasExtraWindow(policy: Policy, pkg: String, now: ZonedDateTime): Boolean =
        extras(policy, pkg).any {
            now.toInstant() < it.startsAt.plusSeconds(it.minutes * 60L)
        }

    private fun extras(policy: Policy, pkg: String) =
        policy.overrides.filter { it.kind == "extra_time" && (it.pkg == null || it.pkg == pkg) }

    private fun onDay(days: Int, day: LocalDate): Boolean =
        days and (1 shl (day.dayOfWeek.value - 1)) != 0
}
