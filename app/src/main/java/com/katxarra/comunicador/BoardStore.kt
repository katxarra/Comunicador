package com.katxarra.comunicador

import android.content.Context
import androidx.room.withTransaction
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject

/**
 * Room-backed board storage.
 *
 * On the first read, existing SharedPreferences JSON is imported into Room in
 * one transaction. The legacy value is deliberately retained as a recovery
 * copy; it is never removed as part of migration.
 */
class BoardStore(context: Context) {
    private val database = BoardDatabase.getInstance(context)
    private val dao = database.boardDao()
    private val prefs = context.applicationContext.getSharedPreferences(
        "comunicador_boards",
        Context.MODE_PRIVATE
    )
    private val key = "boards"

    suspend fun load(): List<CommunicationBoard> = withContext(Dispatchers.IO) {
        database.withTransaction {
            val stored = dao.getBoardsWithButtons()
            if (stored.isNotEmpty()) {
                stored.toCommunicationBoards()
            } else {
                val initial = readLegacyBoards() ?: DefaultBoards.all
                writeBoardsInCurrentTransaction(initial)
                dao.getBoardsWithButtons().toCommunicationBoards()
            }
        }
    }

    suspend fun save(boards: List<CommunicationBoard>) = withContext(Dispatchers.IO) {
        database.withTransaction {
            writeBoardsInCurrentTransaction(boards)
        }
    }

    /** Restores factory boards in Room. The legacy JSON recovery copy is retained. */
    suspend fun reset() = withContext(Dispatchers.IO) {
        database.withTransaction {
            writeBoardsInCurrentTransaction(DefaultBoards.all)
        }
    }

    private suspend fun writeBoardsInCurrentTransaction(
        boards: List<CommunicationBoard>
    ) {
        dao.deleteButtons()
        dao.deleteBoards()

        dao.insertBoards(boards.mapIndexed { index, board ->
            BoardEntity(
                id = board.id,
                title = board.title,
                parentBoardId = board.parentBoardId,
                position = index
            )
        })

        val buttonRows = boards.flatMap { board ->
            board.buttons.mapIndexed { index, button ->
                ButtonEntity(
                    boardId = board.id,
                    id = button.id,
                    label = button.label,
                    speech = button.speech,
                    icon = button.icon,
                    visualType = button.visualType.name,
                    visualRef = button.visualRef,
                    targetBoardId = button.targetBoardId,
                    position = index
                )
            }
        }
        if (buttonRows.isNotEmpty()) dao.insertButtons(buttonRows)
    }

    private fun readLegacyBoards(): List<CommunicationBoard>? {
        val raw = prefs.getString(key, null) ?: return null
        return runCatching {
            val array = JSONArray(raw)
            buildList {
                for (i in 0 until array.length()) {
                    val board = array.getJSONObject(i)
                    val items = board.getJSONArray("buttons")
                    val buttons = buildList {
                        for (j in 0 until items.length()) {
                            val item = items.getJSONObject(j)
                            val label = item.getString("label")
                            add(
                                CommunicationButton(
                                    id = item.getString("id"),
                                    label = label,
                                    speech = item.optString("speech", label),
                                    icon = item.optString("icon", "💬"),
                                    visualType = runCatching {
                                        VisualType.valueOf(item.optString("visualType", "EMOJI"))
                                    }.getOrDefault(VisualType.EMOJI),
                                    visualRef = item.optString("visualRef").ifBlank { null },
                                    targetBoardId = item.optString("targetBoardId").ifBlank { null }
                                )
                            )
                        }
                    }
                    add(
                        CommunicationBoard(
                            id = board.getString("id"),
                            title = board.getString("title"),
                            parentBoardId = board.optString("parentBoardId").ifBlank { null },
                            buttons = buttons
                        )
                    )
                }
            }
        }.getOrNull()
    }

    private fun List<BoardWithButtons>.toCommunicationBoards(): List<CommunicationBoard> =
        sortedBy { it.board.position }.map { stored ->
            CommunicationBoard(
                id = stored.board.id,
                title = stored.board.title,
                parentBoardId = stored.board.parentBoardId,
                buttons = stored.buttons.sortedBy { it.position }.map { button ->
                    CommunicationButton(
                        id = button.id,
                        label = button.label,
                        speech = button.speech,
                        icon = button.icon,
                        visualType = runCatching {
                            VisualType.valueOf(button.visualType)
                        }.getOrDefault(VisualType.EMOJI),
                        visualRef = button.visualRef,
                        targetBoardId = button.targetBoardId
                    )
                }
            )
        }
}
