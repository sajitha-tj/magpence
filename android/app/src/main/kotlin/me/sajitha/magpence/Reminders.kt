package me.sajitha.magpence

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.AtomicFile
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest
import java.security.SecureRandom
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

/**
 * Shows the reminders at their time, also when the app hasn't been opened for
 * days. Dart decides what they say and when they come, and writes that down
 * whenever something changes.
 */
object Reminders {
    // Kept on this phone only: neither in backups nor moved to a new phone.
    private fun file(context: Context) =
        AtomicFile(File(context.noBackupFilesDir, "reminders.json"))

    private fun manager(context: Context) =
        context.getSystemService(NotificationManager::class.java)!!

    /** Takes what Dart wrote down, and changes what is on the screen to match. */
    @Synchronized
    fun update(context: Context, data: String) {
        val list = JSONArray(data)
        val all = List(list.length()) { noticeOf(list.getJSONObject(it)) }
        val now = timeOf(System.currentTimeMillis())
        val (plan, changes) = read(context).updated(all, now)
        show(context, changes)
        run(context, plan)
    }

    /**
     * Shows what is due, and asks to be called for the next one. After a
     * restart or an update Android has cleared the ones that were there, and
     * they are [lost].
     */
    @Synchronized
    fun run(context: Context, before: ReminderPlan = read(context), lost: Boolean = false) {
        val now = timeOf(System.currentTimeMillis())
        val (plan, changes) = before.run(now, ::daysAgo)
        // Written down first, so that nothing is ever shown twice.
        write(context, plan)
        show(context, changes)
        if (lost) {
            for (s in plan.shown - changes.new.toSet()) {
                manager(context).notify(s.notice.id, NUMBER, draw(context, s, isSilent = true))
            }
        }
        val due = plan.nextDue
        // Exact alarms need a permission. Of the others, one is late by at most
        // ten minutes, but waits while the phone sleeps deeply. The other comes
        // then too, but can be an hour late. The first one that comes does it.
        setAlarm(context, DUE, due) { alarms, at, call ->
            alarms.setWindow(AlarmManager.RTC_WAKEUP, at, 10 * 60 * 1000L, call)
        }
        setAlarm(context, DUE_ASLEEP, due) { alarms, at, call ->
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, call)
        }
        // This one can wait until the phone is next used.
        setAlarm(context, CHANGE, plan.nextChange(now)) { alarms, at, call ->
            alarms.set(AlarmManager.RTC, at, call)
        }
    }

    /** Forgets one that was swiped away. */
    @Synchronized
    fun dismissed(context: Context, id: String) = write(context, read(context).without(id))

    private fun setAlarm(
        context: Context,
        action: String,
        time: String?,
        set: (AlarmManager, Long, PendingIntent) -> Unit,
    ) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val call =
            PendingIntent.getBroadcast(
                context,
                0,
                Intent(context, ReminderReceiver::class.java).setAction(action),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        val at = time?.let { format().parse(it) } ?: return alarms.cancel(call)
        set(alarms, at.time, call)
    }

    // The time as the clock shows it

    private fun format() = SimpleDateFormat("yyyy-MM-dd'T'HH:mm", Locale.US)

    private fun timeOf(millis: Long) = format().format(Date(millis))

    private fun daysAgo(day: String): Int {
        val then = format().parse("${day}T12:00") ?: return Int.MAX_VALUE
        val noon = format().parse("${timeOf(System.currentTimeMillis()).substringBefore('T')}T12:00")!!
        // Rounded, as a day can be an hour longer or shorter.
        return ((noon.time - then.time) / 86_400_000.0).roundToInt()
    }

    // What is on the screen

    private fun show(context: Context, changes: Changes) {
        val manager = manager(context)
        for (id in changes.gone) manager.cancel(id, NUMBER)
        for (s in changes.new) manager.notify(s.notice.id, NUMBER, draw(context, s))
        if (changes.quiet.isEmpty()) return
        // One that was swiped away stays away.
        val there = manager.activeNotifications.mapTo(HashSet()) { it.tag }
        for (s in changes.quiet) {
            if (s.notice.id in there) manager.notify(s.notice.id, NUMBER, draw(context, s))
        }
    }

    private fun draw(context: Context, shown: Shown, isSilent: Boolean = false): Notification {
        val (notice, words) = shown
        // What a lock screen shows where the phone hides what is private.
        val public = builder(context).setContentTitle(notice.label).build()
        return builder(context)
            .setContentTitle(words.title)
            .setContentText(words.text)
            .setStyle(
                Notification.BigTextStyle().bigText(words.more ?: words.text),
            )
            .setContentIntent(open(context, notice.link))
            .setDeleteIntent(
                PendingIntent.getBroadcast(
                    context,
                    0,
                    Intent(context, ReminderReceiver::class.java).setAction(DISMISSED + notice.id),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
            .setAutoCancel(true)
            // Only the first time makes a sound.
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(public)
            .apply {
                for ((text, link) in notice.buttons) addAction(button(context, text, link))
                // Only the first of a group would make a sound, and there is none.
                if (isSilent && Build.VERSION.SDK_INT >= 26) {
                    setGroup("silent").setGroupAlertBehavior(Notification.GROUP_ALERT_SUMMARY)
                }
            }
            .build()
    }

    @Suppress("DEPRECATION")
    private fun builder(context: Context): Notification.Builder {
        val builder =
            if (Build.VERSION.SDK_INT >= 26) {
                addChannel(context)
                Notification.Builder(context, CHANNEL)
            } else {
                Notification.Builder(context).setDefaults(Notification.DEFAULT_ALL)
            }
        return builder
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(context.getColor(R.color.ic_launcher_background))
            .setCategory(Notification.CATEGORY_REMINDER)
    }

    private fun addChannel(context: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        manager(context).createNotificationChannel(
            NotificationChannel(
                CHANNEL,
                context.getString(R.string.reminders),
                NotificationManager.IMPORTANCE_DEFAULT,
            ),
        )
    }

    private fun button(context: Context, text: String, link: String): Notification.Action {
        val icon: Icon? = null
        val action = Notification.Action.Builder(icon, text, open(context, link))
        // Older versions unlock the phone before they open any app.
        if (Build.VERSION.SDK_INT >= 31) action.setAuthenticationRequired(true)
        return action.build()
    }

    /** Every tap goes through the app, and so through App lock. */
    private fun open(context: Context, link: String): PendingIntent =
        PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java)
                .setAction(MainActivity.OPEN + link)
                .putExtra(KEY, key(context))
                // Clears Android's file picker away, which would be on top of it.
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

    // Who sent a tap

    /**
     * A secret that only the app's own notifications carry. Any app can start
     * the main screen, and none of them may approve or skip a record that way.
     */
    @Synchronized
    private fun key(context: Context): String {
        val file = File(context.noBackupFilesDir, "reminders.key")
        runCatching { file.readText() }.getOrNull()?.let { if (it.length == 64) return it }
        val bytes = ByteArray(32).also(SecureRandom()::nextBytes)
        return bytes.joinToString("") { "%02x".format(Locale.US, it) }.also(file::writeText)
    }

    fun isOwn(context: Context, intent: Intent): Boolean {
        val given = runCatching { intent.getStringExtra(KEY) }.getOrNull() ?: return false
        return MessageDigest.isEqual(given.toByteArray(), key(context).toByteArray())
    }

    // Whether the phone lets them through

    fun isAllowed(context: Context): Boolean {
        val manager = manager(context)
        if (!manager.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT < 26) return true
        val channel = manager.getNotificationChannel(CHANNEL) ?: return true
        return channel.importance != NotificationManager.IMPORTANCE_NONE
    }

    // The file

    private fun read(context: Context): ReminderPlan =
        runCatching {
            val o = JSONObject(file(context).readFully().decodeToString())
            ReminderPlan(
                coming = o.getJSONArray("coming").objects().map(::noticeOf),
                shown =
                    o.getJSONArray("shown").objects().map {
                        Shown(noticeOf(it.getJSONObject("notice")), wordsOf(it.getJSONObject("words")))
                    },
                lastDays =
                    o.getJSONObject("lastDays").let { days ->
                        days.keys().asSequence().associateWith(days::getString)
                    },
            )
        }.getOrDefault(ReminderPlan())

    private fun write(context: Context, plan: ReminderPlan) {
        val o =
            JSONObject()
                .put("coming", JSONArray(plan.coming.map(::toJson)))
                .put(
                    "shown",
                    JSONArray(
                        plan.shown.map {
                            JSONObject().put("notice", toJson(it.notice)).put("words", toJson(it.words))
                        },
                    ),
                )
                .put("lastDays", JSONObject(plan.lastDays))
        val file = file(context)
        val out = file.startWrite()
        try {
            out.write(o.toString().toByteArray())
            file.finishWrite(out)
        } catch (e: java.io.IOException) {
            file.failWrite(out)
            throw e
        }
    }

    private fun JSONArray.objects() = List(length(), ::getJSONObject)

    private fun JSONObject.text(name: String) = if (has(name)) getString(name) else null

    private fun wordsOf(o: JSONObject) =
        Words(o.getString("from"), o.getString("title"), o.text("text"), o.text("more"))

    private fun toJson(w: Words) =
        JSONObject().put("from", w.from).put("title", w.title).put("text", w.text).put("more", w.more)

    private fun noticeOf(o: JSONObject) =
        Notice(
            id = o.getString("id"),
            at = o.getString("at"),
            label = o.getString("label"),
            link = o.getString("link"),
            words = o.getJSONArray("words").objects().map(::wordsOf),
            until = o.text("until"),
            every = if (o.has("every")) o.getInt("every") else null,
            buttons =
                o.getJSONArray("buttons").objects().map { it.getString("text") to it.getString("link") },
        )

    private fun toJson(n: Notice) =
        JSONObject()
            .put("id", n.id)
            .put("at", n.at)
            .put("label", n.label)
            .put("link", n.link)
            .put("words", JSONArray(n.words.map(::toJson)))
            .put("until", n.until)
            .put("every", n.every)
            .put(
                "buttons",
                JSONArray(
                    n.buttons.map { (text, link) -> JSONObject().put("text", text).put("link", link) },
                ),
            )

    const val DUE = "me.sajitha.magpence.REMINDER_DUE"
    const val DUE_ASLEEP = "me.sajitha.magpence.REMINDER_DUE_ASLEEP"
    const val CHANGE = "me.sajitha.magpence.REMINDER_CHANGE"
    const val DISMISSED = "me.sajitha.magpence.REMINDER_DISMISSED."
    private const val KEY = "me.sajitha.magpence.KEY"
    private const val CHANNEL = "reminders"

    /** The same for all, as each has an ID of its own beside it. */
    private const val NUMBER = 1
}

