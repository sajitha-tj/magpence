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

class SafeSaveTest {
    private val folder: File = Files.createTempDirectory("magpence").toFile()
    private val saver = SafeSave(folder)

    /** A file that stops working after [good] letters, as often as [failures]. */
    private class Fake(
        var text: String?,
        val size: Long? = text!!.length.toLong(),
        val isReadable: Boolean = true,
        var failures: Int = 0,
        val good: Int = 4,
        val problem: () -> Throwable = { IOException("full") },
    ) : PickedFile {
        override val address = "content://files/1"

        override fun size() = size

        override fun read() =
            if (isReadable) ByteArrayInputStream(text!!.toByteArray()) else throw IOException()

        override fun delete() {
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
        assertNull(saver.unfinished)
        assertEquals(emptyList(), folder.list()!!.toList())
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

    @Test
    fun `can put it back later, also after the app was stopped`() {
        val file = Fake("old backup", failures = 2)
        assertFailsWith<LeftBroken> { saver.save(file, new) }
        assertEquals("old ", file.text)
        // As after the app starts again.
        val later = SafeSave(folder)
        assertEquals(file.address, later.unfinished)
        later.putBack(file)
        assertEquals("old backup", file.text)
        assertNothingLeft()
    }
}
