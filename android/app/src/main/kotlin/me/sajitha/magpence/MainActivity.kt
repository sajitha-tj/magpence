package me.sajitha.magpence

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private val files = FilePicker(this)
    private val lock = PhoneLock(this, files)
    private var widgets: MethodChannel? = null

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
        intent = Intent(Intent.ACTION_MAIN)
        return if (isOld) null else action.removePrefix(OPEN)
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
    }

    @Deprecated("FlutterActivity has no newer way to get an answer")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!files.onResult(requestCode, resultCode, data) && !lock.onResult(requestCode, resultCode)) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
