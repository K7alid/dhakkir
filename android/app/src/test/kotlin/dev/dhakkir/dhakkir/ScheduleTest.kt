package dev.dhakkir.dhakkir

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.text.SimpleDateFormat
import java.util.Locale

class ScheduleTest {
    private val format = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.ROOT)
    private fun time(s: String) = format.parse(s)!!.time
    private fun config(vararg values: Pair<String, Any?>) =
        Config.from(mapOf<String, Any?>("reminderIds" to listOf("x")) + values)

    @Test
    fun `agrees with Dart on every shared vector`() {
        val vectors = Json(File("../../test/fixtures/schedule_vectors.json").readText()).value() as List<*>
        assertTrue(vectors.size >= 17)
        for (v in vectors) {
            v as Map<*, *>
            @Suppress("UNCHECKED_CAST")
            val config = config(*(v["config"] as Map<String, Any?>).toList().toTypedArray())
            val next = config.nextFire(time(v["from"] as String))
            assertEquals(v["name"] as String, v["expected"], next?.let { format.format(it) })
        }
    }

    @Test
    fun `a running interval survives a reboot, a passed one starts over`() {
        val c = config("intervalMinutes" to 60, "quietEnabled" to false)
        val now = time("2027-01-01T10:00:00")
        val planned = time("2027-01-01T10:20:00")
        assertEquals(planned, c.resume(planned, now))
        assertEquals(c.nextFire(now), c.resume(time("2027-01-01T09:00:00"), now))
        assertEquals(c.nextFire(now), c.resume(null, now))
        // The clock was set back: the old plan is now too far away.
        assertEquals(c.nextFire(now), c.resume(time("2027-01-01T15:00:00"), now))
    }

    @Test
    fun `an overdue reminder still goes off unless it is too late`() {
        val now = time("2027-01-01T10:00:00")
        val due = time("2027-01-01T09:55:00")
        val tooOld = time("2027-01-01T09:45:00")
        for (c in listOf(config("intervalMinutes" to 60), config("mode" to "fixedTimes"))) {
            assertEquals(due, c.resume(due, now))
            assertEquals(c.nextFire(now), c.resume(tooOld, now))
        }
        assertNull(config("enabled" to false).resume(due, now))
    }

    @Test
    fun `a plan that a clock change moved into quiet hours is dropped`() {
        val c = config("intervalMinutes" to 30)
        val resumed = c.resume(time("2027-01-01T23:10:00"), time("2027-01-01T22:50:00"))
        assertEquals("2027-01-02T06:00:00", format.format(resumed))
    }

    @Test
    fun `fixed times and pauses are always computed afresh`() {
        val now = time("2027-01-01T10:00:00")
        val fixed = config("mode" to "fixedTimes", "fixedTimes" to listOf(780))
        assertEquals(time("2027-01-01T13:00:00"), fixed.resume(time("2027-01-01T12:00:00"), now))
        val interval = config("intervalMinutes" to 15)
        val paused = time("2027-01-01T11:00:00")
        assertEquals(time("2027-01-01T11:15:00"), interval.resume(time("2027-01-01T10:10:00"), now, paused))
        assertEquals(time("2027-01-01T11:15:00"), interval.resume(time("2027-01-01T11:15:00"), now, paused))
    }

    @Test
    fun `random order never repeats, sequential follows the catalogue`() {
        val all = listOf("a", "b", "c", "d")
        val random = config("reminderIds" to listOf("d", "a", "b"))
        var last: String? = null
        repeat(200) {
            val next = random.pick(all, last)
            assertNotEquals(last, next)
            assertNotEquals("c", next)
            last = next
        }
        val inOrder = config("reminderIds" to listOf("d", "a", "b"), "order" to "sequential")
        assertEquals(listOf("a", "b", "d", "a"), listOf(null, "a", "b", "d").map { inOrder.pick(all, it) })
        assertEquals("d", inOrder.pick(all, "c"))
        assertEquals("x", config().pick(listOf("x"), "x"))
        assertNull(config().pick(listOf("gone"), null))
    }
}

/** Just enough JSON for the fixture; Android's own parser is a stub in JVM tests. */
private class Json(private val s: String) {
    private var i = 0

    private fun peek(): Char {
        while (s[i].isWhitespace() || s[i] == ',' || s[i] == ':') i++
        return s[i]
    }

    fun value(): Any? = when (peek()) {
        '[' -> buildList { i++; while (peek() != ']') add(value()); i++ }
        '{' -> buildMap { i++; while (peek() != '}') put(value() as String, value()); i++ }
        '"' -> s.substring(i + 1, s.indexOf('"', i + 1)).also { i += it.length + 2 }
        else -> Regex("[-\\w.]+").matchAt(s, i)!!.value.let {
            i += it.length
            when (it) { "true" -> true; "false" -> false; "null" -> null; else -> it.toDouble() }
        }
    }
}
