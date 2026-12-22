package uz.hushyor.hushyor.guard

import android.content.Context

/**
 * Qurilma tokeni va server manzili (HUSHYOR.md §11.2 config/Credentials).
 * Flutter `setCredentials` orqali yozadi, fon ishchisi o'qiydi.
 */
class Credentials(context: Context) {
    private val prefs = context.getSharedPreferences("hushyor_guard", Context.MODE_PRIVATE)

    val apiBaseUrl: String? get() = prefs.getString(KEY_BASE, null)
    val deviceToken: String? get() = prefs.getString(KEY_TOKEN, null)
    val isLinked: Boolean get() = apiBaseUrl != null && deviceToken != null

    var lastSyncAt: Long
        get() = prefs.getLong(KEY_LAST_SYNC, 0)
        set(value) = prefs.edit().putLong(KEY_LAST_SYNC, value).apply()

    var lastError: String?
        get() = prefs.getString(KEY_LAST_ERROR, null)
        set(value) = prefs.edit().putString(KEY_LAST_ERROR, value).apply()

    /** Server qurilmani tanimay qoldi (ota-ona uzdi yoki token bekor). */
    var unlinked: Boolean
        get() = prefs.getBoolean(KEY_UNLINKED, false)
        set(value) = prefs.edit().putBoolean(KEY_UNLINKED, value).apply()

    /** Ilovalar ro'yxati xeshi: o'zgarsa ikonkalar ham yuboriladi. */
    var appsHash: String?
        get() = prefs.getString(KEY_APPS_HASH, null)
        set(value) = prefs.edit().putString(KEY_APPS_HASH, value).apply()

    fun save(apiBaseUrl: String, deviceToken: String) {
        prefs.edit()
            .putString(KEY_BASE, apiBaseUrl.trimEnd('/'))
            .putString(KEY_TOKEN, deviceToken)
            .putBoolean(KEY_UNLINKED, false)
            .remove(KEY_APPS_HASH)
            .apply()
    }

    fun clear() = prefs.edit().clear().apply()

    private companion object {
        const val KEY_BASE = "api_base_url"
        const val KEY_TOKEN = "device_token"
        const val KEY_LAST_SYNC = "last_sync_at"
        const val KEY_LAST_ERROR = "last_error"
        const val KEY_UNLINKED = "unlinked"
        const val KEY_APPS_HASH = "apps_hash"
    }
}
