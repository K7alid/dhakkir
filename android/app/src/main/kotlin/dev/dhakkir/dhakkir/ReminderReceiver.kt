package dev.dhakkir.dhakkir

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ALARM -> {
                val reminder = Reminders.onAlarm(context) ?: return
                Reminders.deliver(context, reminder) {
                    // Without a service, an unfinished broadcast keeps the process alive.
                    val pending = goAsync()
                    Delivery(context.applicationContext, reminder, null, pending::finish).start()
                }
            }
            STOP -> Delivery.dismiss(context)
            QUIET_HOUR -> {
                Reminders.pauseForAnHour(context)
                Delivery.dismiss(context)
            }
            // Reboot, app update, clock or time zone change, exact alarms allowed.
            else -> Reminders.restore(context)
        }
    }

    companion object {
        const val ALARM = "dev.dhakkir.dhakkir.ALARM"
        const val STOP = "dev.dhakkir.dhakkir.STOP"
        const val QUIET_HOUR = "dev.dhakkir.dhakkir.QUIET_HOUR"
    }
}
