package com.katxarra.comunicador

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class CategoryOperationsTest {
    @Test
    fun createAddsBoardAndMatchingParentShortcut() {
        val updated = CategoryOperations.create(DefaultBoards.all, "home", "Rutinas")
        val category = updated.single { it.title == "Rutinas" }

        assertEquals("home", category.parentBoardId)
        val shortcut = updated.first { it.id == "home" }.buttons.single { it.targetBoardId == category.id }
        assertEquals("Rutinas", shortcut.label)
        assertEquals("Rutinas", shortcut.speech)
    }

    @Test
    fun createSupportsNestedCategories() {
        val updated = CategoryOperations.create(DefaultBoards.all, "food", "Postres")
        val category = updated.single { it.title == "Postres" }
        assertEquals("food", category.parentBoardId)
        assertTrue(updated.single { it.id == "food" }.buttons.any { it.targetBoardId == category.id })
    }

    @Test
    fun createRejectsBlankNamesAndMissingParents() {
        assertTrue(runCatching { CategoryOperations.create(DefaultBoards.all, "home", "  ") }.isFailure)
        assertTrue(runCatching { CategoryOperations.create(DefaultBoards.all, "missing", "Nueva") }.isFailure)
    }

    @Test
    fun renameRejectsHomeAndBlankNames() {
        assertTrue(runCatching { CategoryOperations.rename(DefaultBoards.all, "home", "Otro") }.isFailure)
        assertTrue(runCatching { CategoryOperations.rename(DefaultBoards.all, "food", "  ") }.isFailure)
    }

    @Test
    fun renameUpdatesBoardAndEveryShortcut() {
        val updated = CategoryOperations.rename(DefaultBoards.all, "food", "Alimentos")
        assertEquals("Alimentos", updated.single { it.id == "food" }.title)
        val shortcuts = updated.flatMap { it.buttons }.filter { it.targetBoardId == "food" }
        assertTrue(shortcuts.isNotEmpty())
        assertTrue(shortcuts.all { it.label == "Alimentos" && it.speech == "Alimentos" })
    }

    @Test
    fun deleteRejectsHomeAndUnknownCategories() {
        assertTrue(runCatching { CategoryOperations.deleteTree(DefaultBoards.all, "home") }.isFailure)
        assertTrue(runCatching { CategoryOperations.deleteTree(DefaultBoards.all, "missing") }.isFailure)
    }

    @Test
    fun deleteRemovesNestedBoardsAndAllShortcutsWithoutDeletingParent() {
        val withExtraShortcut = DefaultBoards.all.map { board ->
            if (board.id == "home") board.copy(
                buttons = board.buttons + CommunicationButton(
                    id = "extra-food-link", label = "Comida extra", targetBoardId = "food"
                )
            ) else board
        }
        val updated = CategoryOperations.deleteTree(withExtraShortcut, "food")
        val ids = updated.map { it.id }.toSet()

        assertTrue("Home must remain", "home" in ids)
        assertFalse("Food category must be deleted", "food" in ids)
        assertFalse("Nested fruit category must be deleted", "fruit" in ids)
        assertFalse("Nested drinks category must be deleted", "drinks" in ids)
        assertTrue(updated.flatMap { it.buttons }.none { it.targetBoardId in setOf("food", "fruit", "drinks") })
    }
}
