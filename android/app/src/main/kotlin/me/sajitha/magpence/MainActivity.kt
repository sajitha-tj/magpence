package me.sajitha.magpence

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private val files = FilePicker(this)
    private val lock = PhoneLock(this, files)
    private val reminders = ReminderCalls(this)
    private var widgets: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Android can close the app to save memory, and later opens it with the
        // same intent. That is no new tap.
        if (savedInstanceState != null) intent = Intent(Intent.ACTION_MAIN)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Hands a web address to the browser, so the app itself never opens it.
        // Answers whether something could.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "magpence/browser")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") return@setMethodCallHandler result.notImplemented()
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as String)))
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.success(false)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "magpence/files")
            .setMethodCallHandler(files)
        files.finishSaving()
        lock.connect(flutterEngine.dartExecutor.binaryMessenger)
        reminders.connect(flutterEngine.dartExecutor.binaryMessenger)
        widgets =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "magpence/widgets").apply {
                setMethodCallHandler(::onWidgetCall)
            }
    }

    private fun onWidgetCall(call: MethodCall, result: MethodChannel.Result) {
        val kind = Kind.named(call.argument<String>("kind"))
        when (call.method) {
            "update" -> {
                Widgets.save(applicationContext, call.argument<String>("data")!!)
                result.success(null)
            }
            // What the tap that started the app was for. It is answered once.
            "opened" -> result.success(takeLink())
            "canAdd" -> result.success(Widgets.canAdd(this))
            "add" -> result.success(kind != null && Widgets.add(this, kind))
            "picture" -> {
                val drawer =
                    WidgetDrawer(this, JSONObject(call.argument<String>("data")!!), call.argument("dark"))
                result.success(
                    drawer.picture(kind!!, call.argument<Int>("width")!!, call.argument<Int>("height")!!),
                )
            }
            else -> result.notImplemented()
        }
    }

    private fun takeLink(): String? {
        val action = intent?.action ?: return null
        // Opening the app again from the list of recent apps repeats its intent.
        val isOld = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (!action.startsWith(OPEN)) return null
        val link = action.removePrefix(OPEN)
        // Other apps can start this screen too. They may open a place in it, but
        // only the app's own notifications can ask for more.
        val isAllowed = link.substringBefore(':') in PLACES || Reminders.isOwn(this, intent)
        intent = Intent(Intent.ACTION_MAIN)
        return if (isOld || !isAllowed) null else link
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        // Older versions of Android say this before the app is back.
        lock.onBack()
        takeLink()?.let { widgets?.invokeMethod("open", it) }
    }

    override fun onStart() {
        super.onStart()
        lock.onBack()
    }

    override fun onStop() {
        lock.onLeft()
        super.onStop()
    }

    companion object {
        /** Starts the action of a tap on a widget, and the place to open ends it. */
        const val OPEN = "me.sajitha.magpence.open."

        /** What changes nothing by itself. */
        private val PLACES =
            setOf("add", "income", "home", "budget", "analytics", "recurring", "backup")
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (!reminders.onAnswer(requestCode)) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }

    @Deprecated("FlutterActivity has no newer way to get an answer")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!files.onResult(requestCode, resultCode, data) && !lock.onResult(requestCode, resultCode)) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
