package me.sajitha.magpence

import java.io.IOException

/** The file that is there can't be read, so it can't be put back either. */
class CantReplace : IOException()

/** Saving failed halfway, and so did putting the old file back. */
class LeftBroken : IOException()

/**
 * Saves [bytes] without losing the file that was there before.
 *
 * Android has made an empty file already when the name is new, and [size] is
 * null when it doesn't say how big the file is.
 */
fun saveSafely(
    bytes: ByteArray,
    size: () -> Long?,
    read: () -> ByteArray,
    write: (ByteArray) -> Unit,
    delete: () -> Unit,
) {
    val length = runCatching(size).getOrNull()
    val old = runCatching(read).getOrNull() ?: if (length == 0L) ByteArray(0) else null
    if (old == null && length != null) throw CantReplace()
    try {
        write(bytes)
    } catch (e: Exception) {
        when {
            // Not known to be new, so it is left alone.
            old == null -> throw LeftBroken()
            // Half a file could pass for a good backup.
            old.isEmpty() -> runCatching(delete)
            else -> if (runCatching { write(old) }.isFailure) throw LeftBroken()
        }
        throw e
    }
}
