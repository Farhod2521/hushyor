package uz.hushyor.hushyor.guard

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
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
                result.success(null)
            }
            "clearCredentials" -> {
                SyncWorker.cancel(context)
                Credentials(context).clear()
                PolicyStore.clear(context)
                result.success(null)
            }
            "startGuard" -> {
                if (Credentials(context).isLinked) SyncWorker.schedule(context)
                result.success(null)
            }
            "syncNow" -> {
                SyncWorker.runNow(context)
                result.success(null)
            }
            "getStatus" -> {
                val c = Credentials(context)
                result.success(
                    mapOf(
                        "linked" to c.isLinked,
                        "unlinked" to c.unlinked,
                        "lastSyncAt" to c.lastSyncAt,
                        "lastError" to c.lastError,
                        "usageAccess" to UsageCollector.hasPermission(context),
                        "accessibility" to GuardAccessibilityService.isEnabled(context),
                    ),
                )
            }
            "getTodaySummary" -> background(result) { todaySummary() }
            else -> result.notImplemented()
        }
    }

    /** Farzand ekrani uchun: bugungi ilovalar va vaqt (§11.9 getTodaySummary). */
    private fun todaySummary(): Map<String, Any?> {
        if (!UsageCollector.hasPermission(context)) {
            return mapOf("usageAccess" to false, "apps" to emptyList<Any>())
        }
        val apps = AppInventory.list(context).associateBy { it.packageName }
        val usage = UsageCollector.collect(
            context, LocalDate.now(), apps.keys, AppInventory.launchers(context),
        )
        val list = usage.seconds.entries
            .sortedByDescending { it.value }
            .map { (pkg, sec) ->
                val app = apps[pkg]
                mapOf(
                    "package" to pkg,
                    "label" to (app?.label ?: pkg),
                    "seconds" to sec,
                    "launches" to (usage.launches[pkg] ?: 0),
                    "iconBase64" to AppInventory.iconBase64(app?.icon, 96),
                )
            }
        return mapOf(
            "usageAccess" to true,
            "totalSeconds" to usage.totalSeconds,
            "apps" to list,
        )
    }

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
