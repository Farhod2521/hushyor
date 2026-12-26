package uz.hushyor.hushyor.guard

import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/** Qurilma endpointlari (/device/...) uchun oddiy HTTP klient (HUSHYOR.md §8.5). */
class DeviceApi(private val baseUrl: String, private val token: String) {

    class Unauthorized : IOException("Qurilma tokeni yaroqsiz")

    /** [error] — serverdagi xato kodi, masalan "APP_BLOCKED". */
    class HttpError(val code: Int, val error: String? = null) : IOException("HTTP $code")

    /**
     * GET: `If-None-Match` bilan. 304 bo'lsa null, aks holda javob matni.
     * Javobdagi ETag [onEtag] ga beriladi.
     */
    fun get(path: String, etag: String?, onEtag: (String?) -> Unit = {}): String? {
        val conn = URL(baseUrl + path).openConnection() as HttpURLConnection
        try {
            conn.requestMethod = "GET"
            conn.connectTimeout = 15_000
            conn.readTimeout = 30_000
            conn.setRequestProperty("Authorization", "Bearer $token")
            if (etag != null) conn.setRequestProperty("If-None-Match", etag)
            val code = conn.responseCode
            when {
                code == 304 -> return null
                code == 401 -> throw Unauthorized()
                code !in 200..299 -> throw HttpError(code)
            }
            onEtag(conn.getHeaderField("ETag"))
            return conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } finally {
            conn.disconnect()
        }
    }

    /** 2xx bo'lmasa xato tashlaydi; 401 — alohida (qurilma uzilgan). */
    fun send(method: String, path: String, body: JSONObject): String {
        val conn = URL(baseUrl + path).openConnection() as HttpURLConnection
        try {
            conn.requestMethod = method
            conn.connectTimeout = 15_000
            conn.readTimeout = 30_000
            conn.doOutput = true
            conn.setRequestProperty("Content-Type", "application/json; charset=utf-8")
            conn.setRequestProperty("Authorization", "Bearer $token")
            conn.outputStream.use { it.write(body.toString().toByteArray(Charsets.UTF_8)) }
            val code = conn.responseCode
            when {
                code == 401 -> throw Unauthorized()
                code !in 200..299 -> {
                    val error = runCatching {
                        val text = conn.errorStream.bufferedReader().use { it.readText() }
                        JSONObject(text).getJSONObject("detail").getString("code")
                    }.getOrNull()
                    throw HttpError(code, error)
                }
            }
            return conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } finally {
            conn.disconnect()
        }
    }

    /** "+vaqt" so'rovi; [pkg] null bo'lsa — hamma ilovalar uchun. */
    fun requestExtraTime(pkg: String?, minutes: Int) {
        send(
            "POST", "/device/time-requests",
            JSONObject().put("package_name", pkg ?: JSONObject.NULL).put("minutes", minutes),
        )
    }

    companion object {
        /** Ulangan qurilma uchun klient; ulanmagan bo'lsa null. */
        fun of(creds: Credentials): DeviceApi? {
            val base = creds.apiBaseUrl ?: return null
            val token = creds.deviceToken ?: return null
            return if (creds.unlinked) null else DeviceApi(base, token)
        }
    }
}
