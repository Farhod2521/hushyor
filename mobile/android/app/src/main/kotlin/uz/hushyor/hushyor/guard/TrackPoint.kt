package uz.hushyor.hushyor.guard

import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/** Bitta joylashuv nuqtasi. Android'ga bog'liq emas, unit test bilan tekshiriladi. */
data class TrackPoint(
    val time: Long,
    val lat: Double,
    val lon: Double,
    val accuracy: Float,
    val speed: Float? = null,
    val battery: Int? = null,
) {
    fun distanceTo(other: TrackPoint): Double {
        val p1 = Math.toRadians(lat)
        val p2 = Math.toRadians(other.lat)
        val a = sin((p2 - p1) / 2).pow(2) +
            cos(p1) * cos(p2) * sin(Math.toRadians(other.lon - lon) / 2).pow(2)
        return 2 * 6_371_000 * asin(sqrt(minOf(1.0, a)))
    }

    /**
     * [last] dan keyin saqlashga arziydimi: 50 metr siljigan yoki 15 daqiqa
     * o'tgan. Bir joyda turganda ham nuqta kerak, aks holda "maktabda turibdi"
     * bilan "telefon o'chiq" farqlanmaydi.
     */
    fun worthSaving(last: TrackPoint?): Boolean {
        if (last == null) return true
        if (time <= last.time) return false
        return time - last.time >= STILL_MS || distanceTo(last) >= MOVED_METERS
    }

    private companion object {
        const val STILL_MS = 15 * 60_000L
        const val MOVED_METERS = 50.0
    }
}
