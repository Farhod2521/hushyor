package uz.hushyor.hushyor.guard

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.SystemClock
import android.util.Log
import com.google.android.gms.location.CurrentLocationRequest
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.android.gms.location.LocationCallback
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationResult
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Farzand joylashuvi (HUSHYOR.md §11.7): har 5 daqiqada bitta nuqta. Nuqtalar
 * [LocationStore] ga yoziladi, serverga [SyncWorker] yuboradi.
 * [GuardSyncService] ichida ishlaydi.
 */
class LocationTracker(private val context: Context) {

    /** Ruxsatlar holati; faqat [GRANTED] da ilova yopiq turganda ham ishlaydi. */
    enum class Access { DENIED, FOREGROUND, OFF, GRANTED }

    private var client: FusedLocationProviderClient? = null
    private var io: ExecutorService? = null

    private val callback = object : LocationCallback() {
        override fun onLocationResult(result: LocationResult) {
            val location = result.lastLocation ?: return
            lastFix = SystemClock.elapsedRealtime()
            // Antenna bo'yicha taxminiy joy "maktabga keldi"ni aniqlashga
            // yaramaydi: faqat shunda bir marta GPS yoqiladi (batareya uchun).
            if (location.accuracy > ROUGH_METERS) precise(location) else save(location)
        }
    }

    /** Oxirgi nuqta yoki GPS urinishi vaqti; 0 — hali bo'lmagan. */
    @Volatile private var lastFix = 0L

    val running: Boolean get() = client != null

    /**
     * Har daqiqada chaqiriladi. Tejamkor rejim Wi-Fi va antennaga tayanadi:
     * "Google joylashuv aniqligi" o'chiq telefonda hech narsa bermaydi. Shuning
     * uchun yoqilganda darhol va uzoq jimlikda bir marta GPS so'raladi.
     */
    fun ensureFresh() {
        if (!running) return
        val now = SystemClock.elapsedRealtime()
        if (lastFix != 0L && now - lastFix < SILENCE_MS) return
        lastFix = now
        precise(null)
    }

    @SuppressLint("MissingPermission") // access() tekshiradi
    fun start() {
        if (running || access(context) != Access.GRANTED) return
        val executor = Executors.newSingleThreadExecutor()
        val fused = LocationServices.getFusedLocationProviderClient(context)
        val request = LocationRequest
            .Builder(Priority.PRIORITY_BALANCED_POWER_ACCURACY, INTERVAL_MS)
            .setMinUpdateIntervalMillis(INTERVAL_MS / 2)
            .build()
        io = executor
        client = fused
        runCatching {
            fused.requestLocationUpdates(request, executor, callback)
                .addOnFailureListener { fail(it) }
        }.onFailure { fail(it) }
    }

    fun stop() {
        client?.removeLocationUpdates(callback)
        client = null
        io?.shutdown()
        io = null
        lastFix = 0L
    }

    /** Masalan, Google xizmatlari yo'q: keyingi daqiqada qayta urinib ko'riladi. */
    private fun fail(e: Throwable) {
        Log.w(TAG, "updates", e)
        stop()
    }

    @SuppressLint("MissingPermission")
    private fun precise(rough: Location?) {
        val executor = io ?: return
        val request = CurrentLocationRequest.Builder()
            .setPriority(Priority.PRIORITY_HIGH_ACCURACY)
            .setDurationMillis(GPS_WAIT_MS)
            .setMaxUpdateAgeMillis(0)
            .build()
        runCatching {
            client?.getCurrentLocation(request, null)?.addOnCompleteListener(executor) { task ->
                val better = if (task.isSuccessful) task.result else null
                val best = listOfNotNull(better, rough).minByOrNull { it.accuracy }
                best?.let(::save)
            }
        }.onFailure { rough?.let(::save) }
    }

    private fun save(location: Location) {
        runCatching {
            val point = TrackPoint(
                time = location.time,
                lat = location.latitude,
                lon = location.longitude,
                accuracy = location.accuracy,
                speed = if (location.hasSpeed()) location.speed else null,
                battery = SyncWorker.batteryPercent(context),
            )
            LocationStore.of(context).add(point)
        }.onFailure { Log.w(TAG, "save", it) }
    }

    companion object {
        private const val TAG = "HushyorLocation"
        private const val INTERVAL_MS = 5 * 60_000L
        private const val SILENCE_MS = 15 * 60_000L
        private const val GPS_WAIT_MS = 30_000L
        private const val ROUGH_METERS = 100f

        fun access(context: Context): Access {
            fun has(permission: String) =
                context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
            return when {
                !has(Manifest.permission.ACCESS_FINE_LOCATION) -> Access.DENIED
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                    !has(Manifest.permission.ACCESS_BACKGROUND_LOCATION) -> Access.FOREGROUND
                !enabled(context) -> Access.OFF
                else -> Access.GRANTED
            }
        }

        /** Telefonning umumiy "Joylashuv" tugmasi yoqilganmi. */
        private fun enabled(context: Context): Boolean {
            val lm = context.getSystemService(LocationManager::class.java) ?: return false
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                lm.isLocationEnabled
            } else {
                lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) ||
                    lm.isProviderEnabled(LocationManager.GPS_PROVIDER)
            }
        }
    }
}
