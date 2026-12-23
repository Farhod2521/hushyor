package uz.hushyor.hushyor.guard

import android.accessibilityservice.AccessibilityService
import android.content.ComponentName
import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.inputmethod.InputMethodManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import java.time.LocalDate
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

/**
 * Ilovalarni cheklash (HUSHYOR.md §11.3): ekranda qaysi ilova ochilganini
 * kuzatadi. Ota-ona bloklagan yoki kunlik limiti tugagan ilova ochilsa,
 * telefon bosh ekranga qaytadi va sababi yozilgan oyna chiqadi.
 */
class GuardAccessibilityService : AccessibilityService() {

    private val main = Handler(Looper.getMainLooper())
    private var io: ScheduledExecutorService? = null
    private var overlay: View? = null
    private var foreground: String? = null
    private var lastBlock = 0L
    private var ignored: Set<String> = emptySet()
    private var lastSiteRead = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        ignored = buildIgnored()
        io = Executors.newSingleThreadScheduledExecutor().also {
            // Qoidalarni tez-tez yangilab turadi (304 bo'lsa trafik deyarli yo'q)
            // va ochiq turgan ilovaning limitini tekshiradi.
            it.scheduleWithFixedDelay({ tick() }, 0, POLL_SECONDS, TimeUnit.SECONDS)
        }
    }

    override fun onDestroy() {
        io?.shutdownNow()
        removeOverlay()
        super.onDestroy()
    }

    override fun onInterrupt() = Unit

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        val pkg = event.packageName?.toString() ?: return
        when (event.eventType) {
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED -> {
                if (pkg in ignored) return
                if (foreground != pkg && !SiteTracker.isBrowser(pkg)) {
                    io?.execute { SiteTracker.leave(this) }
                }
                foreground = pkg
                io?.execute { check(pkg) }
                readSite(pkg)
            }
            AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED -> {
                // Brauzerda sahifa almashganda; tez-tez keladi — sekundiga 1 marta.
                if (!SiteTracker.isBrowser(pkg) || pkg != foreground) return
                val now = System.currentTimeMillis()
                if (now - lastSiteRead < SITE_READ_MS) return
                lastSiteRead = now
                readSite(pkg)
            }
        }
    }

    /** Brauzer manzil qatoridan sayt nomi (faqat domen). */
    private fun readSite(pkg: String) {
        if (!SiteTracker.isBrowser(pkg)) return
        val domain = runCatching { SiteTracker.readDomain(pkg, rootInActiveWindow) }
            .getOrNull() ?: return
        io?.execute {
            if (Credentials(this).isLinked) SiteTracker.observe(this, domain, pkg)
        }
    }

    /** Fon oqimida: shu ilovani hozir bloklash kerakmi. */
    private fun check(pkg: String) {
        if (!Credentials(this).isLinked) return
        val rule = PolicyStore.ruleFor(this, pkg) ?: return
        val reason = when (rule.mode) {
            "blocked" -> Reason.BLOCKED
            "limited" -> {
                val limit = rule.dailyLimitMinutes ?: return
                val used = runCatching {
                    UsageCollector.collect(
                        this, LocalDate.now(), setOf(pkg), AppInventory.launchers(this),
                    ).seconds[pkg] ?: 0L
                }.getOrDefault(0L)
                if (used >= limit * 60L) Reason.LIMIT else return
            }
            else -> return
        }
        main.post { block(pkg, reason) }
    }

    private fun tick() {
        val creds = Credentials(this)
        val base = creds.apiBaseUrl
        val token = creds.deviceToken
        if (base != null && token != null && !creds.unlinked) {
            runCatching { PolicyStore.sync(this, DeviceApi(base, token)) }
                .onFailure { if (it is DeviceApi.Unauthorized) creds.unlinked = true }
            // Zaxira: doimiy xizmat to'xtatilgan bo'lsa, shu yerdan ham
            // ota-onaga yuboriladi va xizmat qayta ishga tushiriladi.
            if (System.currentTimeMillis() - creds.lastSyncAt > BACKUP_SYNC_MS) {
                runCatching { SyncWorker.runSync(this, full = false) }
                GuardSyncService.start(this)
            }
        }
        foreground?.let { check(it) }
        SiteTracker.tick(this, foreground)
    }

    private fun block(pkg: String, reason: Reason) {
        // Ilova hali ham ekranda bo'lsa (foydalanuvchi allaqachon chiqmagan).
        if (foreground != pkg) return
        val now = System.currentTimeMillis()
        if (now - lastBlock < 1_500) return
        lastBlock = now
        performGlobalAction(GLOBAL_ACTION_HOME)
        foreground = null
        showOverlay(appLabel(pkg), reason)
    }

    private fun appLabel(pkg: String): String = runCatching {
        val pm = packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    }.getOrDefault(pkg)

    private fun showOverlay(label: String, reason: Reason) {
        removeOverlay()
        val wm = getSystemService(WindowManager::class.java)
        val view = buildOverlay(label, reason)
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        )
        runCatching { wm.addView(view, params) }.onSuccess {
            overlay = view
            main.postDelayed({ removeOverlay() }, 8_000)
        }
    }

    private fun removeOverlay() {
        val v = overlay ?: return
        overlay = null
        runCatching { getSystemService(WindowManager::class.java).removeView(v) }
    }

    private fun dp(v: Int): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics,
    ).toInt()

    private fun buildOverlay(label: String, reason: Reason): View {
        val title = when (reason) {
            Reason.BLOCKED -> "$label bloklangan"
            Reason.LIMIT -> "$label uchun bugungi vaqt tugadi"
        }
        val text = when (reason) {
            Reason.BLOCKED -> "Bu ilovani ota-onangiz bloklab qo‘ygan."
            Reason.LIMIT -> "Ota-onangiz qo‘ygan kunlik limit tugadi. Ertaga yana ochiladi."
        }
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(32), dp(32), dp(32), dp(32))
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(Color.parseColor("#1E5BFF"), Color.parseColor("#0B35D1")),
            )
            isClickable = true
            addView(
                TextView(context).apply {
                    this.text = "\uD83D\uDEAB"
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 64f)
                    gravity = Gravity.CENTER
                },
            )
            addView(
                TextView(context).apply {
                    this.text = title
                    setTextColor(Color.WHITE)
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 26f)
                    typeface = Typeface.DEFAULT_BOLD
                    gravity = Gravity.CENTER
                    setPadding(0, dp(24), 0, dp(12))
                },
            )
            addView(
                TextView(context).apply {
                    this.text = text
                    setTextColor(Color.argb(220, 255, 255, 255))
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
                    gravity = Gravity.CENTER
                },
            )
            addView(
                Button(context).apply {
                    this.text = "Tushunarli"
                    isAllCaps = false
                    setTextColor(Color.parseColor("#1E5BFF"))
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
                    background = GradientDrawable().apply {
                        setColor(Color.WHITE)
                        cornerRadius = dp(28).toFloat()
                    }
                    setOnClickListener { removeOverlay() }
                    layoutParams = LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, dp(56),
                    ).apply { topMargin = dp(40) }
                },
            )
        }
    }

    /** Hech qachon bloklanmaydigan paketlar: o'zimiz, launcher, tizim, klaviatura. */
    private fun buildIgnored(): Set<String> {
        val keyboards = runCatching {
            getSystemService(InputMethodManager::class.java)
                .enabledInputMethodList.map { it.packageName }
        }.getOrDefault(emptyList())
        return buildSet {
            add(packageName)
            add("com.android.systemui")
            addAll(AppInventory.launchers(this@GuardAccessibilityService))
            addAll(keyboards)
        }
    }

    private enum class Reason { BLOCKED, LIMIT }

    companion object {
        private const val POLL_SECONDS = 30L
        private const val BACKUP_SYNC_MS = 2 * 60_000L
        private const val SITE_READ_MS = 1_000L

        /** Foydalanuvchi bu xizmatni Maxsus imkoniyatlarda yoqqanmi. */
        fun isEnabled(context: Context): Boolean {
            val me = ComponentName(context, GuardAccessibilityService::class.java)
            val enabled = Settings.Secure.getString(
                context.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
            ) ?: return false
            val splitter = TextUtils.SimpleStringSplitter(':').apply { setString(enabled) }
            return splitter.any { ComponentName.unflattenFromString(it) == me }
        }
    }
}
