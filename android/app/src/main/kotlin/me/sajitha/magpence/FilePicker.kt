package me.sajitha.magpence

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.widget.Toast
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
    private val files by lazy { activity.contentResolver }
    private val saver by lazy { SafeSave(activity.noBackupFilesDir) }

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

    private fun save(uri: Uri, bytes: ByteArray): Boolean =
        synchronized(saving) {
            // Lets the app put a file back after it was stopped.
            runCatching { files.takePersistableUriPermission(uri, BOTH) }
            try {
                saver.save(Picked(uri), bytes)
            } finally {
                if (!saver.isUnfinished(uri.toString())) letGo(uri)
            }
            true
        }

    /** Undoes the saves that were cut off when the app stopped. */
    fun finishSaving() {
        if (saver.isEmpty) return
        thread {
            synchronized(saving) {
                val reachable =
                    files.persistedUriPermissions.filter { it.isWritePermission }.map { it.uri.toString() }
                val ended =
                    saver.finish { if (it in reachable) Picked(Uri.parse(it)) else null }
                for ((address, ending) in ended) {
                    if (ending != Ending.WAITS) letGo(Uri.parse(address))
                }
                val news = ended.filter { it.third }.map { it.second }
                if (news.isEmpty()) return@thread
                val isBack = news.all { it == Ending.UNDONE }
                activity.runOnUiThread {
                    val text = if (isBack) R.string.save_undone else R.string.save_broken
                    Toast.makeText(activity, text, Toast.LENGTH_LONG).show()
                }
            }
        }
    }

    private fun letGo(uri: Uri) {
        runCatching { files.releasePersistableUriPermission(uri, BOTH) }
    }

    private inner class Picked(private val uri: Uri) : PickedFile {
        override val address = uri.toString()

        override fun size() = query(uri, OpenableColumns.SIZE) { getLong(0) }

        override fun read() = files.openInputStream(uri) ?: throw IOException()

        // "wt" empties a file that is written over, which "w" may not do.
        override fun write() = files.openOutputStream(uri, "wt") ?: throw IOException()

        override fun delete() {
            DocumentsContract.deleteDocument(files, uri)
        }
    }

    private fun open(uri: Uri): Map<String, Any> {
        val bytes = read(uri)
        val name = query(uri, OpenableColumns.DISPLAY_NAME) { getString(0) }
        return mapOf("name" to (name ?: "File"), "bytes" to bytes)
    }

    private fun read(uri: Uri): ByteArray {
        val input = files.openInputStream(uri) ?: throw IOException()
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
        files.query(uri, arrayOf(column), null, null, null)?.use {
            if (it.moveToFirst() && !it.isNull(0)) it.get() else null
        }

    private class TooBig : IOException()

    private companion object {
        /** Only one file is saved or put back at a time. */
        val saving = Any()
        const val BOTH =
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        const val SAVE = 71
        const val OPEN = 72
        const val MAX_SIZE = 50 * 1024 * 1024
    }
}
