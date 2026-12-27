package uz.hushyor.hushyor.guard

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

/**
 * Farzand telefonida doimiy ishlaydigan xizmat: har daqiqada batareya,
 * onlayn holat va bugungi ilovalar vaqti ota-onaga yuboriladi. Ilova
 * yopilganda ham ishlaydi (WorkManager'ning 15 daqiqalik chegarasi va
 * Xiaomi kabi telefonlarning fon cheklovlari uchun).
 */
class GuardSyncService : Service() {

    private var exec: ScheduledExecutorService? = null
    private var lastFull = 0L
    private val tracker by lazy { LocationTracker(this) }

    /** Xizmat hozir "location" turi bilan ishlayaptimi (Android 14+). */
    @Volatile private var locationType = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!runCatching { goForeground() }.isSuccess) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (exec == null) {
            exec = Executors.newSingleThreadScheduledExecutor().also {
                it.scheduleWithFixedDelay({ tick() }, 0, INTERVAL_SECONDS, TimeUnit.SECONDS)
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        exec?.shutdownNow()
        exec = null
        tracker.stop()
        super.onDestroy()
    }

    private fun tick() {
        val creds = Credentials(this)
        if (!creds.isLinked || creds.unlinked) {
            stopSelf()
            return
        }
        runCatching { trackLocation() }
        val now = System.currentTimeMillis()
        val full = now - lastFull > FULL_EVERY_MS
        val outcome = runCatching { SyncWorker.runSync(this, full) }
            .getOrDefault(SyncWorker.Outcome.RETRY)
        if (outcome == SyncWorker.Outcome.OK && full) lastFull = now
        if (outcome == SyncWorker.Outcome.UNLINKED) stopSelf()
    }

    /** Ruxsat berilsa kuzatuv boshlanadi, olib qo'yilsa to'xtaydi. */
    private fun trackLocation() {
        if (LocationTracker.access(this) != LocationTracker.Access.GRANTED) {
            tracker.stop()
            return
        }
        if (!locationType) goForeground()
        tracker.start()
        tracker.ensureFresh()
    }

    private fun goForeground() {
        val nm = getSystemService(NotificationManager::class.java)
        if (nm.getNotificationChannel(CHANNEL) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Hushyor himoyasi", NotificationManager.IMPORTANCE_LOW)
                    .apply {
                        description = "Ota-onaga ekran vaqti va joylashuv yuborilayotganini bildiradi"
                        setShowBadge(false)
                    },
            )
        }
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }
        val notification = Notification.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setContentTitle("Hushyor himoyasi yoqilgan")
            .setContentText("Ekran vaqti va joylashuv ota-onangizga yuborilmoqda")
            .setOngoing(true)
            .setContentIntent(open)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val special = ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            val location = ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
            // Joylashuv turiga ruxsat bo'lmasa, xizmat baribir ishlayversin.
            locationType = LocationTracker.access(this) == LocationTracker.Access.GRANTED &&
                runCatching {
                    startForeground(NOTIFICATION_ID, notification, special or location)
                }.isSuccess
            if (!locationType) startForeground(NOTIFICATION_ID, notification, special)
        } else {
            startForeground(NOTIFICATION_ID, notification)
            locationType = true
        }
    }

    companion object {
        private const val CHANNEL = "hushyor_guard"
        private const val NOTIFICATION_ID = 41
        private const val INTERVAL_SECONDS = 60L
        private const val FULL_EVERY_MS = 15 * 60_000L

        /** Telefon ulangan bo'lsa xizmatni ishga tushiradi (xato bo'lsa jim). */
        fun start(context: Context) {
            val creds = Credentials(context)
            if (!creds.isLinked || creds.unlinked) return
            runCatching {
                context.startForegroundService(Intent(context, GuardSyncService::class.java))
            }
        }

        fun stop(context: Context) {
            runCatching { context.stopService(Intent(context, GuardSyncService::class.java)) }
        }
    }
}
