package me.sajitha.magpence

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import kotlin.concurrent.thread

/**
 * Saves and opens files through Android's own picker. The app only ever gets
 * the one file that was picked, so it needs no permission.
 */
class FilePicker(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private var waiting: MethodChannel.Result? = null
    private var toSave: ByteArray? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (waiting != null) return result.error("busy", null, null)
        val intent =
            when (call.method) {
                "save" -> {
                    toSave = call.argument<ByteArray>("bytes")
                    Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .setType(call.argument<String>("type"))
                        .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                }
                // Phones disagree on the type of a CSV file, so it asks for any.
                "open" -> Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
                else -> return result.notImplemented()
            }
        waiting = result
        try {
            activity.startActivityForResult(
                intent.addCategory(Intent.CATEGORY_OPENABLE),
                if (call.method == "save") SAVE else OPEN,
            )
        } catch (_: ActivityNotFoundException) {
            waiting = null
            toSave = null
            result.error("failed", null, null)
        }
    }

    /** Whether the answer was for this picker. */
    fun onResult(request: Int, code: Int, data: Intent?): Boolean {
        if (request != SAVE && request != OPEN) return false
        val result = waiting ?: return true
        val bytes = toSave
        waiting = null
        toSave = null
        val uri = data?.data
        if (code != Activity.RESULT_OK || uri == null) {
            result.success(if (request == SAVE) false else null)
            return true
        }
        // A file can be in the cloud, so this may take a while.
        thread {
            val answer = runCatching { if (request == SAVE) save(uri, bytes!!) else open(uri) }
            activity.runOnUiThread {
                answer
                    .onSuccess { result.success(it) }
                    .onFailure {
                        val code =
                            when (it) {
                                is TooBig -> "big"
                                is CantReplace -> "keep"
                                is LeftBroken -> "broken"
                                else -> "failed"
                            }
                        result.error(code, null, null)
                    }
            }
        }
        return true
    }

    private fun save(uri: Uri, bytes: ByteArray): Boolean {
        val files = activity.contentResolver
        saveSafely(
            bytes,
            size = { query(uri, OpenableColumns.SIZE) { getLong(0) } },
            read = { read(uri) },
            write = { content ->
                // "wt" empties a file that is written over, which "w" may not do.
                val out = files.openOutputStream(uri, "wt") ?: throw IOException()
                out.use { it.write(content) }
            },
            delete = { DocumentsContract.deleteDocument(files, uri) },
        )
        return true
    }

    private fun open(uri: Uri): Map<String, Any> {
        val bytes = read(uri)
        val name = query(uri, OpenableColumns.DISPLAY_NAME) { getString(0) }
        return mapOf("name" to (name ?: "File"), "bytes" to bytes)
    }

    private fun read(uri: Uri): ByteArray {
        val input = activity.contentResolver.openInputStream(uri) ?: throw IOException()
        return input.use {
            val all = ByteArrayOutputStream()
            val part = ByteArray(64 * 1024)
            while (true) {
                val n = it.read(part)
                if (n < 0) break
                all.write(part, 0, n)
                if (all.size() > MAX_SIZE) throw TooBig()
            }
            all.toByteArray()
        }
    }

    /** What Android knows about a file, or null when it doesn't. */
    private fun <T> query(uri: Uri, column: String, get: Cursor.() -> T): T? =
        activity.contentResolver.query(uri, arrayOf(column), null, null, null)?.use {
            if (it.moveToFirst() && !it.isNull(0)) it.get() else null
        }

    private class TooBig : IOException()

    private companion object {
        const val SAVE = 71
        const val OPEN = 72
        const val MAX_SIZE = 50 * 1024 * 1024
    }
}
