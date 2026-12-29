package me.sajitha.magpence

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream

/** The file that is there can't be read, so it couldn't be put back either. */
class CantReplace : IOException()

/** Saving failed halfway, and so did putting the old file back. */
class LeftBroken : IOException()

/** A file that the person picked, which can be in the cloud. */
interface PickedFile {
    /** What it is found by, also after the app was stopped. */
    val address: String

    /** Null when it isn't known. A new file is empty already. */
    fun size(): Long?

    fun read(): InputStream

    /** Empties the file before it is written. */
    fun write(): OutputStream

    fun delete()
}

/**
 * Saves files without losing the ones that they replace. The old file is
 * copied to [folder] until the new one is complete, so that it can be put back
 * even after the app was stopped halfway.
 */
class SafeSave(folder: File) {
    private val copy = File(folder, "replaced")
    private val note = File(folder, "replaced-address")

    /** The address of a file that was being saved when the app stopped. */
    val unfinished: String?
        get() = if (note.exists()) runCatching { note.readText() }.getOrNull() else null

    fun save(file: PickedFile, bytes: ByteArray) {
        val size = runCatching { file.size() }.getOrNull()
        forget()
        val isKept = runCatching { file.read().use { keep(copy) { out -> it.copyTo(out) } } }.isSuccess
        if (!isKept) {
            copy.delete()
            // There is something in it that would be lost.
            if (size != 0L) throw CantReplace()
        }
        try {
            // From here on, the file is put back if anything goes wrong.
            keep(note) { it.write(file.address.toByteArray()) }
        } catch (_: IOException) {
            forget()
            throw CantReplace()
        }
        try {
            file.write().use { it.write(bytes) }
        } catch (e: Throwable) {
            // Running out of memory is no exception, but the file matters more.
            putBack(file)
            throw e
        }
        forget()
    }

    /** Undoes a save that didn't finish. It can be tried again if it fails. */
    fun putBack(file: PickedFile) {
        try {
            if (copy.length() > 0) {
                file.write().use { out -> copy.inputStream().use { it.copyTo(out) } }
            } else {
                // Half a file could pass for a good backup.
                file.delete()
            }
        } catch (_: Throwable) {
            throw LeftBroken()
        }
        forget()
    }

    /** The note goes first, as it is what says that there is work to do. */
    fun forget() {
        note.delete()
        copy.delete()
    }

    private fun keep(file: File, write: (OutputStream) -> Unit) =
        FileOutputStream(file).use {
            write(it)
            it.fd.sync()
        }
}
