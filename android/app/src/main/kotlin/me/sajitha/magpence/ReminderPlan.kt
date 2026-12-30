package me.sajitha.magpence

/** What a notification says from a time on. */
data class Words(val from: String, val title: String, val text: String?, val more: String?)

/**
 * A reminder as Dart wrote it down. Times are what the clock shows, as
 * `2026-12-28T20:00`, so they sort as text and need no time zone.
 */
data class Notice(
    val id: String,
    val at: String,
    val label: String,
    val link: String,
    val words: List<Words>,
    val until: String?,
    /** At most once in so many days. */
    val every: Int?,
    /** What each button says, and what it opens. */
    val buttons: List<Pair<String, String>>,
) {
    fun wordsAt(now: String) = words.lastOrNull { it.from <= now } ?: words.first()

    fun isOver(now: String) = until != null && until <= now
}

/** A notification that was shown, and what it said last. */
data class Shown(val notice: Notice, val words: Words)

/** What to change on the screen. Those in [quiet] were there already. */
data class Changes(
    val new: List<Shown> = emptyList(),
    val quiet: List<Shown> = emptyList(),
    val gone: Set<String> = emptySet(),
)

/**
 * The reminders that are still to come, and those that were shown. It knows
 * nothing of Android, so that it can be tested without a phone.
 */
data class ReminderPlan(
    val coming: List<Notice> = emptyList(),
    val shown: List<Shown> = emptyList(),
    /** The day on which each with [Notice.every] was last shown. */
    val lastDays: Map<String, String> = emptyMap(),
) {
    /**
     * Takes [all] from the app in place of what there was. One whose time has
     * passed is new to nobody, unless it was to come and the phone is late.
     */
    fun updated(all: List<Notice>, now: String): Pair<ReminderPlan, Changes> {
        val late = coming.mapTo(HashSet()) { it.id to it.at }
        val holding = all.filter { it.at <= now && !it.isOver(now) }.associateBy { it.id }
        val still =
            shown.mapNotNull { old ->
                holding[old.notice.id]?.let { Shown(it, it.wordsAt(now)) to (it != old.notice) }
            }
        val kept = still.mapTo(HashSet()) { it.first.notice.id }
        val plan =
            copy(
                coming = all.filter { it.at > now || (it.id to it.at) in late },
                shown = still.map { it.first },
            )
        return plan to
            Changes(
                quiet = still.filter { it.second }.map { it.first },
                gone = shown.map { it.notice.id }.filterTo(HashSet()) { it !in kept },
            )
    }

    /** Shows what is due. [daysAgo] tells how many days ago a day was. */
    fun run(now: String, daysAgo: (String) -> Int): Pair<ReminderPlan, Changes> {
        val (due, later) = coming.partition { it.at <= now }
        val new =
            due.groupBy { it.id }
                .map { (_, same) -> same.maxBy { it.at } }
                .filter { !it.isOver(now) }
                .filter { n ->
                    val last = lastDays[n.id]
                    n.every == null || last == null || daysAgo(last) !in 0 until n.every
                }
                .map { Shown(it, it.wordsAt(now)) }
        val replaced = new.mapTo(HashSet()) { it.notice.id }
        val (over, left) =
            shown.filter { it.notice.id !in replaced }.partition { it.notice.isOver(now) }
        val changed = left.map { it.copy(words = it.notice.wordsAt(now)) }
        val today = now.substringBefore('T')
        return copy(
            coming = later,
            shown = changed + new,
            lastDays =
                lastDays + new.filter { it.notice.every != null }.associate { it.notice.id to today },
        ) to
            Changes(
                new = new,
                quiet = changed.filterIndexed { i, s -> s != left[i] },
                gone = over.mapTo(HashSet()) { it.notice.id },
            )
    }

    /** The person swiped it away, so it must not come back by itself. */
    fun without(id: String) = copy(shown = shown.filter { it.notice.id != id })

    /** When the next one is due. */
    val nextDue: String?
        get() = coming.minOfOrNull { it.at }

    /** When one that is shown has to say something else, or go. */
    fun nextChange(now: String): String? =
        shown
            .flatMap { s -> s.notice.words.map { it.from } + listOfNotNull(s.notice.until) }
            .filter { it > now }
            .minOrNull()
}
