package uz.hushyor.hushyor.guard

import android.accessibilityservice.AccessibilityService
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.text.TextUtils
import android.util.Log
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.inputmethod.InputMethodManager
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDate
import java.time.ZonedDateTime
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

/**
 * Ilovalarni cheklash (HUSHYOR.md §11.3): ekranda qaysi ilova ochilganini
 * kuzatadi. [PolicyEngine] ruxsat bermasa (qulf, bloklangan ilova, kun
 * tartibi, kunlik limit), telefon bosh ekranga qaytadi va sababi yozilgan
 * oyna chiqadi.
 */
class GuardAccessibilityService : AccessibilityService() {

    private val main = Handler(Looper.getMainLooper())
    private var io: ScheduledExecutorService? = null
    /** Tarmoq alohida oqimda: server javob bermasa ham bloklash kechikmaydi. */
    private var net: ScheduledExecutorService? = null
    private var overlay: View? = null
    private val hideOverlay = Runnable { removeOverlay() }
    @Volatile private var foreground: String? = null
    private var lastBlock = 0L
    private var ignored: Set<String> = emptySet()
    private var home: Set<String> = emptySet()
    @Volatile private var alwaysAllowed: Set<String> = emptySet()
    private var idleTicks = 0
    private var lastSiteRead = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        // Sozlamalar ham HOME ekraniga ega (FallbackHome), lekin launcher emas.
        home = AppInventory.launchers(this) - SETTINGS + packageName
        ignored = buildIgnored()
        alwaysAllowed = PolicyStore.alwaysAllowed(this)
        io = Executors.newSingleThreadScheduledExecutor().also {
            // Ochiq turgan ilova: limit tugadimi, uyqu vaqti boshlandimi.
            it.scheduleWithFixedDelay({ guarded(::tick) }, 0, POLL_SECONDS, TimeUnit.SECONDS)
        }
        net = Executors.newSingleThreadScheduledExecutor().also {
            // Qoidalarni tez-tez yangilab turadi (304 bo'lsa trafik deyarli yo'q).
            it.scheduleWithFixedDelay({ guarded(::syncTick) }, 0, POLL_SECONDS, TimeUnit.SECONDS)
        }
    }

    override fun onDestroy() {
        io?.shutdownNow()
        net?.shutdownNow()
        removeOverlay()
        super.onDestroy()
    }

    override fun onInterrupt() = Unit

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        val pkg = event.packageName?.toString() ?: return
        when (event.eventType) {
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED -> {
                if (pkg in home) {
                    // Bosh ekranga qaytdi: endi hech narsa bloklanmaydi.
                    if (foreground != null) io?.execute { SiteTracker.leave(this) }
                    foreground = null
                    return
                }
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
        val creds = Credentials(this)
        if (!creds.isLinked || creds.unlinked) return
        val decision = PolicyEngine.decide(
            policy = PolicyStore.policy(this),
            pkg = pkg,
            at = ZonedDateTime.now(),
            alwaysAllowed = alwaysAllowed,
            launchable = packageManager.getLaunchIntentForPackage(pkg) != null,
        ) {
            runCatching {
                UsageCollector.collect(
                    this, LocalDate.now(TASHKENT), setOf(pkg), AppInventory.launchers(this),
                ).seconds[pkg] ?: 0L
            }.getOrDefault(0L)
        }
        if (decision is PolicyEngine.Decision.Block) {
            main.post { block(pkg, decision) }
            if (decision.reason == PolicyEngine.Reason.LIMIT) net?.execute { reportLimit(pkg) }
        }
    }

    /** "Limit tugadi" signali: har ilova uchun kuniga bir marta yuboriladi. */
    private fun reportLimit(pkg: String) {
        val today = LocalDate.now(TASHKENT).toString()
        val sent = getSharedPreferences("hushyor_events", MODE_PRIVATE)
        if (sent.getString("limit:$pkg", null) == today) return
        val api = DeviceApi.of(Credentials(this)) ?: return
        val event = JSONObject()
            .put("type", "limit_reached")
            .put("occurred_at", Instant.now().toString())
            .put("package_name", pkg)
        runCatching {
            api.send("POST", "/device/events", JSONObject().put("events", JSONArray().put(event)))
        }.onSuccess { sent.edit().putString("limit:$pkg", today).apply() }
    }

    /** Rejalashtirilgan vazifada tutilmagan xato keyingi takrorlarni to'xtatadi. */
    private fun guarded(task: () -> Unit) {
        runCatching(task).onFailure { Log.w(TAG, "tick", it) }
    }

    private fun tick() {
        foreground?.let { check(it) }
        SiteTracker.tick(this, foreground)
    }

    private fun syncTick() {
        // Ekran o'chiq: har to'rtinchi safar (batareya uchun).
        val interactive = getSystemService(PowerManager::class.java).isInteractive
        idleTicks = if (interactive) 0 else idleTicks + 1
        if (idleTicks % 4 != 0) return

        val creds = Credentials(this)
        val api = DeviceApi.of(creds) ?: return
        val changed = runCatching { PolicyStore.sync(this, api) }
            .onFailure { if (it is DeviceApi.Unauthorized) creds.unlinked = true }
            .getOrDefault(false)
        if (changed) {
            // Standart telefon/SMS ilovasi almashgan bo'lishi mumkin.
            alwaysAllowed = PolicyStore.alwaysAllowed(this)
            foreground?.let { pkg -> io?.execute { guarded { check(pkg) } } }
        }
        // Zaxira: doimiy xizmat to'xtatilgan bo'lsa, shu yerdan ham
        // ota-onaga yuboriladi va xizmat qayta ishga tushiriladi.
        if (System.currentTimeMillis() - creds.lastSyncAt > BACKUP_SYNC_MS) {
            runCatching { SyncWorker.runSync(this, full = false) }
            GuardSyncService.start(this)
        }
    }

    private fun block(pkg: String, decision: PolicyEngine.Decision.Block) {
        // Ilova hali ham ekranda bo'lsa (foydalanuvchi allaqachon chiqmagan).
        if (foreground != pkg) return
        val wait = lastBlock + BLOCK_GAP_MS - System.currentTimeMillis()
        if (wait > 0) {
            // Ketma-ket ochilsa: biroz kutib, baribir to'siladi.
            main.postDelayed({ block(pkg, decision) }, wait)
            return
        }
        lastBlock = System.currentTimeMillis()
        performGlobalAction(GLOBAL_ACTION_HOME)
        foreground = null
        showOverlay(pkg, decision)
    }

    private fun appLabel(pkg: String): String = runCatching {
        val pm = packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    }.getOrDefault(pkg)

    private fun showOverlay(pkg: String, decision: PolicyEngine.Decision.Block) {
        removeOverlay()
        val wm = getSystemService(WindowManager::class.java)
        val view = BlockScreen(
            context = this,
            onClose = ::removeOverlay,
            onRequest = { requestTime(pkg, it) },
            onCall = ::openDialer,
        ).build(BlockScreen.contentFor(appLabel(pkg), decision))
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            // Fon status qatori va kamera o'yig'i ostigacha cho'ziladi.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
                fitInsetsTypes = 0
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        runCatching { wm.addView(view, params) }.onSuccess {
            overlay = view
            main.postDelayed(hideOverlay, OVERLAY_MS)
        }
    }

    private fun removeOverlay() {
        main.removeCallbacks(hideOverlay)
        val v = overlay ?: return
        overlay = null
        runCatching { getSystemService(WindowManager::class.java).removeView(v) }
    }

    /** Overlay'dagi "+30 daqiqa so'rash". */
    private fun requestTime(pkg: String, button: TextView) {
        button.isEnabled = false
        button.text = "Yuborilmoqda…"
        main.removeCallbacks(hideOverlay)
        main.postDelayed(hideOverlay, OVERLAY_MS)
        net?.execute {
            val sent = runCatching {
                val api = DeviceApi.of(Credentials(this)) ?: error("not linked")
                api.requestExtraTime(pkg, BlockScreen.REQUEST_MINUTES)
            }.isSuccess
            main.post {
                button.isEnabled = !sent
                button.text = if (sent) "So‘rov yuborildi ✓" else "Yuborilmadi. Qayta urinish"
            }
        }
    }

    private fun openDialer() {
        removeOverlay()
        runCatching {
            startActivity(Intent(Intent.ACTION_DIAL).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    /** Hech qachon bloklanmaydigan paketlar: o'zimiz, launcher, tizim, klaviatura. */
    private fun buildIgnored(): Set<String> {
        val keyboards = runCatching {
            getSystemService(InputMethodManager::class.java)
                .enabledInputMethodList.map { it.packageName }
        }.getOrDefault(emptyList())
        return buildSet {
            addAll(home)
            add("com.android.systemui")
            addAll(keyboards)
        }
    }

    companion object {
        private const val TAG = "HushyorGuard"
        private const val SETTINGS = "com.android.settings"
        private const val POLL_SECONDS = 15L
        private const val BLOCK_GAP_MS = 1_500L
        private const val OVERLAY_MS = 8_000L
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
