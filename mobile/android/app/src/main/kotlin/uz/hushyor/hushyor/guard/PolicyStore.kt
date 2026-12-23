package uz.hushyor.hushyor.guard

import android.content.Context
import org.json.JSONObject
import java.time.LocalDate

/**
 * Ota-ona qo'ygan qoidalar (HUSHYOR.md §8.6, `apps` qismi): serverdan
 * `GET /device/policy` orqali olinadi va telefonda saqlanadi, internet
 * bo'lmasa ham oxirgi qoidalar ishlaydi.
 */
object PolicyStore {
    data class AppRule(val mode: String, val dailyLimitMinutes: Int?, val days: Int)

    private const val PREFS = "hushyor_policy"
    private const val KEY_JSON = "json"
    private const val KEY_ETAG = "etag"

    @Volatile private var cache: Map<String, AppRule>? = null

    fun rules(context: Context): Map<String, AppRule> =
        cache ?: parse(prefs(context).getString(KEY_JSON, null)).also { cache = it }

    /** Bugun shu ilovaga qoida amal qiladimi (days: Dushanba = 1-bit). */
    fun ruleFor(context: Context, pkg: String): AppRule? {
        val rule = rules(context)[pkg] ?: return null
        val bit = 1 shl (LocalDate.now().dayOfWeek.value - 1)
        return if (rule.days and bit != 0) rule else null
    }

    /** Serverdan yangilaydi. Qoidalar o'zgargan bo'lsa true. */
    fun sync(context: Context, api: DeviceApi): Boolean {
        val p = prefs(context)
        var etag: String? = null
        val body = api.get("/device/policy", p.getString(KEY_ETAG, null)) { etag = it }
            ?: return false
        p.edit().putString(KEY_JSON, body).putString(KEY_ETAG, etag).apply()
        cache = parse(body)
        return true
    }

    /** Ota-ona qo'ygan ism va avatar (farzand telefonidagi bosh sahifa uchun). */
    fun child(context: Context): Pair<String?, String?> = runCatching {
        val json = prefs(context).getString(KEY_JSON, null) ?: return Pair(null, null)
        val c = JSONObject(json).optJSONObject("child") ?: return Pair(null, null)
        Pair(c.optString("name").ifBlank { null }, c.optString("avatar").ifBlank { null })
    }.getOrDefault(Pair(null, null))

    fun clear(context: Context) {
        prefs(context).edit().clear().apply()
        cache = emptyMap()
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun parse(json: String?): Map<String, AppRule> {
        if (json.isNullOrBlank()) return emptyMap()
        return runCatching {
            val apps = JSONObject(json).optJSONArray("apps") ?: return emptyMap()
            buildMap {
                for (i in 0 until apps.length()) {
                    val a = apps.getJSONObject(i)
                    put(
                        a.getString("package"),
                        AppRule(
                            mode = a.optString("mode", "allowed"),
                            dailyLimitMinutes = if (a.isNull("daily_limit_minutes")) {
                                null
                            } else {
                                a.optInt("daily_limit_minutes")
                            },
                            days = a.optInt("days", 127),
                        ),
                    )
                }
            }
        }.getOrDefault(emptyMap())
    }
}
