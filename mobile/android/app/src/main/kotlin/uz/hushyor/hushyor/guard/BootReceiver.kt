package uz.hushyor.hushyor.guard

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Telefon qayta yoqilganda yoki ilova yangilanganda himoya qayta ishga tushadi. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        when (intent?.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> {
                if (!Credentials(context).isLinked) return
                SyncWorker.schedule(context)
                GuardSyncService.start(context)
            }
        }
    }
}
