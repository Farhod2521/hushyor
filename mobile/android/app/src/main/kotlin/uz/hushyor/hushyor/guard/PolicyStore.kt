package uz.hushyor.hushyor.guard

import android.content.Context
import android.content.Intent
import android.provider.AlarmClock
import android.provider.Telephony
import android.telecom.TelecomManager
import java.time.ZonedDateTime

/**
 * Ota-ona qo'ygan qoidalar (HUSHYOR.md §8.6): serverdan `GET /device/policy`
 * orqali olinadi va telefonda saqlanadi, internet bo'lmasa ham oxirgi
 * qoidalar ishlaydi.
 */
object PolicyStore {
    private const val PREFS = "hushyor_policy"
    private const val KEY_JSON = "json"
    private const val KEY_ETAG = "etag"

    @Volatile private var cache: Policy? = null

    fun policy(context: Context): Policy =
        cache ?: Policy.parse(prefs(context).getString(KEY_JSON, null)).also { cache = it }

    /** Bugun shu ilovaga qoida amal qiladimi. */
    fun ruleFor(context: Context, pkg: String): Policy.AppRule? =
        PolicyEngine.ruleFor(policy(context), pkg, ZonedDateTime.now())

    /** Serverdan yangilaydi. Qoidalar o'zgargan bo'lsa true. */
    @Synchronized
    fun sync(context: Context, api: DeviceApi): Boolean {
        val p = prefs(context)
        var etag: String? = null
        val body = api.get("/device/policy", p.getString(KEY_ETAG, null)) { etag = it }
            ?: return false
        p.edit().putString(KEY_JSON, body).putString(KEY_ETAG, etag).apply()
        cache = Policy.parse(body)
        return true
    }

    /** Ota-ona qo'ygan ism va avatar (farzand telefonidagi bosh sahifa uchun). */
    fun child(context: Context): Pair<String?, String?> =
        policy(context).let { it.childName to it.childAvatar }

    /**
     * Hech qachon to'silmaydigan ilovalar: o'zimiz, standart telefon va SMS,
     * hamda soat (uyqu vaqtida budilnik jiringlashi kerak).
     */
    fun alwaysAllowed(context: Context): Set<String> = buildSet {
        add(context.packageName)
        runCatching { context.getSystemService(TelecomManager::class.java).defaultDialerPackage }
            .getOrNull()?.let { add(it) }
        runCatching { Telephony.Sms.getDefaultSmsPackage(context) }.getOrNull()?.let { add(it) }
        context.packageManager
            .queryIntentActivities(Intent(AlarmClock.ACTION_SHOW_ALARMS), 0)
            .forEach { add(it.activityInfo.packageName) }
    }

    @Synchronized
    fun clear(context: Context) {
        prefs(context).edit().clear().apply()
        cache = Policy()
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
