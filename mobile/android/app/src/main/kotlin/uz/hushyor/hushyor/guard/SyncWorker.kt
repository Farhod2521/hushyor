package uz.hushyor.hushyor.guard

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.IOException
import java.security.MessageDigest
import java.time.LocalDate
import java.util.concurrent.TimeUnit

/**
 * Har 15 daqiqada: heartbeat → ilovalar ro'yxati → bugungi va kechagi
 * foydalanish (HUSHYOR.md §5 Heartbeat, §8.5). Flutter ishlamasa ham ishlaydi.
 */
class SyncWorker(context: Context, params: WorkerParameters) :
    CoroutineWorker(context, params) {

    override suspend fun doWork(): Result = lock.withLock { withContext(Dispatchers.IO) {
        val creds = Credentials(applicationContext)
        val base = creds.apiBaseUrl
        val token = creds.deviceToken
        if (base == null || token == null || creds.unlinked) return@withContext Result.success()
        try {
            sync(applicationContext, creds, DeviceApi(base, token))
            creds.lastSyncAt = System.currentTimeMillis()
            creds.lastError = null
            Result.success()
        } catch (e: DeviceApi.Unauthorized) {
            creds.unlinked = true
            creds.lastError = "unlinked"
            Result.success()
        } catch (e: IOException) {
            creds.lastError = e.message ?: "network"
            Result.retry()
        }
    } }

    private fun sync(context: Context, creds: Credentials, api: DeviceApi) {
        val hasUsage = UsageCollector.hasPermission(context)
        val battery = context.registerReceiver(
            null, IntentFilter(Intent.ACTION_BATTERY_CHANGED),
        )
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val status = battery?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val versionName = runCatching {
            context.packageManager.getPackageInfo(context.packageName, 0).versionName
        }.getOrNull()

        api.send(
            "POST", "/device/heartbeat",
            JSONObject().apply {
                if (level >= 0) put("battery_level", level * 100 / scale)
                put(
                    "is_charging",
                    status == BatteryManager.BATTERY_STATUS_CHARGING ||
                        status == BatteryManager.BATTERY_STATUS_FULL,
                )
                put(
                    "protection",
                    JSONObject()
                        .put("usage", hasUsage)
                        .put("accessibility", GuardAccessibilityService.isEnabled(context)),
                )
                if (versionName != null) put("app_version", versionName)
            },
        )

        // Ota-ona qoidalari (bloklash, limit): xizmat o'chiq bo'lsa ham saqlanadi.
        runCatching { PolicyStore.sync(context, api) }
            .onFailure { if (it is DeviceApi.Unauthorized) throw it }

        // Ilovalar: ro'yxat o'zgargandagina ikonkalar bilan (trafik tejaladi).
        val apps = AppInventory.list(context)
        val hash = sha1(apps.joinToString("\n") { "${it.packageName}|${it.label}" })
        val withIcons = hash != creds.appsHash
        api.send(
            "PUT", "/device/apps",
            JSONObject().put(
                "apps",
                JSONArray().apply {
                    apps.forEach { a ->
                        put(
                            JSONObject().apply {
                                put("package_name", a.packageName)
                                put("label", a.label)
                                if (a.category >= 0) put("android_category", a.category)
                                if (withIcons) {
                                    AppInventory.iconBase64(a.icon)?.let { put("icon_base64", it) }
                                }
                            },
                        )
                    }
                },
            ),
        )
        if (withIcons) creds.appsHash = hash

        if (!hasUsage) return
        val tracked = apps.map { it.packageName }.toSet()
        val ignored = AppInventory.launchers(context)
        val today = LocalDate.now()
        for (day in listOf(today.minusDays(1), today)) {
            val usage = UsageCollector.collect(context, day, tracked, ignored)
            api.send("POST", "/device/usage", usageJson(usage))
        }
    }

    private fun usageJson(u: UsageCollector.DayUsage) = JSONObject().apply {
        put("day", u.day.toString())
        put(
            "items",
            JSONArray().apply {
                u.seconds.forEach { (pkg, sec) ->
                    put(
                        JSONObject()
                            .put("package_name", pkg)
                            .put("foreground_seconds", sec)
                            .put("launches", u.launches[pkg] ?: 0),
                    )
                }
            },
        )
        put(
            "hours",
            JSONArray().apply {
                u.hourly.forEach { (key, sec) ->
                    put(
                        JSONObject()
                            .put("hour", key.first)
                            .put("package_name", key.second)
                            .put("seconds", minOf(sec, 3600)),
                    )
                }
            },
        )
    }

    private fun sha1(text: String): String =
        MessageDigest.getInstance("SHA-1").digest(text.toByteArray())
            .joinToString("") { "%02x".format(it) }

    companion object {
        /** Davriy va "hozir" ishlari bir vaqtda yuborilmasin. */
        private val lock = Mutex()
        private const val PERIODIC = "hushyor-sync"
        private const val NOW = "hushyor-sync-now"

        private val network = Constraints.Builder()
            .setRequiredNetworkType(NetworkType.CONNECTED)
            .build()

        /** 15 daqiqalik davriy sinxronlash (WorkManager minimumi). */
        fun schedule(context: Context) {
            val request = PeriodicWorkRequestBuilder<SyncWorker>(15, TimeUnit.MINUTES)
                .setConstraints(network)
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                PERIODIC, ExistingPeriodicWorkPolicy.KEEP, request,
            )
        }

        fun runNow(context: Context) {
            val request = OneTimeWorkRequestBuilder<SyncWorker>()
                .setConstraints(network)
                .build()
            WorkManager.getInstance(context).enqueueUniqueWork(
                NOW, ExistingWorkPolicy.REPLACE, request,
            )
        }

        fun cancel(context: Context) {
            WorkManager.getInstance(context).cancelUniqueWork(PERIODIC)
            WorkManager.getInstance(context).cancelUniqueWork(NOW)
        }
    }
}
