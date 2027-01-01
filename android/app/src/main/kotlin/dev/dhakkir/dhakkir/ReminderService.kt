package dev.dhakkir.dhakkir

import android.app.Service
import android.content.Intent
import android.os.IBinder

/** Lives for the length of one reminder so that Android lets the clip finish. */
class ReminderService : Service() {
    private var delivery: Delivery? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val id = intent?.getStringExtra(REMINDER_ID)
        val catalogue = Store(this).catalogue
        val reminder = catalogue.find { it.id == id } ?: catalogue.first()
        delivery = Delivery(this, reminder, this) { stopSelf(startId) }.also { it.start() }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        delivery?.finish()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        const val REMINDER_ID = "reminderId"
    }
}
