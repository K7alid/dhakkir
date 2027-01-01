package dev.dhakkir.dhakkir

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var bridge: Bridge? = null

    /** The reminder whose popup started the app, until Flutter asks for it. */
    private var launchReminder: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Reopening from the recent apps list repeats the old intent.
        val old = savedInstanceState != null ||
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (!old) launchReminder = intent.getStringExtra(REMINDER_ID)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        bridge = Bridge(this, flutterEngine.dartExecutor.binaryMessenger) {
            launchReminder.also { launchReminder = null }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        bridge?.close()
        bridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra(REMINDER_ID)?.let { bridge?.openReminder(it) }
    }

    /** Also runs after a permission dialog or settings page closes, which may allow exact alarms. */
    override fun onResume() {
        super.onResume()
        Reminders.restore(this)
    }

    companion object {
        private const val REMINDER_ID = "reminderId"

        fun intent(context: Context, reminderId: String): Intent =
            Intent(context, MainActivity::class.java)
                .putExtra(REMINDER_ID, reminderId)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
    }
}
