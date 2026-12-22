package uz.hushyor.hushyor.guard

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.util.Base64
import java.io.ByteArrayOutputStream

/**
 * Ishga tushirish ekranida ko'rinadigan ilovalar (HUSHYOR.md §11.2 apps/AppInventory).
 * QUERY_ALL_PACKAGES'siz: manifestdagi <queries> LAUNCHER intent orqali.
 */
object AppInventory {
    data class App(
        val packageName: String,
        val label: String,
        val category: Int,
        val icon: Drawable?,
    )

    fun list(context: Context): List<App> {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val own = context.packageName
        return pm.queryIntentActivities(intent, 0)
            .asSequence()
            .map { it.activityInfo.applicationInfo }
            .filter { it.packageName != own }
            .distinctBy { it.packageName }
            .map {
                App(
                    packageName = it.packageName,
                    label = it.loadLabel(pm).toString().take(128),
                    category = it.category,
                    icon = runCatching { it.loadIcon(pm) }.getOrNull(),
                )
            }
            .sortedBy { it.label.lowercase() }
            .toList()
    }

    fun packageNames(context: Context): Set<String> = list(context).map { it.packageName }.toSet()

    /** Uy ekrani (launcher) ilovalari: ularning vaqti hisoblanmaydi. */
    fun launchers(context: Context): Set<String> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return context.packageManager.queryIntentActivities(intent, 0)
            .map { it.activityInfo.packageName }
            .toSet()
    }

    /** 72×72 PNG, base64 — serverga va Flutter'ga. */
    fun iconBase64(drawable: Drawable?, size: Int = 72): String? {
        drawable ?: return null
        return runCatching {
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, size, size)
            drawable.draw(canvas)
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            bitmap.recycle()
            Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
        }.getOrNull()
    }
}
