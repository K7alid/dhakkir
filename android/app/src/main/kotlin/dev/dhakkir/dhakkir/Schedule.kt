package dev.dhakkir.dhakkir

import java.util.Calendar
import kotlin.random.Random

private const val MINUTE = 60_000L

/**
 * The user's choices and the rules for when the next reminder is due. Mirrors `ReminderConfig` in
 * lib/features/reminders/domain/reminder_config.dart; both are tested on test/fixtures/schedule_vectors.json.
 * Free of Android classes so that it runs in a plain JVM test.
 */
data class Config(
    val enabled: Boolean,
    val fixedMode: Boolean,
    val intervalMinutes: Int,
    val fixedTimes: List<Int>,
    val reminderIds: List<String>,
    val sequential: Boolean,
    val quietEnabled: Boolean,
    val quietStart: Int,
    val quietEnd: Int,
    val playSound: Boolean,
    val volume: Float,
    val showPopup: Boolean,
    val popupSeconds: Int,
) {
    /** The next due moment strictly after [from] in epoch milliseconds, or null for never. */
    fun nextFire(from: Long): Long? {
        if (!enabled || reminderIds.isEmpty()) return null
        if (!fixedMode) return pushOutOfQuiet(from + intervalMinutes * MINUTE)
        return (0..1).firstNotNullOfOrNull { day ->
            fixedTimes.sorted().map { at(from, it, day) }.firstOrNull { it > from }
        }
    }

    /**
     * What to do with an alarm planned for [planned] when alarms must be set again (reboot, app
     * update, clock change, app start). One that is overdue but not too late still goes off, and a
     * running interval carries on if it still makes sense.
     */
    fun resume(planned: Long?, now: Long, from: Long = now): Long? {
        val fresh = nextFire(from) ?: return null
        if (planned != null && planned <= now && !isTooLate(planned, now)) return planned
        val keep = !fixedMode && planned != null && planned in (from + 1)..fresh &&
            pushOutOfQuiet(planned) == planned
        return if (keep) planned else fresh
    }

    /** Picks the reminder to say after [last]. [catalogue] is every known id, in order. */
    fun pick(catalogue: List<String>, last: String?, random: Random = Random): String? {
        val chosen = catalogue.filter { it in reminderIds }
        if (chosen.size < 2) return chosen.firstOrNull()
        if (!sequential) return chosen.filter { it != last }.random(random)
        val position = catalogue.indexOf(last)
        return chosen.firstOrNull { catalogue.indexOf(it) > position } ?: chosen.first()
    }

    private fun pushOutOfQuiet(time: Long): Long {
        if (!quietEnabled || !isQuiet(time)) return time
        val end = at(time, quietEnd)
        return if (end > time) end else at(time, quietEnd, 1)
    }

    private fun isQuiet(time: Long): Boolean {
        val c = Calendar.getInstance().apply { timeInMillis = time }
        val m = c[Calendar.HOUR_OF_DAY] * 60 + c[Calendar.MINUTE]
        return if (quietStart <= quietEnd) m in quietStart until quietEnd
        else m >= quietStart || m < quietEnd
    }

    /** [minuteOfDay] on the local day of [time], [days] later. */
    private fun at(time: Long, minuteOfDay: Int, days: Int = 0): Long =
        Calendar.getInstance().run {
            timeInMillis = time
            add(Calendar.DAY_OF_MONTH, days)
            set(Calendar.HOUR_OF_DAY, minuteOfDay / 60)
            set(Calendar.MINUTE, minuteOfDay % 60)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            timeInMillis
        }

    companion object {
        /** Ten minutes, plus the most an inexact alarm may lag while the phone is awake. */
        private const val TOO_LATE = 11 * MINUTE

        fun isTooLate(due: Long, now: Long) = now - due > TOO_LATE

        /** [j] is the decoded JSON of `ReminderConfig.toJson`; missing keys take its defaults. */
        fun from(j: Map<String, Any?>) = Config(
            enabled = j["enabled"] as? Boolean ?: true,
            fixedMode = j["mode"] == "fixedTimes",
            intervalMinutes = (j["intervalMinutes"] as? Number)?.toInt() ?: 15,
            fixedTimes = (j["fixedTimes"] as? List<*>)?.map { (it as Number).toInt() }
                ?: listOf(480, 780, 960, 1140, 1320),
            reminderIds = (j["reminderIds"] as? List<*>)?.map { it as String } ?: emptyList(),
            sequential = j["order"] == "sequential",
            quietEnabled = j["quietEnabled"] as? Boolean ?: true,
            quietStart = (j["quietStart"] as? Number)?.toInt() ?: (23 * 60),
            quietEnd = (j["quietEnd"] as? Number)?.toInt() ?: (6 * 60),
            playSound = j["playSound"] as? Boolean ?: true,
            volume = (j["volume"] as? Number)?.toFloat() ?: 0.8f,
            showPopup = j["showPopup"] as? Boolean ?: true,
            popupSeconds = (j["popupSeconds"] as? Number)?.toInt() ?: 8,
        )
    }
}
