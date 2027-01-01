package dev.dhakkir.dhakkir

import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.pm.ServiceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log

/**
 * One reminder on its way to the user: the clip, the popup, and leaving no trace afterwards.
 * [service] is null when Android refused a foreground service. [onDone] is called exactly once.
 */
class Delivery(
    private val context: Context,
    private val reminder: Reminder,
    private val service: Service?,
    private val onDone: () -> Unit,
) {
    private val config = Store(context).config
    private val timers = Handler(Looper.getMainLooper())
    private val player = ClipPlayer(context)
    private var card: ReminderCard? = null
    private var showing = config.showPopup
    private var sounding = false
    private var finished = false

    fun start() {
        current?.finish()
        current = this
        stayAwake(context)
        sounding = maySound(context)
        if (showing) card = try {
            ReminderCard.show(context, reminder, config.popupSeconds, ::open, ::quietHour, ::finish)
        } catch (e: RuntimeException) { // For one, a vendor that grants the permission but blocks the window.
            Log.w("dhakkir", "No card, using a notification: $e")
            null
        }
        notifyUser()
        if (sounding) {
            val hint = AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
            // Since Android 15 an app without a foreground service is never granted focus.
            player.play(reminder.audio, config.volume, hint, focusRequired = service != null) {
                sounding = false
                finishIfOver()
            }
        }
        timers.postDelayed(::endPopup, config.popupSeconds * 1000L)
        timers.postDelayed(::finish, if (service != null) LONGEST else LONGEST_BROADCAST)
    }

    fun finish() {
        if (finished) return
        finished = true
        if (current === this) current = null
        timers.removeCallbacksAndMessages(null)
        player.stop()
        card?.dismiss()
        service?.stopForeground(Service.STOP_FOREGROUND_REMOVE)
        notifications(context).cancel(Notifications.ID)
        wakeLock?.let { if (it.isHeld) it.release() }
        onDone()
    }

    private fun notifyUser() {
        val loud = showing && card == null
        if (!loud && service == null) return
        val notification = Notifications.build(context, reminder, loud, sounding)
        if (service != null) {
            try {
                if (Build.VERSION.SDK_INT >= 29) service.startForeground(
                    Notifications.ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
                ) else service.startForeground(Notifications.ID, notification)
                return
            } catch (e: RuntimeException) {
                Log.w("dhakkir", "Foreground refused: $e")
            }
        }
        // Dropped by the system without an error when notifications are off.
        if (loud) notifications(context).notify(Notifications.ID, notification)
    }

    private fun open() {
        context.startActivity(MainActivity.intent(context, reminder.id))
        endPopup()
    }

    private fun quietHour() {
        Reminders.pauseForAnHour(context)
        finish()
    }

    private fun endPopup() {
        showing = false
        card?.dismiss()
        finishIfOver()
    }

    private fun finishIfOver() {
        if (!showing && !sounding) finish()
    }

    companion object {
        /** A safety net; clips are far shorter. */
        private const val LONGEST = 120_000L

        /** Android reports a broadcast that is not finished within 60 seconds as hanging. */
        private const val LONGEST_BROADCAST = 50_000L

        private var current: Delivery? = null
        private var wakeLock: PowerManager.WakeLock? = null

        /** Ends the reminder on screen, and clears a notification left by a process that died. */
        fun dismiss(context: Context) {
            current?.finish() ?: notifications(context).cancel(Notifications.ID)
        }

        /** Keeps the processor on until [finish]: an alarm only does so until its receiver returns. */
        fun stayAwake(context: Context) {
            val lock = wakeLock ?: context.getSystemService(PowerManager::class.java)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "dhakkir:reminder")
                .apply { setReferenceCounted(false) }
                .also { wakeLock = it }
            lock.acquire(LONGEST)
        }

        /** Not on silent or vibrate, in Do Not Disturb, in a call, or over a clip played in the app. */
        fun maySound(context: Context): Boolean {
            val audio = context.getSystemService(AudioManager::class.java)
            return Store(context).config.playSound &&
                audio.ringerMode == AudioManager.RINGER_MODE_NORMAL &&
                audio.mode == AudioManager.MODE_NORMAL &&
                notifications(context).currentInterruptionFilter <=
                NotificationManager.INTERRUPTION_FILTER_ALL &&
                !ClipPlayer.inUse
        }

        private fun notifications(context: Context) =
            context.getSystemService(NotificationManager::class.java)
    }
}
