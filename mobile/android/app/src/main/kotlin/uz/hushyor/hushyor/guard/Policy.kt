package uz.hushyor.hushyor.guard

import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.LocalTime
import java.time.OffsetDateTime
import java.time.ZoneId

/** Kun va soat hisobi: telefon mintaqasi o'zgarsa ham limit yangilanib ketmaydi. */
val TASHKENT: ZoneId = ZoneId.of("Asia/Tashkent")

/** Ota-ona qo'ygan qoidalar hujjati (HUSHYOR.md §8.6). */
data class Policy(
    val apps: Map<String, AppRule> = emptyMap(),
    val schedules: List<Schedule> = emptyList(),
    val overrides: List<Override> = emptyList(),
    val zone: ZoneId = TASHKENT,
    val childName: String? = null,
    val childAvatar: String? = null,
) {
    /** [days]: bitmask, Dushanba = 1 … Yakshanba = 64. */
    data class AppRule(val mode: String, val dailyLimitMinutes: Int?, val days: Int = 127)

    /** [end] <= [start] bo'lsa, vaqt yarim tundan o'tadi (22:00–07:00). */
    data class Schedule(
        val kind: String,
        val title: String,
        val start: LocalTime,
        val end: LocalTime,
        val days: Int = 127,
        val allowedPackages: Set<String> = emptySet(),
    )

    /** [kind]: "extra_time" (qo'shimcha vaqt) yoki "lock" (hozir qulflash). */
    data class Override(
        val kind: String,
        val pkg: String?,
        val minutes: Int,
        val startsAt: Instant,
        val endsAt: Instant,
    )

    companion object {
        fun parse(json: String?): Policy {
            if (json.isNullOrBlank()) return Policy()
            val root = runCatching { JSONObject(json) }.getOrNull() ?: return Policy()
            val child = root.optJSONObject("child")
            return Policy(
                apps = root.optJSONArray("apps").objects { a ->
                    a.getString("package") to AppRule(
                        mode = a.optString("mode", "allowed"),
                        dailyLimitMinutes = if (a.isNull("daily_limit_minutes")) null
                        else a.optInt("daily_limit_minutes"),
                        days = a.optInt("days", 127),
                    )
                }.toMap(),
                schedules = root.optJSONArray("schedules").objects { s ->
                    val allowed = s.optJSONArray("allowed_packages")
                    Schedule(
                        kind = s.optString("kind"),
                        title = s.optString("title"),
                        start = LocalTime.parse(s.getString("start")),
                        end = LocalTime.parse(s.getString("end")),
                        days = s.optInt("days", 127),
                        allowedPackages = (0 until (allowed?.length() ?: 0))
                            .map { allowed!!.getString(it) }.toSet(),
                    )
                },
                overrides = root.optJSONArray("overrides").objects { o ->
                    Override(
                        kind = o.getString("kind"),
                        pkg = if (o.isNull("package")) null else o.optString("package"),
                        minutes = o.optInt("minutes", 0),
                        startsAt = OffsetDateTime.parse(o.getString("starts_at")).toInstant(),
                        endsAt = OffsetDateTime.parse(o.getString("ends_at")).toInstant(),
                    )
                },
                zone = runCatching { ZoneId.of(root.getString("timezone")) }
                    .getOrDefault(TASHKENT),
                childName = child?.optString("name")?.ifBlank { null },
                childAvatar = child?.optString("avatar")?.ifBlank { null },
            )
        }

        /** Bitta buzuq element qolgan qoidalarni bekor qilmaydi. */
        private fun <T> JSONArray?.objects(map: (JSONObject) -> T): List<T> {
            this ?: return emptyList()
            return (0 until length()).mapNotNull { i ->
                runCatching { map(getJSONObject(i)) }.getOrNull()
            }
        }
    }
}
