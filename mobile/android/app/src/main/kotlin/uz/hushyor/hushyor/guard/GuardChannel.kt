package uz.hushyor.hushyor.guard

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.time.LocalDate
import java.time.ZonedDateTime
import java.util.concurrent.Executors

/** MethodChannel "uz.hushyor/guard" (HUSHYOR.md §11.9). */
class GuardChannel(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val context: Context = activity.applicationContext

    private val channel = MethodChannel(messenger, NAME)
    private val io = Executors.newSingleThreadExecutor()
    private val main = android.os.Handler(android.os.Looper.getMainLooper())

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getDeviceInfo" -> result.success(
                mapOf(
                    "manufacturer" to Build.MANUFACTURER,
                    "model" to Build.MODEL,
                    "osVersion" to Build.VERSION.SDK_INT,
                    "appVersion" to runCatching {
                        context.packageManager.getPackageInfo(context.packageName, 0).versionName
                    }.getOrNull(),
                ),
            )
            "hasUsageAccess" -> result.success(UsageCollector.hasPermission(context))
            "openUsageAccessSettings" -> result.success(openUsageAccess())
            "hasAccessibility" ->
                result.success(GuardAccessibilityService.isEnabled(context))
            "openAccessibilitySettings" -> result.success(
                runCatching {
                    context.startActivity(
                        Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                }.isSuccess,
            )
            "openAppDetails" -> result.success(
                runCatching {
                    context.startActivity(
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:${context.packageName}"),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                }.isSuccess,
            )
            "setCredentials" -> {
                val base = call.argument<String>("apiBaseUrl")
                val token = call.argument<String>("deviceToken")
                if (base == null || token == null) {
                    result.error("BAD_ARGS", "apiBaseUrl va deviceToken kerak", null)
                    return
                }
                Credentials(context).save(base, token)
                SyncWorker.schedule(context)
                SyncWorker.runNow(context)
                GuardSyncService.start(context)
                result.success(null)
            }
            "clearCredentials" -> {
                GuardSyncService.stop(context)
                SyncWorker.cancel(context)
                Credentials(context).clear()
                PolicyStore.clear(context)
                background(result) { LocationStore.of(context).clear() }
            }
            "startGuard" -> {
                if (Credentials(context).isLinked) {
                    SyncWorker.schedule(context)
                    GuardSyncService.start(context)
                }
                result.success(null)
            }
            "isIgnoringBatteryOptimizations" -> result.success(ignoringBattery())
            "requestIgnoreBatteryOptimizations" -> result.success(
                runCatching {
                    context.startActivity(
                        Intent(
                            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:${context.packageName}"),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                }.isSuccess,
            )
            "requestLocation" -> result.success(runCatching { requestLocation() }.isSuccess)
            "syncNow" -> {
                SyncWorker.runNow(context)
                GuardSyncService.start(context)
                result.success(null)
            }
            "getStatus" -> {
                val c = Credentials(context)
                val (childName, childAvatar) = PolicyStore.child(context)
                result.success(
                    mapOf(
                        "linked" to c.isLinked,
                        "unlinked" to c.unlinked,
                        "lastSyncAt" to c.lastSyncAt,
                        "lastError" to c.lastError,
                        "usageAccess" to UsageCollector.hasPermission(context),
                        "accessibility" to GuardAccessibilityService.isEnabled(context),
                        "batteryUnrestricted" to ignoringBattery(),
                        "location" to LocationTracker.access(context).name.lowercase(),
                        "childName" to childName,
                        "childAvatar" to childAvatar,
                        "restriction" to if (c.isLinked) restriction() else null,
                    ),
                )
            }
            "getTodaySummary" -> {
                val all = call.argument<Boolean>("all") == true
                background(result) { todaySummary(all) }
            }
            "getUsageDays" -> {
                val days = call.argument<Int>("days") ?: 7
                background(result) { usageDays(days) }
            }
            "requestExtraTime" -> {
                val pkg = call.argument<String>("package")
                val minutes = call.argument<Int>("minutes") ?: 30
                background(result) {
                    val api = DeviceApi.of(Credentials(context)) ?: error("not linked")
                    api.requestExtraTime(pkg, minutes)
                }
            }
            "getTimeRequests" -> background(result) { timeRequests() }
            else -> result.notImplemented()
        }
    }

    /**
     * Farzand ekrani uchun: bugungi ilovalar va vaqt (§11.9 getTodaySummary).
     * [all] bo'lsa bugun ochilmagan ilovalar ham (0 soniya bilan) qo'shiladi.
     */
    private fun todaySummary(all: Boolean): Map<String, Any?> {
        val device = deviceState()
        if (!UsageCollector.hasPermission(context)) {
            return device + mapOf("usageAccess" to false, "apps" to emptyList<Any>())
        }
        val inventory = AppInventory.list(context)
        val apps = inventory.associateBy { it.packageName }
        val launchers = AppInventory.launchers(context)
        val today = LocalDate.now(TASHKENT)
        val usage = UsageCollector.collect(context, today, apps.keys, launchers)
        val yesterday = runCatching {
            UsageCollector.collect(context, today.minusDays(1), apps.keys, launchers)
                .totalSeconds
        }.getOrNull()
        val firstHour = usage.hourly.entries
            .filter { it.value > 0 }
            .minOfOrNull { it.key.first }
        val linked = Credentials(context).isLinked
        val policy = PolicyStore.policy(context)
        val now = ZonedDateTime.now()
        fun entry(pkg: String, sec: Long): Map<String, Any?> {
            val app = apps[pkg]
            val rule = if (linked) PolicyStore.ruleFor(context, pkg) else null
            return mapOf(
                "package" to pkg,
                "label" to (app?.label ?: pkg),
                "seconds" to sec,
                "launches" to (usage.launches[pkg] ?: 0),
                "iconBase64" to AppInventory.iconBase64(app?.icon, 96),
                "ruleMode" to rule?.mode,
                // Tasdiqlangan qo'shimcha vaqt bilan birga.
                "ruleLimitMinutes" to
                    (PolicyEngine.limitMinutes(policy, pkg, now) ?: rule?.dailyLimitMinutes),
            )
        }
        val used = usage.seconds.entries
            .sortedByDescending { it.value }
            .map { (pkg, sec) -> entry(pkg, sec) }
        // Limitli ilova bugun ochilmagan bo'lsa ham: qolgan vaqti ko'rinadi.
        fun limited(pkg: String) =
            linked && PolicyEngine.limitMinutes(policy, pkg, now) != null
        val rest = inventory
            .filter { it.packageName !in usage.seconds && it.packageName !in launchers }
            .filter { all || limited(it.packageName) }
            .map { entry(it.packageName, 0L) }
        return device + mapOf(
            "usageAccess" to true,
            "totalSeconds" to usage.totalSeconds,
            "yesterdaySeconds" to yesterday,
            "firstUseHour" to firstHour,
            "apps" to used + rest,
        )
    }

    /**
     * Oxirgi [days] kun, eskisidan boshlab. Android ilova hodisalarini bir
     * haftacha saqlaydi, undan oldingi kunlar bo'sh chiqadi.
     */
    private fun usageDays(days: Int): Map<String, Any?> {
        if (!UsageCollector.hasPermission(context)) return mapOf("usageAccess" to false)
        val apps = AppInventory.list(context).associateBy { it.packageName }
        val launchers = AppInventory.launchers(context)
        val today = LocalDate.now(TASHKENT)
        val totals = mutableMapOf<String, Long>()
        val perDay = (days - 1 downTo 0).map { ago ->
            val day = today.minusDays(ago.toLong())
            val usage = UsageCollector.collect(context, day, apps.keys, launchers)
            usage.seconds.forEach { (pkg, sec) -> totals.merge(pkg, sec, Long::plus) }
            mapOf("day" to day.toString(), "seconds" to usage.totalSeconds)
        }
        return mapOf(
            "usageAccess" to true,
            "days" to perDay,
            "apps" to totals.entries.sortedByDescending { it.value }.take(10).map { (pkg, sec) ->
                mapOf(
                    "package" to pkg,
                    "label" to (apps[pkg]?.label ?: pkg),
                    "seconds" to sec,
                    "iconBase64" to AppInventory.iconBase64(apps[pkg]?.icon, 96),
                )
            },
        )
    }

    /**
     * Joylashuv ruxsati ikki bosqichda: avval "ilovadan foydalanganda", keyin
     * "har doim" (Android 11+ da tizim sozlamasi ochiladi).
     */
    private fun requestLocation() {
        when (LocationTracker.access(context)) {
            LocationTracker.Access.DENIED -> activity.requestPermissions(
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                ),
                LOCATION_REQUEST,
            )
            LocationTracker.Access.FOREGROUND ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    activity.requestPermissions(
                        arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION), LOCATION_REQUEST,
                    )
                }
            LocationTracker.Access.OFF ->
                activity.startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
            LocationTracker.Access.GRANTED -> GuardSyncService.start(context)
        }
    }

    /** Hozir butun telefonga amal qilayotgan cheklov: qulf yoki kun tartibi. */
    private fun restriction(): Map<String, Any?>? {
        val policy = PolicyStore.policy(context)
        val now = ZonedDateTime.now()
        PolicyEngine.lockedUntil(policy, now)?.let {
            return mapOf("kind" to "lock", "until" to it.toInstant().toEpochMilli())
        }
        val active = PolicyEngine.activeSchedule(policy, now) ?: return null
        return mapOf(
            "kind" to active.schedule.kind,
            "title" to active.schedule.title,
            "until" to active.until.toInstant().toEpochMilli(),
        )
    }

    /** Bugungi "+vaqt" so'rovlari va ularning holati. */
    private fun timeRequests(): List<Map<String, Any?>> {
        val api = DeviceApi.of(Credentials(context)) ?: return emptyList()
        val rows = JSONArray(api.get("/device/time-requests", null) ?: "[]")
        val pm = context.packageManager
        return (0 until rows.length()).map { i ->
            val r = rows.getJSONObject(i)
            val pkg = if (r.isNull("package_name")) null else r.getString("package_name")
            mapOf(
                "package" to pkg,
                "label" to pkg?.let {
                    runCatching {
                        pm.getApplicationLabel(pm.getApplicationInfo(it, 0)).toString()
                    }.getOrDefault(it)
                },
                "minutes" to r.getInt("minutes"),
                "status" to r.getString("status"),
                "approvedMinutes" to
                    if (r.isNull("approved_minutes")) null else r.getInt("approved_minutes"),
            )
        }
    }

    /** Qurilma: ishlab chiqaruvchi, model, Android SDK va batareya foizi. */
    private fun deviceState(): Map<String, Any?> = mapOf(
        "manufacturer" to Build.MANUFACTURER,
        "model" to Build.MODEL,
        "sdk" to Build.VERSION.SDK_INT,
        "battery" to SyncWorker.batteryPercent(context),
    )

    private fun ignoringBattery(): Boolean =
        context.getSystemService(PowerManager::class.java)
            ?.isIgnoringBatteryOptimizations(context.packageName) == true

    private fun background(result: MethodChannel.Result, block: () -> Any?) {
        io.execute {
            try {
                val value = block().let { if (it is Unit) null else it }
                main.post { result.success(value) }
            } catch (e: DeviceApi.HttpError) {
                main.post { result.error(e.error ?: "HTTP_${e.code}", e.message, null) }
            } catch (e: Exception) {
                main.post { result.error("FAILED", e.message, null) }
            }
        }
    }

    private fun openUsageAccess(): Boolean {
        val withPackage = Intent(
            Settings.ACTION_USAGE_ACCESS_SETTINGS,
            Uri.parse("package:${context.packageName}"),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return runCatching { context.startActivity(withPackage) }.isSuccess ||
            runCatching {
                context.startActivity(
                    Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
            }.isSuccess
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        io.shutdown()
    }

    companion object {
        const val NAME = "uz.hushyor/guard"
        private const val LOCATION_REQUEST = 77
    }
}
