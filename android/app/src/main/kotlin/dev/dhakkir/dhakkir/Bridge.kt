package dev.dhakkir.dhakkir

import android.Manifest.permission.POST_NOTIFICATIONS
import android.annotation.SuppressLint
import android.app.Activity
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** The Flutter side's way in and out. Channels are described in docs/CONTRACTS.md. */
class Bridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
    private val takeLaunchReminder: () -> String?,
) {
    private val context = activity.applicationContext
    private val reminders = MethodChannel(messenger, "dhakkir/reminders")
    private val audio = MethodChannel(messenger, "dhakkir/audio")
    private val player = ClipPlayer(context)

    /** Nothing is sent before Flutter has made its first call. */
    private var listening = false

    init {
        reminders.setMethodCallHandler(::onRemindersCall)
        audio.setMethodCallHandler(::onAudioCall)
        Reminders.onStatusChanged = ::sendStatus
    }

    fun close() {
        Reminders.onStatusChanged = null
        reminders.setMethodCallHandler(null)
        audio.setMethodCallHandler(null)
        player.stop()
    }

    private fun sendStatus() {
        if (listening) reminders.invokeMethod("statusChanged", status())
    }

    fun openReminder(id: String) = reminders.invokeMethod("openReminder", mapOf("id" to id))

    private fun onRemindersCall(call: MethodCall, result: MethodChannel.Result) {
        listening = true
        when (call.method) {
            "getStatus" -> return result.success(status())
            "takeLaunchReminder" -> return result.success(takeLaunchReminder())
            "apply" -> Reminders.apply(context, call.argument("config")!!, call.argument("catalogue")!!)
            "fireNow" -> Reminders.fireNow(context, call.argument("id"))
            "pauseUntil" -> Reminders.pause(context, call.argument<Number>("ms")?.toLong())
            "requestPermission" -> requestPermission(call.argument("name")!!)
            else -> return result.notImplemented()
        }
        result.success(null)
    }

    private fun onAudioCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "play" -> {
                val asset = call.argument<String>("asset")!!
                val volume = call.argument<Number>("volume")?.toFloat() ?: 1f
                Delivery.dismiss(context)
                player.play(asset, volume, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT, focusRequired = true) {
                    audio.invokeMethod("finished", mapOf("asset" to asset))
                }
            }
            "stop" -> player.stop()
            else -> return result.notImplemented()
        }
        result.success(null)
    }

    private fun status(): Map<String, Any?> {
        val store = Store(context)
        val permissions = mutableMapOf(
            "notifications" to
                context.getSystemService(NotificationManager::class.java).areNotificationsEnabled(),
            "batteryUnrestricted" to context.getSystemService(PowerManager::class.java)
                .isIgnoringBatteryOptimizations(context.packageName),
            "overlay" to Settings.canDrawOverlays(context),
        )
        if (Build.VERSION.SDK_INT >= 31) permissions["exactAlarm"] = Alarms.mayBeExact(context)
        return mapOf(
            "nextFireMs" to store.nextFire,
            "pausedUntilMs" to store.pausedUntil,
            "permissions" to permissions,
        )
    }

    private fun requestPermission(name: String) {
        when (name) {
            "notifications" -> requestNotifications()
            "exactAlarm" ->
                if (Build.VERSION.SDK_INT >= 31) openSettings(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
            // Reminders are the app's whole purpose, which is the case this dialog exists for.
            "batteryUnrestricted" ->
                @SuppressLint("BatteryLife")
                openSettings(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
            "overlay" -> openSettings(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)
        }
    }

    /** The system prompt, or the settings page once Android has stopped showing the prompt. */
    private fun requestNotifications() {
        val asked = context.getSharedPreferences("permissions", 0)
        if (Build.VERSION.SDK_INT >= 33 && (!asked.contains(POST_NOTIFICATIONS) ||
                activity.shouldShowRequestPermissionRationale(POST_NOTIFICATIONS))
        ) {
            asked.edit().putBoolean(POST_NOTIFICATIONS, true).apply()
            activity.requestPermissions(arrayOf(POST_NOTIFICATIONS), 1)
        } else if (Build.VERSION.SDK_INT >= 26) {
            start(
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName),
            )
        } else {
            openSettings(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
        }
    }

    private fun openSettings(action: String) =
        start(Intent(action, Uri.fromParts("package", context.packageName, null)))

    private fun start(intent: Intent) = try {
        activity.startActivity(intent)
    } catch (e: ActivityNotFoundException) { // Some vendors drop pages; this one always exists.
        activity.startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", context.packageName, null),
            ),
        )
    }
}
