package me.sajitha.magpence

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class ReminderPlanTest {
    private fun notice(
        id: String,
        at: String,
        until: String? = null,
        every: Int? = null,
        words: List<Words> = listOf(Words(at.substringBefore('T') + "T00:00", id, null, null)),
    ) = Notice(id, at, "Label", "home", words, until, every, emptyList())

    private val rent =
        notice(
            "rent",
            "2027-01-04T09:00",
            until = "2027-01-06T00:00",
            words =
                listOf(
                    Words("2027-01-04T00:00", "due tomorrow", "Rs 1", null),
                    Words("2027-01-05T00:00", "due today", "Rs 1", null),
                ),
        )

    private fun ReminderPlan.at(now: String, daysAgo: Int = 0) = run(now) { daysAgo }

    private fun planOf(vararg notices: Notice) =
        ReminderPlan().updated(notices.toList(), "2027-01-01T00:00").first

    @Test
    fun `each comes once, at its time`() {
        val plan = planOf(rent)
        assertEquals("2027-01-04T09:00", plan.nextDue)
        assertEquals(Changes(), plan.at("2027-01-04T08:59").second)
        val (after, changes) = plan.at("2027-01-04T09:00")
        assertEquals(listOf("due tomorrow"), changes.new.map { it.words.title })
        assertEquals(null, after.nextDue)
        assertEquals(Changes(), after.at("2027-01-04T09:05").second)
    }

    @Test
    fun `a phone that was off says what is right by then`() {
        val plan = planOf(rent)
        assertEquals(listOf("due today"), plan.at("2027-01-05T07:00").second.new.map { it.words.title })
        assertEquals(Changes(), plan.at("2027-01-06T00:00").second)
    }

    @Test
    fun `the words change at midnight without a sound, and it goes in the end`() {
        val (shown, _) = planOf(rent).at("2027-01-04T09:00")
        assertEquals("2027-01-05T00:00", shown.nextChange("2027-01-04T09:00"))
        val (next, changes) = shown.at("2027-01-05T00:00")
        assertTrue(changes.new.isEmpty())
        assertEquals(listOf("due today"), changes.quiet.map { it.words.title })
        assertEquals("2027-01-06T00:00", next.nextChange("2027-01-05T00:00"))
        assertEquals(setOf("rent"), next.at("2027-01-06T00:00").second.gone)
    }

    @Test
    fun `days that were missed are not made up for`() {
        val days =
            (1..4).map { notice("day", "2027-01-0${it}T20:00", until = "2027-01-0${it + 1}T00:00") }
        val plan = planOf(*days.toTypedArray())
        assertTrue(plan.at("2027-01-04T10:00").second.new.isEmpty())
        assertEquals("2027-01-04T20:00", plan.at("2027-01-04T10:00").first.nextDue)
    }

    @Test
    fun `one that no longer holds goes, and a changed one stays without a sound`() {
        val (shown, _) = planOf(rent).at("2027-01-04T09:00")
        assertEquals(setOf("rent"), shown.updated(emptyList(), "2027-01-04T10:00").second.gone)
        assertEquals(Changes(), shown.updated(listOf(rent), "2027-01-04T10:00").second)
        val hidden = rent.copy(words = rent.words.map { it.copy(text = null) })
        val (_, changes) = shown.updated(listOf(hidden), "2027-01-04T10:00")
        assertEquals(listOf<String?>(null), changes.quiet.map { it.words.text })
        assertTrue(changes.gone.isEmpty())
    }

    @Test
    fun `opening the app late doesn't lose one that is due, nor repeat one`() {
        val now = "2027-01-04T09:10"
        val (late, _) = planOf(rent).updated(listOf(rent), now)
        assertEquals(1, late.at(now).second.new.size)
        // Turned on after its time had passed.
        val (fresh, _) = ReminderPlan().updated(listOf(rent), now)
        assertTrue(fresh.at(now).second.new.isEmpty())
        val (again, _) = late.at(now).first.updated(listOf(rent), now)
        assertTrue(again.at(now).second.new.isEmpty())
    }

    @Test
    fun `one that was swiped away is forgotten`() {
        val (shown, _) = planOf(rent).at("2027-01-04T09:00")
        val left = shown.without("rent")
        assertTrue(left.shown.isEmpty())
        assertEquals(Changes(), left.updated(listOf(rent), "2027-01-04T10:00").second)
        assertTrue(left.at("2027-01-05T00:00").second.quiet.isEmpty())
    }

    @Test
    fun `a weekly one never comes twice in a week`() {
        val first = notice("backup", "2027-01-04T09:00", every = 7)
        val (shown, _) = planOf(first).at("2027-01-04T09:00")
        assertEquals("2027-01-04", shown.lastDays["backup"])
        val (moved, _) = shown.updated(listOf(first.copy(at = "2027-01-04T20:00")), "2027-01-04T10:00")
        assertTrue(moved.at("2027-01-04T20:00", daysAgo = 0).second.new.isEmpty())
        assertTrue(moved.at("2027-01-10T20:00", daysAgo = 6).second.new.isEmpty())
        assertEquals(1, moved.at("2027-01-11T20:00", daysAgo = 7).second.new.size)
    }
}
