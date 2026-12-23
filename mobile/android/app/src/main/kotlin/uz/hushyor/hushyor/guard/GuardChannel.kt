package uz.hushyor.hushyor.guard

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.time.LocalDate
import java.util.concurrent.Executors

/** MethodChannel "uz.hushyor/guard" (HUSHYOR.md §11.9). */
class GuardChannel(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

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
                result.success(null)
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
                        "childName" to childName,
                        "childAvatar" to childAvatar,
                    ),
                )
            }
            "getTodaySummary" -> {
                val all = call.argument<Boolean>("all") == true
                background(result) { todaySummary(all) }
            }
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
        val today = LocalDate.now()
        val usage = UsageCollector.collect(context, today, apps.keys, launchers)
        val yesterday = runCatching {
            UsageCollector.collect(context, today.minusDays(1), apps.keys, launchers)
                .totalSeconds
        }.getOrNull()
        val firstHour = usage.hourly.entries
            .filter { it.value > 0 }
            .minOfOrNull { it.key.first }
        val linked = Credentials(context).isLinked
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
                "ruleLimitMinutes" to rule?.dailyLimitMinutes,
            )
        }
        val used = usage.seconds.entries
            .sortedByDescending { it.value }
            .map { (pkg, sec) -> entry(pkg, sec) }
        val rest = if (!all) emptyList() else inventory
            .filter { it.packageName !in usage.seconds && it.packageName !in launchers }
            .map { entry(it.packageName, 0L) }
        return device + mapOf(
            "usageAccess" to true,
            "totalSeconds" to usage.totalSeconds,
            "yesterdaySeconds" to yesterday,
            "firstUseHour" to firstHour,
            "apps" to used + rest,
        )
    }

    /** Qurilma: ishlab chiqaruvchi, model, Android SDK va batareya foizi. */
    private fun deviceState(): Map<String, Any?> {
        val battery = context.registerReceiver(
            null, IntentFilter(Intent.ACTION_BATTERY_CHANGED),
        )
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        return mapOf(
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "sdk" to Build.VERSION.SDK_INT,
            "battery" to if (level >= 0 && scale > 0) level * 100 / scale else null,
        )
    }

    private fun ignoringBattery(): Boolean =
        context.getSystemService(PowerManager::class.java)
            ?.isIgnoringBatteryOptimizations(context.packageName) == true

    private fun background(result: MethodChannel.Result, block: () -> Any?) {
        io.execute {
            try {
                val value = block()
                main.post { result.success(value) }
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
    }
}
