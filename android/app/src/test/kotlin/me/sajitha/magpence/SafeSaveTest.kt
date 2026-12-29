package me.sajitha.magpence

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.OutputStream
import java.nio.file.Files
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNull
import kotlin.test.assertTrue

class SafeSaveTest {
    private val folder: File = Files.createTempDirectory("magpence").toFile()
    private val saver = SafeSave(folder)

    /** A file that stops working after [good] letters, as often as [failures]. */
    private class Fake(
        var text: String?,
        val size: Long? = text!!.length.toLong(),
        var isReadable: Boolean = true,
        var failures: Int = 0,
        val good: Int = 4,
        override val address: String = "content://files/1",
        val problem: () -> Throwable = { IOException("full") },
    ) : PickedFile {
        override val name = "backup.json"

        override fun size() = size

        override fun read() =
            if (isReadable) ByteArrayInputStream(text!!.toByteArray()) else throw IOException()

        override fun delete() {
            if (failures-- > 0) throw problem()
            text = null
        }

        override fun write(): OutputStream {
            text = ""
            return object : ByteArrayOutputStream() {
                override fun write(b: ByteArray, off: Int, len: Int) {
                    if (failures > 0) {
                        failures--
                        text = String(b, off, good)
                        throw problem()
                    }
                    super.write(b, off, len)
                    text = toString()
                }
            }
        }
    }

    private val new = "new backup".toByteArray()

    private fun assertNothingLeft() {
        assertTrue(saver.isEmpty)
        assertEquals(emptyList(), File(folder, "saves").list()!!.toList())
    }

    @AfterTest
    fun clean() {
        folder.deleteRecursively()
    }

    @Test
    fun `saves a new file, and over an old one`() {
        for (file in listOf(
            Fake(""),
            Fake("old backup, a longer one"),
            Fake("", isReadable = false),
            Fake("old", size = null),
        )) {
            saver.save(file, new)
            assertEquals("new backup", file.text)
            assertNothingLeft()
        }
    }

    @Test
    fun `puts the old file back when saving fails`() {
        // Some places say that every file is empty.
        for (size in listOf(10L, 0L, null)) {
            val file = Fake("old backup", size, failures = 1)
            assertFailsWith<IOException> { saver.save(file, new) }
            assertEquals("old backup", file.text)
            assertNothingLeft()
        }
    }

    @Test
    fun `puts the old file back when memory runs out`() {
        val file = Fake("old backup", failures = 1, problem = { OutOfMemoryError() })
        assertFailsWith<OutOfMemoryError> { saver.save(file, new) }
        assertEquals("old backup", file.text)
    }

    @Test
    fun `leaves no half of a new file`() {
        val file = Fake("", failures = 1)
        assertFailsWith<IOException> { saver.save(file, new) }
        assertNull(file.text)
        assertNothingLeft()
    }

    @Test
    fun `does not touch a file that it can't keep`() {
        for (size in listOf(10L, null)) {
            val file = Fake("old backup", size, isReadable = false)
            assertFailsWith<CantReplace> { saver.save(file, new) }
            assertEquals("old backup", file.text)
            assertNothingLeft()
        }
    }

    /** Saves over [file] so that both the save and putting it back fail. */
    private fun cutOff(file: Fake) {
        file.failures = 2
        assertFailsWith<LeftBroken> { saver.save(file, new) }
        assertTrue(saver.isUnfinished(file.address))
    }

    /** What happens when the app starts again. */
    private fun finish(vararg files: Fake) =
        SafeSave(folder).finish { a -> files.find { it.address == a } }.map { it.second to it.third }

    @Test
    fun `undoes a save that was cut off when the app starts again`() {
        // Cut off while it was saved, while it was put back, and right away.
        for (left in listOf("new b", "old b", "")) {
            val file = Fake("old backup")
            cutOff(file)
            file.text = left
            assertEquals(listOf(Ending.UNDONE to true), finish(file))
            assertEquals("old backup", file.text)
            assertNothingLeft()
        }
        val file = Fake("")
        cutOff(file)
        file.text = "new b"
        assertEquals(listOf(Ending.UNDONE to true), finish(file))
        assertNull(file.text)
        assertNothingLeft()
    }

    @Test
    fun `leaves a file alone that is complete`() {
        for (old in listOf("old backup", "")) {
            val file = Fake(old)
            cutOff(file)
            file.text = "new backup"
            assertEquals(listOf(Ending.NOTHING_TO_DO to false), finish(file))
            assertEquals("new backup", file.text)
            assertNothingLeft()
        }
    }

