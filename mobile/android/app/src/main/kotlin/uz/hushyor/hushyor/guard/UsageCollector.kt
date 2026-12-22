package uz.hushyor.hushyor.guard

import android.Manifest
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit

/**
 * UsageStatsManager hodisalaridan kunlik va soatlik foreground vaqtini
 * hisoblaydi (HUSHYOR.md §11.2 usage/UsageCollector).
 */
object UsageCollector {
    data class DayUsage(
        val day: LocalDate,
        /** package → sekund */
        val seconds: Map<String, Long>,
        /** package → ochilishlar soni */
        val launches: Map<String, Int>,
        /** (soat, package) → sekund */
        val hourly: Map<Pair<Int, String>, Long>,
    ) {
        val totalSeconds: Long get() = seconds.values.sum()
    }

    // UsageEvents.Event turlari (minSdk 26 uchun raqam bilan).
    private const val RESUMED = 1 // MOVE_TO_FOREGROUND / ACTIVITY_RESUMED
    private const val PAUSED = 2 // MOVE_TO_BACKGROUND / ACTIVITY_PAUSED
    private const val SCREEN_NON_INTERACTIVE = 16
    private const val KEYGUARD_SHOWN = 17
    private const val DEVICE_SHUTDOWN = 26

    /** Bitta ilovaga qaytish shu oraliqdan qisqa bo'lsa, yangi ochilish emas. */
    private const val RELAUNCH_GAP_MS = 5_000L

    /** Yarim tundan oldin ochilgan ilovani ushlash uchun ortga qarash. */
    private const val LOOKBACK_MS = 6 * 3_600_000L

    fun hasPermission(context: Context): Boolean {
        val ops = context.getSystemService(AppOpsManager::class.java)
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ops.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName,
            )
        } else {
            @Suppress("DEPRECATION")
            ops.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName,
            )
        }
        return when (mode) {
            AppOpsManager.MODE_ALLOWED -> true
            // Ba'zi firmwarelarda (masalan, Xiaomi) ruxsat berilgach ham
            // MODE_DEFAULT qaytadi: unda oddiy permission tekshiriladi.
            AppOpsManager.MODE_DEFAULT ->
                context.checkCallingOrSelfPermission(
                    Manifest.permission.PACKAGE_USAGE_STATS,
                ) == PackageManager.PERMISSION_GRANTED || canQuery(context)
            else -> canQuery(context)
        }
    }

    /** Oxirgi yuzaki chora: ma'lumot haqiqatan o'qilyaptimi. */
    private fun canQuery(context: Context): Boolean = runCatching {
        val usm = context.getSystemService(UsageStatsManager::class.java)
        val now = System.currentTimeMillis()
        usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, now - 86_400_000L, now)
            .isNotEmpty()
    }.getOrDefault(false)

    fun collect(
        context: Context,
        day: LocalDate,
        tracked: Set<String>,
        ignored: Set<String>,
        zone: ZoneId = ZoneId.systemDefault(),
    ): DayUsage {
        val dayStart = day.atStartOfDay(zone).toInstant().toEpochMilli()
        val dayEnd = minOf(
            day.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli(),
            System.currentTimeMillis(),
        )
        val seconds = HashMap<String, Long>()
        val launches = HashMap<String, Int>()
        val hourly = HashMap<Pair<Int, String>, Long>()
        if (dayEnd <= dayStart) return DayUsage(day, seconds, launches, hourly)

        fun add(pkg: String, from: Long, to: Long) {
            var a = maxOf(from, dayStart)
            val b = minOf(to, dayEnd)
            while (a < b) {
                val zdt = Instant.ofEpochMilli(a).atZone(zone)
                val nextHour = zdt.truncatedTo(ChronoUnit.HOURS).plusHours(1)
                    .toInstant().toEpochMilli()
                val segEnd = minOf(b, nextHour)
                val ms = segEnd - a
                seconds[pkg] = (seconds[pkg] ?: 0L) + ms
                val key = zdt.hour to pkg
                hourly[key] = (hourly[key] ?: 0L) + ms
                a = segEnd
            }
        }

        val usm = context.getSystemService(UsageStatsManager::class.java)
        val events = usm.queryEvents(dayStart - LOOKBACK_MS, dayEnd)
        val e = UsageEvents.Event()
        var current: String? = null
        var currentStart = 0L
        var lastPkg: String? = null
        var lastEnd = 0L

        fun close(at: Long) {
            val pkg = current ?: return
            add(pkg, currentStart, at)
            lastPkg = pkg
            lastEnd = at
            current = null
        }

        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            val t = e.timeStamp
            when (e.eventType) {
                RESUMED -> {
                    val pkg = e.packageName
                    if (pkg == current) continue
                    close(t)
                    if (pkg in ignored || pkg !in tracked) continue
                    current = pkg
                    currentStart = t
                    val relaunch = pkg == lastPkg && t - lastEnd < RELAUNCH_GAP_MS
                    if (!relaunch && t >= dayStart) launches[pkg] = (launches[pkg] ?: 0) + 1
                }
                PAUSED -> if (e.packageName == current) close(t)
                SCREEN_NON_INTERACTIVE, KEYGUARD_SHOWN, DEVICE_SHUTDOWN -> close(t)
            }
        }
        close(dayEnd)

        return DayUsage(
            day = day,
            seconds = seconds.mapValues { it.value / 1000 }.filterValues { it > 0 },
            launches = launches,
            hourly = hourly.mapValues { it.value / 1000 }.filterValues { it > 0 },
        )
    }
}
