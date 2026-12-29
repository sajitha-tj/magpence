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

    /** What the person calls it, or null when it isn't known. */
    val name: String?

    /** Null when it isn't known. A new file is empty already. */
    fun size(): Long?

    fun read(): InputStream

    /** Empties the file before it is written. */
    fun write(): OutputStream

    fun delete()
}

/** How a save that was cut off ended. */
enum class Ending {
    /** All of it had been written. */
    NOTHING_TO_DO,

    /** The file is as it was before the save. */
    UNDONE,

    /** It didn't work now, and is tried again the next time. */
    WAITS,

    /**
     * The app can't tell whether the file is damaged or was changed since, or
     * can't get to it any more. The old file is kept for the person.
     */
    KEPT,

    /** The same, for a file that was new, so there is no old one to keep. */
    LOST,
}

/** The old file of a save that was cut off, which the person can still get. */
data class KeptFile(val id: String, val name: String?, val savedAt: Long)

/**
 * Saves files without losing the ones that they replace. The old file and the
 * new one are kept in [folder] until the save is complete, so that it can be
 * undone even after the app was stopped halfway. The old file is only dropped
 * when it is back, was replaced as the person asked, or they drop it.
 */
class SafeSave(folder: File) {
    private val root = File(folder, "saves")

    /** Where 0.1.0-beta.1+14 kept the one old file, and its address. */
    private val before = File(folder, "replaced")
    private val beforeNote = File(folder, "replaced-address")

    /** One save that isn't complete. */
    private class Save(val folder: File) {
        val old = File(folder, "old")
        val new = File(folder, "new")

        /** Written last, as it is what says that there is something to undo. */
        val note = File(folder, "address")
        val name = File(folder, "name")
        val told = File(folder, "told")
        val address get() = note.readText()
        val hasOld get() = old.length() > 0

        fun forget() {
            note.delete()
            folder.deleteRecursively()
        }
    }

    private val all: List<Save>
        get() = root.listFiles().orEmpty().sortedBy { it.name }.map(::Save)

    /** The last one first, as it has to be undone before those under it. */
    private val unfinished
        get() = all.filter { it.note.exists() }.sortedByDescending { it.note.lastModified() }

    val isEmpty get() = all.isEmpty() && !beforeNote.exists()

    /** The old files that aren't back in their place. */
    val kept
        get() =
            unfinished.filter { it.hasOld }.map {
                KeptFile(
                    it.folder.name,
                    if (it.name.exists()) it.name.readText() else null,
                    it.note.lastModified(),
                )
            }

    /** The old file [id], or null when it isn't kept any more. */
    fun read(id: String): ByteArray? = find(id)?.old?.readBytes()

    fun drop(id: String) {
        find(id)?.forget()
    }

    private fun find(id: String) = unfinished.find { it.folder.name == id }

    fun isUnfinished(address: String) = unfinished.any { it.address == address }

    fun save(file: PickedFile, bytes: ByteArray) {
        // An earlier save to this file has the only good copy of it.
        val earlierOnes = unfinished.filter { it.address == file.address }
        for (earlier in earlierOnes) {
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
            runCatching { file.name }.getOrNull()?.let { name ->
                keep(save.name) { it.write(name.toByteArray()) }
            }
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
        // The person has replaced the file that these were about.
        earlierOnes.forEach { it.forget() }
    }

    /** Takes over a save that the version before this one left behind. */
    private fun takeOver() {
        if (!beforeNote.exists()) return
        val save = Save(File(root, "before"))
        val time = beforeNote.lastModified()
        save.folder.mkdirs()
        if (before.exists() && !before.renameTo(save.old)) throw IOException()
        keep(save.note) { it.write(beforeNote.readBytes()) }
        save.note.setLastModified(time)
        beforeNote.delete()
    }

    /**
     * Undoes the saves that were cut off. [open] gives null for a file that the
     * app can't get to any more. Each one comes with whether to say how it
     * ended, as one that is tried again and again says so only once.
     */
    fun finish(open: (String) -> PickedFile?): List<Triple<String, Ending, Boolean>> {
        // Without this, a stop halfway would forget the old file below.
        try {
            takeOver()
        } catch (_: IOException) {
            return emptyList()
        }
        // One without a note was stopped before it touched the file.
        all.filter { !it.note.exists() }.forEach { it.forget() }
        return unfinished.map { save ->
            val address = save.address
            val ending =
                try {
                    val file = open(address)
                    if (file == null) unclear(save) else settle(save, file)
                } catch (_: SecurityException) {
                    unclear(save)
                } catch (_: Exception) {
                    Ending.WAITS
                }
            val isNews = ending != Ending.NOTHING_TO_DO && (ending == Ending.UNDONE || !save.told.exists())
            when (ending) {
                Ending.WAITS, Ending.KEPT -> runCatching { save.told.createNewFile() }
                Ending.LOST -> save.forget()
                else -> {}
            }
            Triple(address, ending, isNews)
        }
    }

    private fun unclear(save: Save) = if (save.hasOld) Ending.KEPT else Ending.LOST

    /** Undoes [save] if the file is still as the app left it. */
    private fun settle(save: Save, file: PickedFile): Ending {
        // The version before this one didn't keep the new file.
        val new = compare(file, save.new)
        // It can have been stopped while it put the old file back, too.
        val old = compare(file, save.old)
        if (new == Match.ALL || (save.hasOld && old == Match.ALL)) {
            save.forget()
            return if (new == Match.ALL) Ending.NOTHING_TO_DO else Ending.UNDONE
        }
        if (new == Match.NONE && old == Match.NONE) return unclear(save)
        putBack(save, file)
        return Ending.UNDONE
    }

    private fun putBack(save: Save, file: PickedFile) {
        if (save.hasOld) {
            file.write().use { out -> save.old.inputStream().use { it.copyTo(out) } }
        } else {
            // Half a file could pass for a good backup.
            file.delete()
        }
        save.forget()
    }

    private enum class Match { ALL, START, NONE }

    /**
     * Whether [file] is [whole], or a cut-off start of it. An empty file is
     * the start of any, also of one that isn't there.
     */
    private fun compare(file: PickedFile, whole: File): Match {
        BufferedInputStream(file.read()).use { a ->
            if (!whole.exists()) return if (a.read() < 0) Match.START else Match.NONE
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
}
