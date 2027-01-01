package dev.dhakkir.dhakkir

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

class Reminder(val id: String, val prompt: String, val text: String, val audio: String)

/** What must survive the process: the settings Flutter handed over and where the schedule stands. */
class Store(private val context: Context) {
    private val prefs = context.getSharedPreferences("reminders", Context.MODE_PRIVATE)

    val config: Config
        get() = Config.from(toMap(JSONObject(prefs.getString("config", null) ?: "{}")))

    /** Every known reminder. The bundled list stands in until Flutter has sent its own. */
    val catalogue: List<Reminder>
        get() {
            val list = prefs.getString("catalogue", null)?.let(::JSONArray)
                ?: context.assets.open("flutter_assets/assets/data/reminders.json")
                    .bufferedReader().use { JSONObject(it.readText()).getJSONArray("reminders") }
            return List(list.length()) { i ->
                list.getJSONObject(i).run {
                    Reminder(getString("id"), getString("prompt"), getString("text"), getString("audio"))
                }
            }
        }

    /** Returns true when the settings differ from the stored ones. */
    fun save(config: String, catalogue: String): Boolean {
        val changed = config != prefs.getString("config", null)
        prefs.edit().putString("config", config).putString("catalogue", catalogue).apply()
        return changed
    }

    var nextFire: Long?
        get() = time("nextFire")
        set(value) = setTime("nextFire", value)

    var pausedUntil: Long?
        get() = time("pausedUntil")?.takeIf { it > System.currentTimeMillis() }
        set(value) = setTime("pausedUntil", value)

    var lastId: String?
        get() = prefs.getString("lastId", null)
        set(value) = prefs.edit().putString("lastId", value).apply()

    private fun time(key: String) = prefs.getLong(key, 0).takeIf { it != 0L }

    private fun setTime(key: String, value: Long?) = prefs.edit().putLong(key, value ?: 0).apply()

    private fun toMap(o: JSONObject): Map<String, Any?> = o.keys().asSequence().associateWith { key ->
        when (val v = o.get(key)) {
            is JSONArray -> List(v.length(), v::get)
            else -> v
        }
    }
}
