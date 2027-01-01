package dev.dhakkir.dhakkir

import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/** Decides when reminders happen. [Delivery] is how one reaches the user. */
object Reminders {
    private const val HOUR = 60 * 60_000L

    /** Ten minutes, plus the most an inexact alarm may lag while the phone is awake. */
    private const val TOO_LATE = 11 * 60_000L

    /** Set while the Flutter UI is alive. */
    var onStatusChanged: (() -> Unit)? = null

    fun apply(context: Context, config: String, catalogue: String) {
        if (Store(context).save(config, catalogue)) reschedule(context) else restore(context)
    }

    fun pause(context: Context, until: Long?) {
        Store(context).pausedUntil = until
        reschedule(context)
    }

    fun pauseForAnHour(context: Context) = pause(context, System.currentTimeMillis() + HOUR)

    /** Sets the alarm again after the system lost it or the clock moved. */
    fun restore(context: Context) {
        val store = Store(context)
        val now = System.currentTimeMillis()
        plan(context, store, store.config.resume(store.nextFire, now, store.pausedUntil ?: now))
    }

    /** An alarm went off. Returns the reminder to deliver, if any. */
    fun onAlarm(context: Context): Reminder? {
        val store = Store(context)
        val due = store.nextFire ?: return null
        val now = System.currentTimeMillis()
        // The backup alarm, delivered together with the main one that was already handled.
        if (due - now > 1000) return null
        // The next alarm comes first: nothing that goes wrong later may break the chain.
        reschedule(context, maxOf(now, due))
        return if (now - due > TOO_LATE) null else next(store)
    }

    /** Hands [reminder] to a foreground service, or calls [otherwise] when Android refuses one. */
    fun deliver(context: Context, reminder: Reminder, otherwise: () -> Unit) {
        if (!Store(context).config.showPopup && !Delivery.maySound(context)) return
        Delivery.stayAwake(context)
        val intent = Intent(context, ReminderService::class.java)
            .putExtra(ReminderService.REMINDER_ID, reminder.id)
        try {
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent)
            else context.startService(intent)
        } catch (e: RuntimeException) {
            Log.w("dhakkir", "No foreground service, delivering without one: $e")
            otherwise()
        }
    }

    fun fireNow(context: Context, id: String?) {
        val store = Store(context)
        val reminder = store.catalogue.find { it.id == id } ?: next(store) ?: return
        deliver(context, reminder) { Delivery(context, reminder, null) {}.start() }
    }

    private fun next(store: Store): Reminder? {
        val catalogue = store.catalogue
        val ids = catalogue.map { it.id }
        val id = store.config.pick(ids, store.lastId) ?: return null
        store.lastId = id
        return catalogue.first { it.id == id }
    }

    private fun reschedule(context: Context, from: Long = System.currentTimeMillis()) {
        val store = Store(context)
        plan(context, store, store.config.nextFire(maxOf(from, store.pausedUntil ?: 0)))
    }

    private fun plan(context: Context, store: Store, at: Long?) {
        store.nextFire = at
        Alarms.set(context, at)
        onStatusChanged?.invoke()
    }
}
