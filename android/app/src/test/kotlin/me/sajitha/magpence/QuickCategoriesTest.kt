package me.sajitha.magpence

import kotlin.test.Test
import kotlin.test.assertEquals

class QuickCategoriesTest {
    private val names = listOf(25f, 52f, 50f, 49f)

    private fun at(width: Int, names: List<Float> = this.names) = quickCategories(width, names, 27f)

    @Test
    fun `a narrower widget drops the last categories and keeps More`() {
        assertEquals(4, at(368))
        assertEquals(4, at(310))
        assertEquals(3, at(276))
        assertEquals(2, at(208))
        assertEquals(1, at(140))
        assertEquals(0, at(66))
        assertEquals(0, at(0))
    }

    @Test
    fun `a long name takes more room, but only so much`() {
        assertEquals(3, at(368, listOf(25f, 80f, 50f, 49f)))
        assertEquals(1, at(208, listOf(200f, 25f, 25f, 25f)))
    }

    @Test
    fun `there can be fewer than four categories`() {
        assertEquals(1, at(368, listOf(25f)))
        assertEquals(0, at(368, emptyList()))
    }
}
