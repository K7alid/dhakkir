package dev.dhakkir.dhakkir

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build

/** The reminder as a notification. It never makes a sound itself: the voice is the sound. */
object Notifications {
    const val ID = 1
    private const val POPUP = "popup"
    private const val PLAYING = "playing"

    /** [loud] pops up on screen; otherwise it only accounts for the service behind the card. */
    fun build(context: Context, reminder: Reminder, loud: Boolean, sounding: Boolean): Notification {
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            createChannels(context)
            Notification.Builder(context, if (loud) POPUP else PLAYING)
        } else {
            legacyBuilder(context, loud)
        }
        builder.setSmallIcon(R.drawable.ic_reminder)
            .setColor(context.getColor(R.color.primary))
            .setContentTitle(reminder.prompt)
            .setContentText(reminder.text)
            .setStyle(Notification.BigTextStyle().bigText(reminder.text))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setShowWhen(false)
            .setContentIntent(
                PendingIntent.getActivity(context, 0, MainActivity.intent(context, reminder.id), FLAGS),
            )
            .setDeleteIntent(broadcast(context, ReminderReceiver.STOP))
        if (sounding) builder.addAction(action(context, R.string.stop_sound, ReminderReceiver.STOP))
        builder.addAction(action(context, R.string.quiet_hour, ReminderReceiver.QUIET_HOUR))
        if (Build.VERSION.SDK_INT >= 31) builder.setForegroundServiceBehavior(
            if (loud) Notification.FOREGROUND_SERVICE_IMMEDIATE else Notification.FOREGROUND_SERVICE_DEFERRED,
        )
        return builder.build()
    }

    private fun createChannels(context: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        fun channel(id: String, name: Int, importance: Int) =
            NotificationChannel(id, context.getString(name), importance).apply {
                setSound(null, null)
                setShowBadge(false)
            }
        context.getSystemService(NotificationManager::class.java).createNotificationChannels(
            listOf(
                channel(POPUP, R.string.channel_popup, NotificationManager.IMPORTANCE_HIGH),
                channel(PLAYING, R.string.channel_playing, NotificationManager.IMPORTANCE_LOW),
            ),
        )
    }

    /** Before channels, only a notification that vibrates pops up, so this one does for 0 ms. */
    @Suppress("DEPRECATION")
    private fun legacyBuilder(context: Context, loud: Boolean) = Notification.Builder(context).apply {
        setPriority(if (loud) Notification.PRIORITY_HIGH else Notification.PRIORITY_LOW)
        if (loud) setVibrate(longArrayOf(0))
    }

    private fun action(context: Context, label: Int, action: String) = Notification.Action.Builder(
        Icon.createWithResource(context, R.drawable.ic_reminder),
        context.getString(label),
        broadcast(context, action),
    ).build()

    private fun broadcast(context: Context, action: String) = PendingIntent.getBroadcast(
        context, 0, Intent(context, ReminderReceiver::class.java).setAction(action), FLAGS,
    )

    private const val FLAGS = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
}
