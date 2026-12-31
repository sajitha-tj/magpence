package me.sajitha.magpence

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import org.json.JSONObject
import java.io.File
import java.util.Calendar

/** Every widget that can be on the home screen, by the name Dart uses for it. */
enum class Kind(val provider: Class<out MagpenceWidget>) {
    DAYS(DaysWidget::class.java),
    BAR(BarWidget::class.java),
    MONTH(MonthWidget::class.java),
    SPENDING(SpendingWidget::class.java),
    MONEY(MoneyWidget::class.java),
    ADD(AddWidget::class.java),
    CATEGORIES(CategoriesWidget::class.java),
    ;

    companion object {
        fun named(name: String?) = entries.firstOrNull { it.name.equals(name, ignoreCase = true) }
    }
}

/**
 * What the widgets show. The app writes it down whenever something changes,
 * for today and for each of the days to come, so that a widget never has to
 * work out an amount and is right after midnight without the app.
 */
object Widgets {
    // Not in backups, as it is made from the records again.
    private fun file(context: Context) = File(context.noBackupFilesDir, "widgets.json")

    fun save(context: Context, data: String) {
        val new = File(context.noBackupFilesDir, "widgets.new")
        new.writeText(data)
        if (!new.renameTo(file(context))) new.delete()
        showAll(context)
    }

    /** Null until the app has been opened. */
    fun read(context: Context): JSONObject? =
        runCatching { JSONObject(file(context).readText()) }.getOrNull()

    fun showAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context) ?: return
        for (kind in Kind.entries) {
            show(context, kind, manager.getAppWidgetIds(ComponentName(context, kind.provider)))
        }
        wakeAtMidnight(context)
    }

    fun show(context: Context, kind: Kind, ids: IntArray) {
        if (ids.isEmpty()) return
        val manager = AppWidgetManager.getInstance(context) ?: return
        val drawer = WidgetDrawer(context, read(context))
        for (id in ids) {
            val size = manager.getAppWidgetOptions(id)
            // How wide and high it is while the phone is held upright.
            val width = size.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
            val height = size.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
            manager.updateAppWidget(id, drawer.draw(kind, width, height))
        }
    }

    /**
     * Asks to be called when the next day starts. It doesn't wake the phone,
     * so on a sleeping one it happens when the screen next turns on.
     */
    fun wakeAtMidnight(context: Context) {
        val manager = AppWidgetManager.getInstance(context) ?: return
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val call =
            PendingIntent.getBroadcast(
                context,
                0,
                Intent(context, DaysWidget::class.java).setAction(NEW_DAY),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        val isUsed =
            Kind.entries.any {
                manager.getAppWidgetIds(ComponentName(context, it.provider)).isNotEmpty()
            }
        if (!isUsed) return alarms.cancel(call)
        val midnight =
            Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 1)
            }
        // The shortest that Android lets it be late for, without an exact alarm.
        alarms.setWindow(AlarmManager.RTC, midnight.timeInMillis, 10 * 60 * 1000L, call)
    }

    /** Whether the home screen can be asked to add a widget. */
    fun canAdd(context: Context) =
        Build.VERSION.SDK_INT >= 26 &&
            AppWidgetManager.getInstance(context)?.isRequestPinAppWidgetSupported == true

    /** Has the home screen ask where to put a widget. */
    fun add(context: Context, kind: Kind) =
        canAdd(context) &&
            Build.VERSION.SDK_INT >= 26 &&
            AppWidgetManager.getInstance(context)
                .requestPinAppWidget(ComponentName(context, kind.provider), null, null)

    const val NEW_DAY = "me.sajitha.magpence.NEW_DAY"
}

abstract class MagpenceWidget(private val kind: Kind) : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Widgets.NEW_DAY, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED ->
                Widgets.showAll(context)
            else -> super.onReceive(context, intent)
        }
    }

    // Also after the phone restarts and after the app is updated.
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        Widgets.show(context, kind, ids)
        Widgets.wakeAtMidnight(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = Widgets.show(context, kind, intArrayOf(id))

    override fun onDisabled(context: Context) = Widgets.wakeAtMidnight(context)
}

class DaysWidget : MagpenceWidget(Kind.DAYS)

class BarWidget : MagpenceWidget(Kind.BAR)

class MonthWidget : MagpenceWidget(Kind.MONTH)

class SpendingWidget : MagpenceWidget(Kind.SPENDING)

class MoneyWidget : MagpenceWidget(Kind.MONEY)

class AddWidget : MagpenceWidget(Kind.ADD)

class CategoriesWidget : MagpenceWidget(Kind.CATEGORIES)
