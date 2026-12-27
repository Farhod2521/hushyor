package uz.hushyor.hushyor.guard

import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant

/**
 * Yuborilmagan joylashuv nuqtalari navbati: internet bo'lmasa shu yerda
 * turadi (ko'pi bilan 5000 ta, eskilari o'chiriladi).
 */
class LocationStore private constructor(context: Context) :
    SQLiteOpenHelper(context, "hushyor_locations.db", null, 1) {

    /** Yuborilgan bo'lsa ham siyraklashtirish uchun kerak. */
    private var last: TrackPoint? = null

    override fun onCreate(db: SQLiteDatabase) = db.execSQL(
        "CREATE TABLE points (id INTEGER PRIMARY KEY AUTOINCREMENT, time INTEGER NOT NULL, " +
            "lat REAL NOT NULL, lon REAL NOT NULL, accuracy REAL NOT NULL, speed REAL, " +
            "battery INTEGER)",
    )

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) = Unit

    @Synchronized
    fun add(p: TrackPoint) {
        if (!p.worthSaving(last ?: newest())) return
        val values = ContentValues().apply {
            put("time", p.time)
            put("lat", p.lat)
            put("lon", p.lon)
            put("accuracy", p.accuracy)
            put("speed", p.speed)
            put("battery", p.battery)
        }
        writableDatabase.insert("points", null, values)
        writableDatabase.execSQL(
            "DELETE FROM points WHERE id <= (SELECT MAX(id) FROM points) - $MAX_POINTS",
        )
        last = p
    }

    /** Navbatni bo'lib-bo'lib yuboradi; yuborilgani o'chiriladi. */
    fun flush(api: DeviceApi) {
        while (true) {
            var maxId = 0L
            val points = JSONArray()
            synchronized(this) {
                query("ORDER BY id LIMIT $BATCH").use { c ->
                    while (c.moveToNext()) {
                        maxId = c.getLong(0)
                        points.put(json(point(c)))
                    }
                }
            }
            if (points.length() == 0) return
            try {
                api.send("POST", "/device/locations", JSONObject().put("points", points))
            } catch (e: DeviceApi.HttpError) {
                // 422: server bu nuqtalarni hech qachon olmaydi, navbat to'xtab qolmasin.
                if (e.code != 422) throw e
            }
            synchronized(this) {
                writableDatabase.delete("points", "id <= ?", arrayOf(maxId.toString()))
            }
        }
    }

    @Synchronized
    fun clear() {
        writableDatabase.delete("points", null, null)
        last = null
    }

    private fun newest(): TrackPoint? =
        query("ORDER BY id DESC LIMIT 1").use { if (it.moveToFirst()) point(it) else null }

    private fun query(tail: String): Cursor = readableDatabase.rawQuery(
        "SELECT id, time, lat, lon, accuracy, speed, battery FROM points $tail", null,
    )

    private fun point(c: Cursor) = TrackPoint(
        time = c.getLong(1),
        lat = c.getDouble(2),
        lon = c.getDouble(3),
        accuracy = c.getFloat(4),
        speed = if (c.isNull(5)) null else c.getFloat(5),
        battery = if (c.isNull(6)) null else c.getInt(6),
    )

    private fun json(p: TrackPoint) = JSONObject().apply {
        put("recorded_at", Instant.ofEpochMilli(p.time).toString())
        put("lat", p.lat)
        put("lon", p.lon)
        put("accuracy_m", p.accuracy.toDouble())
        p.speed?.let { put("speed_mps", it.toDouble()) }
        p.battery?.let { put("battery", it) }
    }

    companion object {
        private const val MAX_POINTS = 5_000
        private const val BATCH = 500

        @Volatile private var instance: LocationStore? = null

        fun of(context: Context): LocationStore = instance ?: synchronized(this) {
            instance ?: LocationStore(context.applicationContext).also { instance = it }
        }
    }
}
