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
    private var now = System.currentTimeMillis()
    private val saver = SafeSave(folder) { now }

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
        SafeSave(folder) { now }.finish { a -> files.find { it.address == a } }.map { it.second to it.third }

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
    fun `leaves a file alone that is complete or was changed since`() {
        for (old in listOf("old backup", "")) {
            for (left in listOf("new backup", "something else", "new backup, longer")) {
                val file = Fake(old)
                cutOff(file)
                file.text = left
                assertEquals(listOf(Ending.NOTHING_TO_DO to false), finish(file))
                assertEquals(left, file.text)
                assertNothingLeft()
            }
        }
    }

    @Test
    fun `keeps trying for a month, and says so once`() {
        val file = Fake("old backup")
        cutOff(file)
        file.isReadable = false
        assertEquals(listOf(Ending.WAITS to true), finish(file))
        assertEquals(listOf(Ending.WAITS to false), finish(file))
        file.isReadable = true
        assertEquals(listOf(Ending.UNDONE to true), finish(file))
        assertEquals("old backup", file.text)
        assertNothingLeft()

        cutOff(file)
        file.isReadable = false
        now += 31L * 24 * 60 * 60 * 1000
        assertEquals(listOf(Ending.LOST to true), finish(file))
        assertNothingLeft()
    }

    @Test
    fun `gives up on a file that it can't get to any more`() {
        cutOff(Fake("old backup"))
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
