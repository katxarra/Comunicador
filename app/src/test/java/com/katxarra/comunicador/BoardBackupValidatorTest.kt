package com.katxarra.comunicador

import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class BoardBackupValidatorTest {
    @Test
    fun acceptsNestedBoardsAndCrossBoardShortcuts() {
        BoardBackupValidator.validate(listOf(
            CommunicationBoard("home", "Inicio", buttons = listOf(
                CommunicationButton("food", "Comida", targetBoardId = "food")
            )),
            CommunicationBoard("food", "Comida", parentBoardId = "home", buttons = listOf(
                CommunicationButton("fruit", "Fruta", targetBoardId = "fruit")
            )),
            CommunicationBoard("fruit", "Fruta", parentBoardId = "food", buttons = emptyList())
        ))
    }

    @Test
    fun rejectsMissingHomeAndDuplicateIds() {
        assertThrows(IllegalArgumentException::class.java) {
            BoardBackupValidator.validate(listOf(CommunicationBoard("other", "Otro", buttons = emptyList())))
        }
        assertThrows(IllegalArgumentException::class.java) {
            BoardBackupValidator.validate(listOf(
                CommunicationBoard("home", "Inicio", buttons = emptyList()),
                CommunicationBoard("home", "Duplicado", buttons = emptyList())
            ))
        }
    }

    @Test
    fun rejectsDanglingReferencesAndSelfLinks() {
        assertThrows(IllegalArgumentException::class.java) {
            BoardBackupValidator.validate(listOf(
                CommunicationBoard("home", "Inicio", buttons = listOf(
                    CommunicationButton("bad", "Mal", targetBoardId = "missing")
                ))
            ))
        }
        assertThrows(IllegalArgumentException::class.java) {
            BoardBackupValidator.validate(listOf(
                CommunicationBoard("home", "Inicio", buttons = listOf(
                    CommunicationButton("self", "Inicio", targetBoardId = "home")
                ))
            ))
        }
    }

    @Test
    fun rejectsParentCycles() {
        val error = assertThrows(IllegalArgumentException::class.java) {
            BoardBackupValidator.validate(listOf(
                CommunicationBoard("home", "Inicio", parentBoardId = "child", buttons = emptyList()),
                CommunicationBoard("child", "Hijo", parentBoardId = "home", buttons = emptyList())
            ))
        }
        assertTrue(error.message!!.contains("ciclo"))
    }

    @Test
    fun rejectsBlankTitlesAndDuplicateButtonIds() {
        assertThrows(IllegalArgumentException::class.java) {
            BoardBackupValidator.validate(listOf(CommunicationBoard("home", " ", buttons = emptyList())))
        }
        assertThrows(IllegalArgumentException::class.java) {
            BoardBackupValidator.validate(listOf(
                CommunicationBoard("home", "Inicio", buttons = listOf(
                    CommunicationButton("same", "Uno"),
                    CommunicationButton("same", "Dos")
                ))
            ))
        }
    }
}
