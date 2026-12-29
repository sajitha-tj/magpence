package me.sajitha.magpence

import java.io.BufferedInputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.UUID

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

/** How a save that was cut off ended. */
enum class Ending {
    /** All of it had been written, or the person changed the file since. */
    NOTHING_TO_DO,

    /** The file is as it was before the save. */
    UNDONE,

    /** It didn't work now, and is tried again the next time. */
    WAITS,

    /** It never will work, as the app can't get to the file any more. */
    LOST,
}

/**
 * Saves files without losing the ones that they replace. The old file and the
 * new one are kept in [folder] until the save is complete, so that it can be
 * undone even after the app was stopped halfway.
 */
class SafeSave(
    folder: File,
    private val now: () -> Long = System::currentTimeMillis,
) {
    private val root = File(folder, "saves")

    /** One save that isn't complete. */
    private class Save(val folder: File) {
        val old = File(folder, "old")
        val new = File(folder, "new")

        /** Written last, as it is what says that there is something to undo. */
        val note = File(folder, "address")
        val told = File(folder, "told")
        val address get() = note.readText()

        fun forget() {
            note.delete()
            folder.deleteRecursively()
        }
    }

    private val all: List<Save>
        get() = root.listFiles().orEmpty().sortedBy { it.name }.map(::Save)
    private val unfinished get() = all.filter { it.note.exists() }

    val isEmpty get() = all.isEmpty()

    fun isUnfinished(address: String) = unfinished.any { it.address == address }

    fun save(file: PickedFile, bytes: ByteArray) {
        // An earlier save to this file has the only good copy of it.
        for (earlier in unfinished.filter { it.address == file.address }) {
            try {
                settle(earlier, file)
            } catch (_: Exception) {
                throw CantReplace()
            }
        }
        val size = runCatching { file.size() }.getOrNull()
        val save = Save(File(root, UUID.randomUUID().toString()))
        try {
            if (!save.folder.mkdirs()) throw IOException()
            val isKept =
                runCatching { file.read().use { keep(save.old) { out -> it.copyTo(out) } } }.isSuccess
            if (!isKept) {
                save.old.delete()
                // There is something in it that would be lost.
                if (size != 0L) throw CantReplace()
            }
            keep(save.new) { it.write(bytes) }
            keep(save.note) { it.write(file.address.toByteArray()) }
        } catch (_: IOException) {
            save.forget()
            throw CantReplace()
        }
        // From here on, the file is put back if anything goes wrong.
        try {
            file.write().use { it.write(bytes) }
        } catch (e: Throwable) {
            // Running out of memory is no exception, but the file matters more.
            try {
                putBack(save, file)
            } catch (_: Throwable) {
                throw LeftBroken()
            }
            throw e
        }
        save.forget()
    }

    /**
     * Undoes the saves that were cut off. [open] gives null for a file that the
     * app can't get to any more. Each one comes with whether to say how it
     * ended, as one that is tried again and again says so only once.
     */
    fun finish(open: (String) -> PickedFile?): List<Triple<String, Ending, Boolean>> {
        // One without a note was stopped before it touched the file.
        all.filter { !it.note.exists() }.forEach { it.forget() }
        return unfinished.map { save ->
            val address = save.address
            val ending =
                try {
                    val file = open(address)
                    if (file == null) Ending.LOST else settle(save, file)
                } catch (_: SecurityException) {
                    Ending.LOST
                } catch (_: Exception) {
                    if (now() - save.note.lastModified() > MAX_AGE) Ending.LOST else Ending.WAITS
                }
            val isNews = ending != Ending.NOTHING_TO_DO && (ending == Ending.UNDONE || !save.told.exists())
            when (ending) {
                Ending.WAITS -> runCatching { save.told.createNewFile() }
                Ending.LOST -> save.forget()
                else -> {}
            }
            Triple(address, ending, isNews)
        }
    }

    /** Undoes [save] if the file is still as the app left it. */
    private fun settle(save: Save, file: PickedFile): Ending {
        val new = compare(file, save.new)
        // It can have been stopped while it put the old file back, too.
        val old = if (save.old.length() > 0) compare(file, save.old) else Match.NONE
        if (new == Match.ALL || old == Match.ALL || (new == Match.NONE && old == Match.NONE)) {
            save.forget()
            return if (old == Match.ALL) Ending.UNDONE else Ending.NOTHING_TO_DO
        }
        putBack(save, file)
        return Ending.UNDONE
    }

    private fun putBack(save: Save, file: PickedFile) {
        if (save.old.length() > 0) {
            file.write().use { out -> save.old.inputStream().use { it.copyTo(out) } }
        } else {
            // Half a file could pass for a good backup.
            file.delete()
        }
        save.forget()
    }

    private enum class Match { ALL, START, NONE }

    /** Whether [file] is [whole], or a cut-off start of it. */
    private fun compare(file: PickedFile, whole: File): Match {
        BufferedInputStream(file.read()).use { a ->
            BufferedInputStream(whole.inputStream()).use { b ->
                while (true) {
                    val next = a.read()
                    val wanted = b.read()
                    if (next < 0) return if (wanted < 0) Match.ALL else Match.START
                    if (next != wanted) return Match.NONE
                }
            }
        }
    }

    private fun keep(file: File, write: (OutputStream) -> Unit) =
        FileOutputStream(file).use {
            write(it)
            it.fd.sync()
        }

    private companion object {
        const val MAX_AGE = 30L * 24 * 60 * 60 * 1000
    }
}
