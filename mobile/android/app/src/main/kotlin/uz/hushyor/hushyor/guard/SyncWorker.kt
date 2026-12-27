package uz.hushyor.hushyor.guard

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.PowerManager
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

    override suspend fun doWork(): Result = withContext(Dispatchers.IO) {
        when (runSync(applicationContext, full = true)) {
            Outcome.RETRY -> Result.retry()
            else -> Result.success()
        }
    }

    enum class Outcome { OK, SKIPPED, UNLINKED, RETRY }

    companion object {
        /** Davriy, "hozir" va doimiy xizmat sinxronlashlari bir vaqtda ketmasin. */
        private val lock = Any()
        private const val PERIODIC = "hushyor-sync"
        private const val NOW = "hushyor-sync-now"
        private const val APPS_EVERY_MS = 15 * 60_000L

        @Volatile private var lastAppsAt = 0L

        /**
         * Bitta sinxronlash (fon oqimida chaqiriladi). [full] bo'lmasa:
         * heartbeat, qoidalar va bugungi foydalanish; ilovalar ro'yxati
         * 15 daqiqada bir marta.
         */
        fun runSync(context: Context, full: Boolean): Outcome = synchronized(lock) {
            val creds = Credentials(context)
            val base = creds.apiBaseUrl
            val token = creds.deviceToken
            if (base == null || token == null || creds.unlinked) return Outcome.SKIPPED
            try {
                sync(context, creds, DeviceApi(base, token), full)
                creds.lastSyncAt = System.currentTimeMillis()
                creds.lastError = null
                Outcome.OK
            } catch (e: DeviceApi.Unauthorized) {
                creds.unlinked = true
                creds.lastError = "unlinked"
                LocationStore.of(context).clear()
                GuardSyncService.stop(context)
                Outcome.UNLINKED
            } catch (e: IOException) {
                creds.lastError = e.message ?: "network"
                Outcome.RETRY
            }
        }

    private fun sync(context: Context, creds: Credentials, api: DeviceApi, full: Boolean) {
        val hasUsage = UsageCollector.hasPermission(context)
        val battery = batteryState(context)
        val percent = percent(battery)
        val status = battery?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val versionName = runCatching {
            context.packageManager.getPackageInfo(context.packageName, 0).versionName
        }.getOrNull()

        api.send(
            "POST", "/device/heartbeat",
            JSONObject().apply {
                if (percent != null) put("battery_level", percent)
                put(
                    "is_charging",
                    status == BatteryManager.BATTERY_STATUS_CHARGING ||
                        status == BatteryManager.BATTERY_STATUS_FULL,
                )
                put(
                    "protection",
                    JSONObject()
                        .put("usage", hasUsage)
                        .put("accessibility", GuardAccessibilityService.isEnabled(context))
                        .put(
                            "location",
                            LocationTracker.access(context) == LocationTracker.Access.GRANTED,
                        )
                        .put(
                            "battery_unrestricted",
                            context.getSystemService(PowerManager::class.java)
                                ?.isIgnoringBatteryOptimizations(context.packageName) == true,
                        ),
                )
                if (versionName != null) put("app_version", versionName)
            },
        )

        // Ota-ona qoidalari (bloklash, limit): xizmat o'chiq bo'lsa ham saqlanadi.
        runCatching { PolicyStore.sync(context, api) }
            .onFailure { if (it is DeviceApi.Unauthorized) throw it }

        // Joylashuv navbati; yuborilmasa, keyingi safargacha telefonda turadi.
        runCatching { LocationStore.of(context).flush(api) }
            .onFailure { if (it is DeviceApi.Unauthorized) throw it }

        // Ilovalar: ro'yxat o'zgargandagina ikonkalar bilan (trafik tejaladi).
        val apps = AppInventory.list(context)
        val now = System.currentTimeMillis()
        val sendApps = full || now - lastAppsAt > APPS_EVERY_MS
        val hash = sha1(apps.joinToString("\n") { "${it.packageName}|${it.label}" })
        val withIcons = hash != creds.appsHash
        if (sendApps || withIcons) api.send(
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
        if (sendApps || withIcons) lastAppsAt = now

        // Brauzerda ochilgan saytlar (faqat domenlar).
        val siteDays = if (full) listOf(LocalDate.now(TASHKENT).minusDays(1), LocalDate.now(TASHKENT))
        else listOf(LocalDate.now(TASHKENT))
        for (day in siteDays) {
            val items = SiteTracker.snapshot(context, day)
            if (items.isEmpty()) continue
            api.send(
                "POST", "/device/sites",
                JSONObject().put("day", day.toString()).put("items", JSONArray(items)),
            )
        }

        if (!hasUsage) return
        val tracked = apps.map { it.packageName }.toSet()
        val ignored = AppInventory.launchers(context)
        val today = LocalDate.now(TASHKENT)
        val days = if (full) listOf(today.minusDays(1), today) else listOf(today)
        for (day in days) {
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

    private fun batteryState(context: Context): Intent? =
        context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))

    private fun percent(battery: Intent?): Int? {
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        return if (level >= 0 && scale > 0) level * 100 / scale else null
    }

    fun batteryPercent(context: Context): Int? = percent(batteryState(context))

    private fun sha1(text: String): String =
        MessageDigest.getInstance("SHA-1").digest(text.toByteArray())
            .joinToString("") { "%02x".format(it) }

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
