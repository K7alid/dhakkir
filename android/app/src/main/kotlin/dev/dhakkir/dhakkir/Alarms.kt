package dev.dhakkir.dhakkir

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/** The one pending alarm of the app, plus a backup that fires only if the system dropped it. */
object Alarms {
    /**
     * The backup starts a little after the main alarm, which normally replaces it in time. It takes
     * over when the user revokes exact alarms, which silently deletes the main one, and it caps the
     * lag of an inexact main alarm at ten minutes, the narrowest window Android grants.
     */
    private const val BACKUP_DELAY = 15_000L
    private const val BACKUP_WINDOW = 10 * 60_000L

    fun set(context: Context, at: Long?) {
        val manager = context.getSystemService(AlarmManager::class.java)
        val main = intent(context, 0)
        val backup = intent(context, 1)
        manager.cancel(main)
        manager.cancel(backup)
        if (at == null) return
        try {
            check(mayBeExact(context))
            manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, main)
        } catch (e: RuntimeException) { // Not allowed, or revoked since the check.
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, main)
        }
        manager.setWindow(AlarmManager.RTC_WAKEUP, at + BACKUP_DELAY, BACKUP_WINDOW, backup)
    }

    fun mayBeExact(context: Context): Boolean = Build.VERSION.SDK_INT < 31 ||
        context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

    private fun intent(context: Context, requestCode: Int) = PendingIntent.getBroadcast(
        context,
        requestCode,
        Intent(context, ReminderReceiver::class.java).setAction(ReminderReceiver.ALARM),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
}