    @Test
    fun `keeps the old file when it can't tell what happened, and says so once`() {
        // A mix of both, zeros after a power cut, and what a person wrote.
        for (left in listOf("new backup, a longer one", "new\u0000\u0000\u0000\u0000", "something else")) {
            val file = Fake("old backup, a longer one")
            cutOff(file)
            file.text = left
            assertEquals(listOf(Ending.KEPT to true), finish(file))
            assertEquals(listOf(Ending.KEPT to false), finish(file))
            assertEquals(left, file.text)
            val kept = saver.kept.single()
            assertEquals("backup.json", kept.name)
            assertEquals("old backup, a longer one", String(saver.read(kept.id)!!))
            saver.drop(kept.id)
            assertNull(saver.read(kept.id))
            assertNothingLeft()
        }
        val file = Fake("")
        cutOff(file)
        file.text = "something else"
        assertEquals(listOf(Ending.LOST to true), finish(file))
        assertEquals("something else", file.text)
        assertNothingLeft()
    }

    @Test
    fun `drops the kept file once the person has replaced the other one`() {
        val file = Fake("old backup")
        cutOff(file)
        file.text = "something else"
        assertEquals(listOf(Ending.KEPT to true), finish(file))
        file.failures = 1
        assertFailsWith<IOException> { saver.save(file, new) }
        assertEquals("something else", file.text)
        assertEquals("old backup", String(saver.read(saver.kept.single().id)!!))
        saver.save(file, new)
        assertEquals("new backup", file.text)
        assertNothingLeft()
    }

    @Test
    fun `undoes two cut-off saves to one file, the last one first`() {
        val file = Fake("old backup")
        cutOff(file)
        file.text = "something else"
        finish(file)
        File(folder, "saves").listFiles()!!.single().resolve("address").setLastModified(1000)
        cutOff(file)
        file.text = ""
        assertEquals(listOf(Ending.UNDONE to true, Ending.KEPT to false), finish(file))
        assertEquals("something else", file.text)
        assertEquals("old backup", String(saver.read(saver.kept.single().id)!!))
    }

    /** What 0.1.0-beta.1+14 left behind when it was stopped. */
    private fun leftBefore(old: String?) {
        old?.let { File(folder, "replaced").writeText(it) }
        File(folder, "replaced-address").writeText("content://files/1")
    }

    @Test
    fun `takes over a save that the version before was cut off in`() {
        for (left in listOf("", "old b")) {
            leftBefore("old backup")
            assertTrue(!saver.isEmpty)
            val file = Fake(left)
            assertEquals(listOf(Ending.UNDONE to true), finish(file))
            assertEquals("old backup", file.text)
            assertNothingLeft()
        }
        // It didn't keep what it was saving, so this can't be told apart.
        leftBefore("old backup")
        val file = Fake("new b")
        assertEquals(listOf(Ending.KEPT to true), finish(file))
        assertEquals("new b", file.text)
        assertEquals("old backup", String(saver.read(saver.kept.single().id)!!))
        saver.drop(saver.kept.single().id)

        leftBefore(null)
        val empty = Fake("")
        assertEquals(listOf(Ending.UNDONE to true), finish(empty))
        assertNull(empty.text)
        leftBefore("")
        assertEquals(listOf(Ending.LOST to true), finish(Fake("new b")))
        assertNothingLeft()
    }

    @Test
    fun `keeps trying, and says so once`() {
        val file = Fake("old backup")
        cutOff(file)
        file.isReadable = false
        assertEquals(listOf(Ending.WAITS to true), finish(file))
        assertEquals(listOf(Ending.WAITS to false), finish(file))
        file.isReadable = true
        assertEquals(listOf(Ending.UNDONE to true), finish(file))
        assertEquals("old backup", file.text)
        assertNothingLeft()

        // However long it takes.
        cutOff(file)
        file.isReadable = false
        File(folder, "saves").listFiles()!!.single().resolve("address").setLastModified(1000)
        assertEquals(listOf(Ending.WAITS to true), finish(file))
        assertEquals("old backup", String(saver.read(saver.kept.single().id)!!))
    }

    @Test
    fun `keeps the old file of one that it can't get to any more`() {
        cutOff(Fake("old backup"))
        assertEquals(listOf(Ending.KEPT to true), finish())
        saver.drop(saver.kept.single().id)
        cutOff(Fake(""))
        assertEquals(listOf(Ending.LOST to true), finish())
        assertNothingLeft()
    }

    @Test
    fun `keeps the old file while others are saved`() {
        val file = Fake("old backup")
        cutOff(file)
        val another = Fake("", address = "content://files/2")
        saver.save(another, new)
        assertEquals("new backup", another.text)
        assertEquals(listOf(Ending.UNDONE to true), finish(file))
        assertEquals("old backup", file.text)
    }

    @Test
    fun `puts the old file back before it is saved again`() {
        val file = Fake("old backup")
        cutOff(file)
        file.failures = 1
        // The one failure is for putting it back, so nothing is saved over it.
        assertFailsWith<CantReplace> { saver.save(file, new) }
        file.failures = 0
        saver.save(file, new)
        assertEquals("new backup", file.text)
        assertNothingLeft()
    }

    @Test
    fun `forgets a save that never touched the file`() {
        File(folder, "saves/half").mkdirs()
        File(folder, "saves/half/old").writeText("old")
        assertEquals(emptyList(), finish())
        assertNothingLeft()
    }
}
