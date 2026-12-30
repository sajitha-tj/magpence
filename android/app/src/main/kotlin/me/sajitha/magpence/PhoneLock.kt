package me.sajitha.magpence

import android.app.Activity
import android.app.KeyguardManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.hardware.biometrics.BiometricManager.Authenticators
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.os.SystemClock
import android.provider.Settings
import android.view.View
import android.view.ViewGroup
import android.view.ViewGroup.LayoutParams
import android.view.WindowInsets
import android.view.WindowManager.LayoutParams.FLAG_SECURE
import android.widget.Toast
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The phone's side of App lock. It asks for the phone's own lock, tells Dart
 * how long the app was away, and keeps what is on the screen covered until
 * Dart has decided whether to lock.
 */
class PhoneLock(private val activity: Activity, private val files: FilePicker) :
    MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private val keyguard by lazy { activity.getSystemService(KeyguardManager::class.java)!! }

    /** Who waits for the answer to Android's prompt. */
    private var waiting: MethodChannel.Result? = null

    private var isOn = false
    private var colour = 0
    private var hidesRecents = false

    /** When the app was left, on a clock that only a restart sets back. */
    private var leftAt: Long? = null

    /** What the app itself had opened when it was left. */
    private var errand: String? = null
    private var cover: View? = null

    /** An [OnBackInvokedCallback], which older phones don't know. */
    private var backGuard: Any? = null

    fun connect(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "magpence/lock").also { it.setMethodCallHandler(this) }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ask" -> ask(call.arguments as String, result)
            "protect" -> {
                isOn = call.argument<Boolean>("on")!!
                colour = call.argument<Number>("colour")!!.toInt()
                hideRecents(isOn && call.argument<Boolean>("hidesRecents")!!)
                if (Build.VERSION.SDK_INT >= 33) guardBack(call.argument<Boolean>("isCovered")!!)
                result.success(null)
            }
            "leave" -> {
                (call.arguments as String?)?.let {
                    Toast.makeText(activity, it, Toast.LENGTH_SHORT).show()
                }
                result.success(activity.moveTaskToBack(true))
            }
            // Before Android 13 an app can only hide there by stopping them.
            "stopsScreenshots" -> result.success(Build.VERSION.SDK_INT < 33)
            "openSettings" -> result.success(openSettings())
            else -> result.notImplemented()
        }
    }

    // The prompt

    /** Answers `passed`, `cancelled`, or `none` when the phone has no lock. */
    private fun ask(title: String, result: MethodChannel.Result) {
        if (waiting != null) return result.success("cancelled")
        if (!keyguard.isDeviceSecure) return result.success("none")
        waiting = result
        // Android 10 and older can't show one prompt for both a fingerprint
        // and a PIN in this way. Their own screen for the PIN takes both.
        if (Build.VERSION.SDK_INT >= 30) showPrompt(title) else showPinScreen(title)
    }

    private fun answer(text: String) {
        waiting?.success(text)
        waiting = null
    }

    @RequiresApi(30)
    private fun showPrompt(title: String) {
        val answers =
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) =
                    answer("passed")

                override fun onAuthenticationError(code: Int, message: CharSequence) {
                    when (code) {
                        BiometricPrompt.BIOMETRIC_ERROR_CANCELED,
                        BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED,
                        BiometricPrompt.BIOMETRIC_ERROR_TIMEOUT,
                        BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT,
                        BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT -> answer("cancelled")
                        // The prompt itself doesn't work, which must not shut
                        // anyone out.
                        else -> showPinScreen(title)
                    }
                }
            }
        try {
            BiometricPrompt.Builder(activity)
                .setTitle(title)
                // Weak lets in every face and fingerprint that the phone
                // unlocks with. Strong would leave out the face on many.
                .setAllowedAuthenticators(
                    Authenticators.BIOMETRIC_WEAK or Authenticators.DEVICE_CREDENTIAL,
                )
                .setConfirmationRequired(false)
                .build()
                .authenticate(CancellationSignal(), activity.mainExecutor, answers)
        } catch (_: RuntimeException) {
            showPinScreen(title)
        }
    }

    @Suppress("DEPRECATION")
    private fun showPinScreen(title: String) {
        // Null when the phone's lock was removed just now.
        val screen =
            keyguard.createConfirmDeviceCredentialIntent(title, null) ?: return answer("none")
        try {
            activity.startActivityForResult(screen, ASK)
        } catch (_: ActivityNotFoundException) {
            answer("cancelled")
        }
    }

    /** Whether the answer was for this. */
    fun onResult(request: Int, code: Int): Boolean {
        if (request != ASK) return false
        answer(if (code == Activity.RESULT_OK) "passed" else "cancelled")
        return true
    }

    private fun openSettings(): Boolean {
        for (action in listOf(Settings.ACTION_SECURITY_SETTINGS, Settings.ACTION_SETTINGS)) {
            try {
                // Apart from the app, which its icon then goes back to.
                activity.startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: ActivityNotFoundException) {
                // The next one is on every phone.
            }
        }
        return false
    }

    // Leaving the app and coming back

    /** The app is no longer on the screen. */
    fun onLeft() {
        leftAt = SystemClock.elapsedRealtime()
        errand =
            when {
                waiting != null -> "prompt"
                files.isOpen -> "picker"
                else -> null
            }
        if (!isOn) return
        // Android can show the last picture of the app again before Dart has
        // drawn a new one.
        val view = cover ?: View(activity).also {
            it.isClickable = true
            activity.addContentView(it, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
            cover = it
        }
        view.setBackgroundColor(colour)
    }

    /**
     * Tells Dart that the app is on its way back. It has to come before what a
     * widget was tapped for. Dart answers once the right screen is drawn.
     */
    fun onBack() {
        val left = leftAt ?: return
        leftAt = null
        val uncover =
            object : MethodChannel.Result {
                override fun success(result: Any?) = uncover()

                override fun error(code: String, message: String?, details: Any?) = uncover()

                override fun notImplemented() = uncover()
            }
        channel?.invokeMethod(
            "back",
            mapOf("away" to SystemClock.elapsedRealtime() - left, "errand" to errand),
            uncover,
        )
    }

    private fun uncover() {
        // It was left again since.
        if (leftAt != null) return
        cover?.let { (it.parent as? ViewGroup)?.removeView(it) }
        cover = null
    }

    private fun hideRecents(hide: Boolean) {
        if (hide == hidesRecents) return
        hidesRecents = hide
        if (Build.VERSION.SDK_INT >= 33) {
            activity.setRecentsScreenshotEnabled(!hide)
        } else if (hide) {
            activity.window.addFlags(FLAG_SECURE)
        } else {
            activity.window.clearFlags(FLAG_SECURE)
        }
    }

    /**
     * Takes the back gesture before Flutter does, which would hand it to the
     * screens behind the lock. Where a phone still has the back button of
     * before, that goes through Flutter, and Dart stops it there.
     */
    @RequiresApi(33)
    private fun guardBack(on: Boolean) {
        if (on == (backGuard != null)) return
        val dispatcher = activity.onBackInvokedDispatcher
        if (on) {
            val guard = OnBackInvokedCallback {
                // The keyboard closes first, as it does everywhere else. It
                // would hear of this itself, if this didn't come before it.
                val window = activity.window
                val keyboard = WindowInsets.Type.ime()
                if (window.decorView.rootWindowInsets?.isVisible(keyboard) == true) {
                    window.insetsController?.hide(keyboard)
                } else {
                    channel?.invokeMethod("goBack", null)
                }
            }
            dispatcher.registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_OVERLAY, guard)
            backGuard = guard
        } else {
            dispatcher.unregisterOnBackInvokedCallback(backGuard as OnBackInvokedCallback)
            backGuard = null
        }
    }

    private companion object {
        /** Unlike the numbers that FilePicker uses. */
        const val ASK = 7301
    }
}
