package me.sajitha.magpence

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.Typeface
import android.graphics.drawable.Icon
import android.os.Build
import android.util.TypedValue
import android.view.View
import android.view.View.MeasureSpec
import android.widget.FrameLayout
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.util.Calendar
import java.util.Locale
import kotlin.math.max
import kotlin.math.min

/** The colours of a theme, by the names Dart gives them. */
private class Colors(private val all: JSONObject) {
    operator fun get(name: String) = all.optLong(name).toInt()
}

/**
 * Turns what the app wrote down into the views of a widget. Without [data] it
 * asks to open the app. [isDark] is only given for a picture, as a widget
 * follows the app's own setting.
 */
class WidgetDrawer(
    private val context: Context,
    private val data: JSONObject?,
    isDark: Boolean? = null,
) {
    private val light = Colors(data?.optJSONObject("light") ?: JSONObject(FALLBACK))
    private val dark = Colors(data?.optJSONObject("dark") ?: JSONObject(FALLBACK))
    private val isNight =
        isDark ?: when (data?.optString("brightness")) {
            "light" -> false
            "dark" -> true
            else ->
                context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK ==
                    Configuration.UI_MODE_NIGHT_YES
        }

    // From Android 12 a widget can hold both and change along with the phone.
    // Before that it changes when it is next drawn.
    private val hasBoth =
        Build.VERSION.SDK_INT >= 31 &&
            isDark == null &&
            data?.optString("brightness") !in listOf("light", "dark")
    private val metrics = context.resources.displayMetrics

    // Larger text only as far as there is room for it.
    private val grow = context.resources.configuration.fontScale.coerceIn(0.85f, 1.2f)

    private val today: JSONObject? by lazy {
        val now = Calendar.getInstance()
        val date =
            String.format(
                Locale.ROOT,
                "%04d-%02d-%02d",
                now.get(Calendar.YEAR),
                now.get(Calendar.MONTH) + 1,
                now.get(Calendar.DAY_OF_MONTH),
            )
        data?.optJSONArray("days")?.objects()?.firstOrNull { it.optString("date") == date }
    }

    fun draw(kind: Kind, width: Int, height: Int): RemoteViews {
        // Some home screens don't say the size at first.
        val w = if (width > 0) width else if (kind == Kind.ADD) 80 else 320
        val h = if (height > 0) height else if (kind.ordinal >= Kind.ADD.ordinal) 84 else 176
        return when (kind) {
            Kind.ADD -> addButton()
            Kind.CATEGORIES -> categories(w)
            Kind.MONTH -> today?.optJSONObject("month")?.let { month(it, w) } ?: note(kind, OPEN_APP)
            Kind.SPENDING -> chart("spending")?.let { line(it, w, h, ::spendingLine) } ?: note(kind, OPEN_APP)
            Kind.MONEY -> chart("money")?.let { line(it, w, h, ::moneyLine) } ?: note(kind, OPEN_APP)
            else -> {
                val day = today ?: return note(kind, OPEN_APP)
                val budget = day.optJSONObject("budget") ?: return note(kind, R.string.widget_no_budget)
                if (kind == Kind.DAYS) days(budget, w, h) else bar(budget, w, h)
            }
        }
    }

    /** Days have the place of their charts in a list, as most have the same ones. */
    private fun chart(name: String): JSONObject? =
        today?.optInt(name, -1)?.let { data?.optJSONArray("charts")?.optJSONObject(it) }

    // The seven widgets

    private fun days(b: JSONObject, w: Int, h: Int): RemoteViews {
        val isWide = w >= WIDE
        val isOver = b.optBoolean("over")
        val v = views(if (isWide) R.layout.widget_days_wide else R.layout.widget_days_small)
        v.tint(R.id.back, "hero")
        val below = v.head(b, if (isOver) "expense" else "heroInk", if (isOver) "expense" else "heroMute", w, if (isWide) 112 else 32)
        if (isOver) {
            // On a panel of its own, where red is easy to read in every theme.
            v.setViewVisibility(R.id.panel, View.VISIBLE)
            v.tint(R.id.panel, "card")
            v.setViewVisibility(R.id.after, View.GONE)
            if (isWide) v.setViewVisibility(R.id.below, View.GONE)
            v.setViewPadding(R.id.head, px(10), px(6), px(10), px(6))
        }
        v.plus("heroButton", "onHeroButton", circle = true)
        if (isWide) {
            v.ends(b.optString(if (isOver) "spentLine" else "leftLine"), "heroInk", b.optString("limitLine"), "heroMute", w)
            val room = h - (if (isOver) 142 else 130 + below)
            v.picture(R.id.chart, w - 32, max(24, room)) { c, size -> dayBars(b, c, size) }
        } else {
            val value = b.optString(if (isOver) "limit" else "left")
            if (fits(value, 12, w - 32 - 52)) {
                v.text(R.id.label, b.optString(if (isOver) "limitWord" else "leftWord"), 14, "heroMute")
                v.text(R.id.value, value, 14, "heroInk", w - 32 - 52)
            } else {
                // Not beside the button, but there can be room above it.
                val line = b.optString(if (isOver) "limitLine" else "leftLine")
                if (h >= 170 && fits(line, 12, w - 32)) {
                    v.setViewVisibility(R.id.below, View.VISIBLE)
                    v.text(R.id.below, line, 14, "heroInk", w - 32)
                }
            }
        }
        v.opens(R.id.back_all, "budget")
        return v
    }

    private fun bar(b: JSONObject, w: Int, h: Int): RemoteViews {
        val isWide = w >= WIDE
        // The amount and the bar take up what a tall one has more than usual.
        val extra = if (isWide) (h - 176).coerceIn(0, 60) else 0
        val isOver = b.optBoolean("over")
        val v = views(if (isWide) R.layout.widget_bar_wide else R.layout.widget_bar_small)
        v.tint(R.id.back, "card")
        v.head(b, if (isOver) "expense" else "ink", "mute", w, if (isWide) 112 else 32, 32 + extra / 3)
        v.plus("card", "link", circle = false)
        val fill = if (isOver) "expenseBar" else if (b.optBoolean("low")) "gold" else "main"
        v.picture(R.id.chart, w - 32, if (isWide) 12 + extra / 4 else 8) { c, size ->
            size.pill(0f, 1f, c["bar"])
            size.pill(0f, b.optDouble("used").toFloat().coerceIn(0f, 1f), c[fill])
        }
        if (isWide) {
            v.ends(b.optString("spentLine"), "mute", b.optString(if (isOver) "limitLine" else "leftLine"), "ink", w)
        } else {
            val isRoomy = fits(b.optString("usedLine"), 14, w - 32 - 48)
            v.text(R.id.start, b.optString(if (isRoomy) "usedLine" else "usedPart"), 14, "mute")
        }
        v.opens(R.id.back_all, "budget")
        return v
    }

    private fun month(m: JSONObject, w: Int): RemoteViews {
        val isWide = w >= WIDE
        val v = views(if (isWide) R.layout.widget_month_wide else R.layout.widget_month_small)
        v.tint(R.id.back, "card")
        val net = m.optString("netColor")
        if (isWide) {
            v.text(R.id.title, m.optString("title"), 16, "ink")
            v.text(R.id.amount, "${m.optString("net")} ${m.optString("word")}", 16, net, w - 32 - 100)
        } else {
            v.text(R.id.title, m.optString("title"), 14, "ink")
            v.text(R.id.amount, m.optString("net"), 24, net, w - 32)
            v.text(R.id.after, m.optString("word"), 14, "mute")
        }
        val size = if (isWide) 22 else 14
        val amounts = listOf(m.optString("income"), m.optString("expense"))
        val longest = amounts.maxBy { widthOf(it, 14f) }
        var labels = listOf(m.optString("incomeWord"), m.optString("expenseWord"))
        fun room() = if (isWide) (w - 32) / 2 - 8 else w - 40 - labels.maxOf { widthOf(it, 14 * grow) }.toInt()
        if (!isWide && widthOf(longest, size * grow) > room()) {
            labels = listOf(R.string.widget_in, R.string.widget_out).map(context::getString)
        }
        v.text(R.id.income_label, labels[0], 14, "mute")
        v.text(R.id.expense_label, labels[1], 14, "mute")
        v.text(R.id.income, amounts[0], size, "income")
        v.text(R.id.expense, amounts[1], size, "expense")
        for (id in listOf(R.id.income, R.id.expense)) {
            v.setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_DIP, fit(longest, size, room(), smallest = 10))
        }
        v.picture(R.id.chart, w - 32, 8) { c, bar ->
            // Below zero when there is nothing to show yet.
            val share = m.optDouble("share").toFloat()
            when {
                share < 0f -> bar.pill(0f, 1f, c["bar"])
                share <= 0f -> bar.pill(0f, 1f, c["expenseBar"])
                share >= 1f -> bar.pill(0f, 1f, c["incomeBar"])
                else -> {
                    val gap = bar.dp(1f) / bar.width
                    val at = share.coerceIn(0.03f, 0.97f)
                    bar.pill(0f, at - gap, c["incomeBar"])
                    bar.pill(at + gap, 1f, c["expenseBar"])
                }
            }
        }
        v.opens(R.id.back_all, "analytics")
        return v
    }

    /** A card of Analytics with a line, which [draw] draws. */
    private fun line(
        c: JSONObject,
        w: Int,
        h: Int,
        draw: (JSONObject, Colors, Sheet, Boolean) -> Unit,
    ): RemoteViews {
        val isWide = w >= WIDE
        val room = w - 32
        val v = views(R.layout.widget_line)
        v.tint(R.id.back, "card")
        val title = c.optString(if (isWide) "title" else "shortTitle")
        val titleSize = if (isWide) 16 else 14
        val large = fit(title, titleSize, room, smallest = 10)
        v.text(R.id.title, title, titleSize, "ink")
        v.setTextViewTextSize(R.id.title, TypedValue.COMPLEX_UNIT_DIP, large)
        val all = c.optString("line")
        val words = if (isWide && fits(all, 12, room)) all else c.optString("shortLine")
        val size = fit(words, 14, room, smallest = 10)
        v.text(R.id.after, words, 14, "mute")
        v.setTextViewTextSize(R.id.after, TypedValue.COMPLEX_UNIT_DIP, size)
        // The edges, the two lines of text and the space around them.
        val taken = 32 + 10 + highOf(large) + highOf(size)
        // Android refuses pictures that are much larger than the screen.
        val most = metrics.widthPixels * 0.6f * metrics.heightPixels / px(room) / metrics.density
        val high = (h - taken).toInt().coerceIn(24, max(24, most.toInt()))
        v.picture(R.id.chart, room, high) { colors, to -> draw(c, colors, to, isWide) }
        v.opens(R.id.back_all, "analytics")
        return v
    }

    private fun addButton(): RemoteViews {
        val v = views(R.layout.widget_add)
        v.tint(R.id.back, "main")
        v.tint(R.id.plus, "onMain")
        v.opens(R.id.back_all, "add")
        return v
    }

    private fun categories(w: Int): RemoteViews {
        val v = views(R.layout.widget_categories)
        v.tint(R.id.back, "card")
        val all = data?.optJSONArray("categories")?.objects().orEmpty()
        val more = context.getString(R.string.widget_more)
        val shown = quickCategories(w, all.map { widthOf(it.optString("name"), 11f) }, widthOf(more, 11f))
        val picked = all.take(shown)
        val cell = (w - 20) / (shown + 1) - 6
        if (shown == 0) {
            // Too narrow for a card around it. Gone, it would lose its height too.
            v.setViewVisibility(R.id.back, View.INVISIBLE)
            v.setViewPadding(R.id.cells, 0, 0, 0, 0)
        }
        // All as small as the longest name has to be.
        val longest = (picked.map { it.optString("name") } + more).maxBy { widthOf(it, 13f) }
        fun RemoteViews.name(id: Int, name: String, color: String) {
            text(id, name, 13, color)
            setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_DIP, fit(longest, 13, cell, smallest = 11))
        }
        for ((i, ids) in CELLS.withIndex()) {
            val c = picked.getOrNull(i)
            v.setViewVisibility(ids[0], if (c == null) View.GONE else View.VISIBLE)
            if (c == null) continue
            v.name(ids[2], c.optString("name"), "ink")
            v.picture(ids[1], 24, 24) { colors, size -> size.icon(c.optString("path"), colors["ink"]) }
            v.opens(ids[0], "add:${c.optString("id")}")
        }
        v.tint(R.id.more_back, "main")
        v.tint(R.id.plus, "onMain")
        v.name(R.id.more_name, more, "onMain")
        v.opens(R.id.more, "add")
        return v
    }

    /** Says what is missing, in place of the amounts. */
    private fun note(kind: Kind, message: Int): RemoteViews {
        val v = views(R.layout.widget_note)
        val isHero = kind == Kind.DAYS
        v.tint(R.id.back, if (isHero) "hero" else "card")
        val title =
            when (kind) {
                Kind.MONTH -> R.string.widget_month
                Kind.SPENDING -> R.string.widget_spending
                Kind.MONEY -> R.string.widget_money
                else -> R.string.widget_safe
            }
        v.text(R.id.title, context.getString(title), 14, if (isHero) "heroMute" else "mute")
        v.text(R.id.after, context.getString(message), 16, if (isHero) "heroInk" else "ink")
        v.opens(R.id.back_all, if (message == OPEN_APP) "app" else "budget")
        return v
    }

    // Parts that they share

    /** Returns how high the words are that didn't fit beside the amount. */
    private fun RemoteViews.head(b: JSONObject, amount: String, quiet: String, w: Int, taken: Int, large: Int = 32): Int {
        val isWide = w >= WIDE
        val isOver = b.optBoolean("over")
        val figure = b.optString("amount")
        val words = b.optString("after")
        val wordColor = if (quiet == "expense") "heroMute" else quiet
        val size = if (isWide) large else 30
        // Less the edges of the panel around it.
        val room = w - taken - if (isOver) 20 else 0
        text(R.id.title, b.optString("title"), 14, quiet, room)
        text(R.id.amount, figure, size, amount, room)
        text(R.id.after, words, 14, wordColor)
        if (!isWide || widthOf(figure, size * grow) + 6 + widthOf(words, 14 * grow) <= room) return 0
        setViewVisibility(R.id.after, View.GONE)
        setViewVisibility(R.id.below, View.VISIBLE)
        text(R.id.below, words, 14, wordColor)
        return 18
    }

    private fun RemoteViews.plus(back: String, front: String, circle: Boolean) {
        if (circle) tint(R.id.plus_back, back) else setViewVisibility(R.id.plus_back, View.INVISIBLE)
        tint(R.id.plus, front)
        opens(R.id.add, "add")
    }

    /**
     * The same bars as on the budget card: a dashed line for an even share, and
     * the days above it in red. 1000 is as high as they go, and 400 the share.
     */
    private fun dayBars(b: JSONObject, c: Colors, to: Sheet) {
        val days = b.optJSONArray("bars") ?: return
        val today = b.optInt("today")
        val gap = to.dp(3f)
        val wide = (to.width - gap * (days.length() - 1)) / days.length()
        for (i in 0 until days.length()) {
            val part = days.optInt(i)
            val color =
                when {
                    i == today -> "gold"
                    part == 0 -> "heroFaint"
                    part > 400 -> "over"
                    else -> "lit"
                }
            val high = max(to.dp(3f), to.height * part / 1000f)
            val left = i * (wide + gap)
            val round = min(to.dp(2f), wide / 2)
            to.canvas.drawRoundRect(left, to.height - high, left + wide, to.height, round, round, fill(c[color]))
        }
        val line =
            Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = c["heroDash"]
                style = Paint.Style.STROKE
                strokeWidth = to.dp(1.5f)
                pathEffect = DashPathEffect(floatArrayOf(to.dp(5f), to.dp(3f)), 0f)
            }
        val y = to.height * 0.6f
        to.canvas.drawPath(Path().apply { moveTo(0f, y); lineTo(to.width, y) }, line)
    }

    /** The same as TrendLine in the app. 1000 is as high as the line goes. */
    private fun spendingLine(s: JSONObject, c: Colors, to: Sheet, isWide: Boolean) {
        val heights = s.optJSONArray("points")?.numbers().orEmpty()
        // Room for the dots of January and December on a narrow one.
        val side = max(0f, to.dp(6f) - to.width / 24)
        val cell = (to.width - 2 * side) / 12
        fun x(month: Int) = side + (month + 0.5f) * cell
        val name = words(c["mute"], 13f)
        // No wider than its month, also in bold.
        name.typeface = Typeface.DEFAULT_BOLD
        name.textSize *= min(1f, (cell - to.dp(1f)) / name.measureText("M"))
        val bottom = bottomOf(to, name)
        for ((i, initial) in "JFMAMJJASOND".withIndex()) {
            if (!hasNames(to)) break
            val isNow = i == s.optInt("month")
            name.typeface = if (isNow) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
            name.color = c[if (isNow) "ink" else "mute"]
            to.canvas.drawText("$initial", x(i) - name.measureText("$initial") / 2, to.height - name.fontMetrics.descent, name)
        }
        val label = words(c["ink"], 13f).apply { typeface = Typeface.DEFAULT_BOLD }
        val isRoomy = isWide && bottom - label.high() > to.dp(32f)
        val most = if (isRoomy) s.optString("peakAmount") else ""
        val top = if (most.isEmpty()) to.dp(7f) else label.high() + to.dp(8f)
        fun y(height: Int) = bottom - height / 1000f * (bottom - top)
        val from = s.optInt("from")
        val points = heights.mapIndexed { i, height -> PointF(x(from + i), y(height)) }
        to.level(bottom, fill(c["line"]).apply { strokeWidth = to.dp(1f) })
        if (s.has("average")) {
            val dashes = fill(c["mute"]).apply { strokeWidth = to.dp(1.5f) }
            dashes.pathEffect = DashPathEffect(floatArrayOf(to.dp(6f), to.dp(4f)), 0f)
            to.level(y(s.optInt("average")), dashes)
        }
        to.through(points, c["link"])
        points.getOrNull(s.optInt("peak", -1))?.let { at ->
            to.dot(at, 4f, c["link"], c["card"])
            val wide = label.measureText(most)
            val left = max(0f, min(at.x - wide / 2, to.width - wide))
            to.canvas.drawText(most, left, at.y - top - label.fontMetrics.ascent, label)
        }
        points.lastOrNull()?.let { to.dot(it, 5f, c["link"], c["card"]) }
    }

    /** The same as MoneyLine in the app. Zero is higher up when there was less than that. */
    private fun moneyLine(m: JSONObject, c: Colors, to: Sheet, isWide: Boolean) {
        val heights = m.optJSONArray("points")?.numbers().orEmpty()
        if (heights.size < 2) return
        val name = words(c["mute"], if (isWide) 13f else 12f)
        val edge = to.dp(7f)
        val bottom = bottomOf(to, name)
        fun x(i: Int) = edge + i * (to.width - 2 * edge) / (heights.size - 1)
        fun y(height: Int) = bottom - height / 1000f * (bottom - edge)
        val zero = y(m.optInt("zero"))
        val points = heights.mapIndexed { i, height -> PointF(x(i), y(height)) }
        val area = Path().apply { moveTo(points.first().x, zero) }
        for (p in points) area.lineTo(p.x, p.y)
        area.lineTo(points.last().x, zero)
        area.close()
        to.canvas.drawPath(area, fill(c["link"]).apply { alpha = 31 })
        to.level(zero, fill(c["line"]).apply { strokeWidth = to.dp(1f) })
        to.through(points, c["link"])
        to.dot(points.last(), 5f, c["link"], c["card"])
        // From the end back, leaving out names that don't fit.
        if (!hasNames(to)) return
        var free = to.width
        for (mark in m.optJSONArray("marks")?.objects().orEmpty().reversed()) {
            val text = mark.optString("name")
            val wide = name.measureText(text)
            val left = max(0f, min(x(mark.optInt("at")) - wide / 2, to.width - wide))
            if (left + wide > free) continue
            to.canvas.drawText(text, left, to.height - name.fontMetrics.descent, name)
            free = left - to.dp(8f)
        }
    }

    /** A very low chart is only the line, without the names of the months. */
    private fun hasNames(to: Sheet) = to.height >= to.dp(44f)

    private fun bottomOf(to: Sheet, name: Paint) =
        to.height - if (hasNames(to)) name.high() + to.dp(6f) else to.dp(7f)

    /** For text in a picture, [size] dp large before the phone's own setting. */
    private fun words(color: Int, size: Float) =
        fill(color).apply { textSize = size * grow * metrics.density }

    private fun Paint.high() = fontMetrics.descent - fontMetrics.ascent

    private fun views(layout: Int) = RemoteViews(context.packageName, layout)

    private fun RemoteViews.text(
        id: Int,
        text: String,
        size: Int,
        color: String,
        room: Int = Int.MAX_VALUE,
    ) {
        setTextViewText(id, text)
        paint(id, "setTextColor", color)
        setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_DIP, fit(text, size, room))
    }

    /** The two texts of the last line, both in the size that lets them fit. */
    private fun RemoteViews.ends(first: String, color: String, last: String, lastColor: String, w: Int) {
        text(R.id.start, first, 14, color)
        text(R.id.end, last, 14, lastColor)
        val size = fit("$first  $last", 14, w - 32, smallest = 10)
        for (id in listOf(R.id.start, R.id.end)) setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_DIP, size)
    }

    private fun fits(text: String, size: Int, room: Int) = widthOf(text, size * grow) <= room

    /** The size to show text in: [size], or smaller when it is wider than [room]. */
    private fun fit(text: String, size: Int, room: Int, smallest: Int = 12): Float {
        val full = size * grow
        val wide = widthOf(text, full)
        return if (wide <= room) full else min(full, max(smallest.toFloat(), full * room / wide))
    }

    /** In bold, the widest that any of the text is, and a bit for rounding. */
    private fun widthOf(text: String, size: Float) =
        Paint().apply { typeface = Typeface.DEFAULT_BOLD; textSize = size }.measureText(text) * 1.04f + 1

    /** How high a line of text of this size is. */
    private fun highOf(size: Float) = Paint().apply { textSize = size }.high()

    private fun RemoteViews.tint(id: Int, color: String) = paint(id, "setColorFilter", color)

    private fun RemoteViews.paint(id: Int, how: String, color: String) {
        if (hasBoth && Build.VERSION.SDK_INT >= 31) {
            setColorInt(id, how, light[color], dark[color])
        } else {
            setInt(id, how, (if (isNight) dark else light)[color])
        }
    }

    private fun RemoteViews.picture(id: Int, w: Int, h: Int, draw: (Colors, Sheet) -> Unit) {
        fun drawn(colors: Colors): Bitmap {
            val bitmap = Bitmap.createBitmap(px(max(1, w)), px(max(1, h)), Bitmap.Config.ARGB_8888)
            draw(colors, Sheet(Canvas(bitmap), bitmap.width.toFloat(), bitmap.height.toFloat()))
            return bitmap
        }
        if (hasBoth && Build.VERSION.SDK_INT >= 31) {
            setIcon(id, "setImageIcon", Icon.createWithBitmap(drawn(light)), Icon.createWithBitmap(drawn(dark)))
        } else {
            setImageViewBitmap(id, drawn(if (isNight) dark else light))
        }
    }

    /** Opens a part of the app: `add`, `add:` with a category, `budget` or `analytics`. */
    private fun RemoteViews.opens(id: Int, link: String) {
        val intent =
            Intent(context, MainActivity::class.java)
                .setAction(MainActivity.OPEN + link)
                // Clears Android's file picker away, which would be on top of it.
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        setOnClickPendingIntent(id, PendingIntent.getActivity(context, 0, intent, flags))
    }

    private fun px(dp: Int) = (dp * metrics.density).toInt()

    /** What a picture is drawn on. */
    private inner class Sheet(val canvas: Canvas, val width: Float, val height: Float) {
        fun dp(value: Float) = value * metrics.density

        fun pill(from: Float, to: Float, color: Int) {
            if (to <= from) return
            val right = max(from * width + height, to * width)
            canvas.drawRoundRect(from * width, 0f, right, height, height / 2, height / 2, fill(color))
        }

        /** A line from one side to the other. */
        fun level(y: Float, paint: Paint) =
            canvas.drawPath(
                Path().apply { moveTo(0f, y); lineTo(width, y) },
                paint.apply { style = Paint.Style.STROKE },
            )

        fun through(points: List<PointF>, color: Int) {
            // One point is only a dot.
            if (points.size < 2) return
            val line = Path().apply { moveTo(points[0].x, points[0].y) }
            for (p in points.drop(1)) line.lineTo(p.x, p.y)
            canvas.drawPath(
                line,
                fill(color).apply {
                    style = Paint.Style.STROKE
                    strokeWidth = dp(2f)
                    strokeCap = Paint.Cap.ROUND
                    strokeJoin = Paint.Join.ROUND
                },
            )
        }

        /** Has a ring in the colour of the card, so that it stands clear of lines. */
        fun dot(at: PointF, radius: Float, color: Int, ring: Int) {
            canvas.drawCircle(at.x, at.y, dp(radius + 2), fill(ring))
            canvas.drawCircle(at.x, at.y, dp(radius), fill(color))
        }

        /** Draws lines on a 24 by 24 grid, from the M, L, C and Z that Dart sends. */
        fun icon(path: String, color: Int) {
            val lines = Path()
            for (part in path.split(' ').filter { it.isNotEmpty() }) {
                val n = part.drop(1).split(',').mapNotNull { it.toFloatOrNull() }
                when {
                    part[0] == 'M' && n.size == 2 -> lines.moveTo(n[0], n[1])
                    part[0] == 'L' && n.size == 2 -> lines.lineTo(n[0], n[1])
                    part[0] == 'C' && n.size == 6 -> lines.cubicTo(n[0], n[1], n[2], n[3], n[4], n[5])
                    part[0] == 'Z' -> lines.close()
                }
            }
            canvas.scale(width / 24, height / 24)
            canvas.drawPath(
                lines,
                Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    this.color = color
                    style = Paint.Style.STROKE
                    strokeWidth = 1.8f
                    strokeCap = Paint.Cap.ROUND
                    strokeJoin = Paint.Join.ROUND
                },
            )
        }
    }

    private fun fill(color: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }

    /** The widget as a PNG, for the page in Settings. */
    fun picture(kind: Kind, width: Int, height: Int): ByteArray {
        val parent = FrameLayout(context)
        val view = draw(kind, width, height).apply(context, parent)
        val w = px(width)
        val h = px(height)
        view.measure(
            MeasureSpec.makeMeasureSpec(w, MeasureSpec.EXACTLY),
            MeasureSpec.makeMeasureSpec(h, MeasureSpec.EXACTLY),
        )
        view.layout(0, 0, w, h)
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        return ByteArrayOutputStream().use {
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)
            it.toByteArray()
        }
    }

    private companion object {
        /** From this width on, a widget has room for its wide form. */
        const val WIDE = 260
        val OPEN_APP = R.string.widget_open_app
        val CELLS =
            arrayOf(
                intArrayOf(R.id.cell_1, R.id.icon_1, R.id.name_1),
                intArrayOf(R.id.cell_2, R.id.icon_2, R.id.name_2),
                intArrayOf(R.id.cell_3, R.id.icon_3, R.id.name_3),
                intArrayOf(R.id.cell_4, R.id.icon_4, R.id.name_4),
            )

        /** Magpie, for a widget that is there before the app was ever opened. */
        const val FALLBACK =
            """{"hero":4279506716,"heroInk":4294967295,"heroMute":4290034630,"card":4294967295,
            "ink":4279506716,"mute":4284179052,"main":4285180913,"onMain":4278655539}"""
    }
}

/**
 * How many categories fit beside More on a Quick add widget that is [width]
 * wide, the first ones first. [names] and [more] are how wide the words are at
 * their smallest. A very long name is cut off sooner than that it leaves the
 * others out.
 */
internal fun quickCategories(width: Int, names: List<Float>, more: Float): Int =
    (names.size downTo 1).firstOrNull { count ->
        val widest = max(more, names.take(count).max())
        (width - 20) / (count + 1) - 6 >= widest.coerceIn(44f, 84f)
    } ?: 0

private fun JSONArray.numbers() = List(length()) { optInt(it) }

private fun JSONArray.objects() = (0 until length()).mapNotNull { optJSONObject(it) }