/**
 * Called when a reminder is due. Android forgets what it was asked when the
 * phone restarts or the app is updated, and a change of the clock or the time
 * zone moves every reminder, so those come here too.
 */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // The app may be open, and an error here would close it, such as when
        // the phone has no space left.
        runCatching { handle(context, intent.action ?: return) }
    }

    private fun handle(context: Context, action: String) {
        when (action) {
            Reminders.DUE,
            Reminders.DUE_ASLEEP,
            Reminders.CHANGE,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> Reminders.run(context)
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> Reminders.run(context, lost = true)
            else ->
                if (action.startsWith(Reminders.DISMISSED)) {
                    Reminders.dismissed(context, action.removePrefix(Reminders.DISMISSED))
                }
        }
    }
}

/** What the Reminders screen asks of the phone. */
class ReminderCalls(private val activity: Activity) : MethodChannel.MethodCallHandler {
    /** Who waits for the answer to Android's question. */
    private var waiting: MethodChannel.Result? = null

    fun connect(messenger: BinaryMessenger) =
        MethodChannel(messenger, "magpence/reminders").setMethodCallHandler(this)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "update" -> {
                Reminders.update(activity.applicationContext, call.arguments as String)
                result.success(null)
            }
            "allowed" -> result.success(Reminders.isAllowed(activity))
            "ask" -> ask(result)
            "openSettings" -> {
                openSettings()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun ask(result: MethodChannel.Result) {
        // Before Android 13 there is nothing to ask for.
        if (Build.VERSION.SDK_INT < 33 || waiting != null || Reminders.isAllowed(activity)) {
            return result.success(null)
        }
        waiting = result
        activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), ASK)
    }

    /** Whether the answer was for this. */
    fun onAnswer(request: Int): Boolean {
        if (request != ASK) return false
        waiting?.success(null)
        waiting = null
        return true
    }

    private fun openSettings() {
        val app = Uri.fromParts("package", activity.packageName, null)
        val details = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app)
        val screens =
            if (Build.VERSION.SDK_INT >= 26) {
                listOf(
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName),
                    details,
                )
            } else {
                listOf(details)
            }
        for (screen in screens) {
            try {
                // Apart from the app, which its icon then goes back to.
                return activity.startActivity(screen.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            } catch (_: ActivityNotFoundException) {
                // The next one is on every phone.
            }
        }
    }

    private companion object {
        /** Unlike the numbers that FilePicker and PhoneLock use. */
        const val ASK = 7302
    }
}
