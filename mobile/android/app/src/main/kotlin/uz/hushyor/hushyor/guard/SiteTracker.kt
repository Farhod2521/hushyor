package uz.hushyor.hushyor.guard

import android.content.Context
import android.view.accessibility.AccessibilityNodeInfo
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

/**
 * Brauzerda ochilgan saytlar: manzil qatoridan faqat sayt nomi (domen)
 * olinadi — to'liq manzil, sahifa matni, xabar va suratlar o'qilmaydi.
 * Kun bo'yicha telefonda saqlanadi va sinxronlashda ota-onaga yuboriladi.
 */
object SiteTracker {

    /** Brauzer → manzil qatori elementining id'si. */
    private val urlBars = mapOf(
        "com.android.chrome" to "url_bar",
        "com.chrome.beta" to "url_bar",
        "com.chrome.dev" to "url_bar",
        "com.microsoft.emmx" to "url_bar",
        "com.brave.browser" to "url_bar",
        "com.kiwibrowser.browser" to "url_bar",
        "org.mozilla.firefox" to "mozac_browser_toolbar_url_view",
        "org.mozilla.firefox_beta" to "mozac_browser_toolbar_url_view",
        "com.sec.android.app.sbrowser" to "location_bar_edit_text",
        "com.opera.browser" to "url_field",
        "com.opera.mini.native" to "url_field",
        "com.yandex.browser" to "bro_omnibar_address_title_text",
        "com.mi.globalbrowser" to "url",
        "com.android.browser" to "url",
        "com.duckduckgo.mobile.android" to "omnibarTextInput",
    )

    private const val PREFS = "hushyor_sites"

    /** Bitta hodisa oralig'ida hisoblanadigan eng ko'p vaqt. */
    private const val MAX_STEP_MS = 90_000L

    private val domainRe = Regex("^[a-z0-9-]+(\\.[a-z0-9-]+)+$")

    private data class Site(
        var visits: Int,
        var seconds: Long,
        var browser: String?,
        var firstAt: Long,
        var lastAt: Long,
    )

    private var day: LocalDate? = null
    private val sites = HashMap<String, Site>()
    private var current: String? = null
    private var currentBrowser: String? = null
    private var since = 0L

    fun isBrowser(pkg: String) = pkg in urlBars

    /** Brauzer oynasidagi manzil qatorini o'qiydi (asosiy oqimda chaqiriladi). */
    fun readDomain(pkg: String, root: AccessibilityNodeInfo?): String? {
        root ?: return null
        val id = urlBars[pkg] ?: return null
        val node = root.findAccessibilityNodeInfosByViewId("$pkg:id/$id").firstOrNull()
            ?: return null
        // Foydalanuvchi hali yozayotgan bo'lsa (qidiruv matni) — hisoblanmaydi.
        if (node.isFocused) return null
        return toDomain(node.text?.toString())
    }

    /** "https://www.youtube.com/watch?v=…" → "youtube.com". */
    fun toDomain(raw: String?): String? {
        var t = raw?.trim()?.lowercase() ?: return null
        if (t.isEmpty() || t.contains(' ')) return null
        t = t.substringAfter("://").substringBefore('/').substringBefore('?')
            .substringBefore('#').substringBefore(':').removePrefix("www.").removePrefix("m.")
        return t.takeIf { it.length <= 253 && domainRe.matches(it) }
    }

    @Synchronized
    fun observe(context: Context, domain: String, browser: String) {
        val now = System.currentTimeMillis()
        load(context)
        if (domain == current) {
            flush(now)
        } else {
            flush(now)
            current = domain
            currentBrowser = browser
            val s = sites.getOrPut(domain) { Site(0, 0, browser, now, now) }
            s.visits += 1
            s.browser = browser
            s.lastAt = now
        }
        since = now
        save(context)
    }

    /** Brauzerdan chiqildi (boshqa ilova ochildi). */
    @Synchronized
    fun leave(context: Context) {
        if (current == null) return
        load(context)
        flush(System.currentTimeMillis())
        current = null
        save(context)
    }

    /** Brauzer ochiq turibdi: o'tgan vaqt qo'shiladi (har 30 soniyada). */
    @Synchronized
    fun tick(context: Context, foreground: String?) {
        if (current == null) return
        if (foreground != currentBrowser) {
            leave(context)
            return
        }
        load(context)
        flush(System.currentTimeMillis())
        save(context)
    }

    private fun flush(now: Long) {
        val d = current ?: return
        val step = (now - since).coerceIn(0, MAX_STEP_MS)
        sites[d]?.let {
            it.seconds += step / 1000
            it.lastAt = now
        }
        since = now
    }

    /** Sinxronlash uchun: shu kunning saytlari (JSON). */
    @Synchronized
    fun snapshot(context: Context, date: LocalDate): List<JSONObject> {
        val map = if (date == LocalDate.now()) {
            load(context)
            sites.toMap()
        } else {
            parse(prefs(context).getString(date.toString(), null))
        }
        val zone = ZoneId.systemDefault()
        fun iso(ms: Long) = Instant.ofEpochMilli(ms).atZone(zone).toOffsetDateTime().toString()
        return map.entries
            .sortedByDescending { it.value.lastAt }
            .take(500)
            .map { (domain, s) ->
                JSONObject()
                    .put("domain", domain)
                    .put("visits", s.visits)
                    .put("seconds", s.seconds.coerceAtMost(86_400))
                    .put("browser", s.browser)
                    .put("first_at", iso(s.firstAt))
                    .put("last_at", iso(s.lastAt))
            }
    }

    private fun load(context: Context) {
        val today = LocalDate.now()
        if (day == today) return
        if (day != null) current = null
        day = today
        sites.clear()
        sites.putAll(parse(prefs(context).getString(today.toString(), null)))
        // Eski kunlar: faqat kechagi qoladi.
        val keep = setOf(today.toString(), today.minusDays(1).toString())
        val p = prefs(context)
        val old = p.all.keys.filter { it !in keep }
        if (old.isNotEmpty()) p.edit().apply { old.forEach { remove(it) } }.apply()
    }

    private fun save(context: Context) {
        val json = JSONObject()
        sites.forEach { (domain, s) ->
            json.put(
                domain,
                JSONObject()
                    .put("v", s.visits).put("s", s.seconds).put("b", s.browser)
                    .put("f", s.firstAt).put("l", s.lastAt),
            )
        }
        prefs(context).edit().putString(day.toString(), json.toString()).apply()
    }

    private fun parse(raw: String?): Map<String, Site> {
        if (raw.isNullOrBlank()) return emptyMap()
        return runCatching {
            val json = JSONObject(raw)
            buildMap {
                json.keys().forEach { k ->
                    val o = json.getJSONObject(k)
                    put(
                        k,
                        Site(
                            o.optInt("v"), o.optLong("s"),
                            o.optString("b").ifBlank { null },
                            o.optLong("f"), o.optLong("l"),
                        ),
                    )
                }
            }
        }.getOrDefault(emptyMap())
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
