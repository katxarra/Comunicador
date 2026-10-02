package com.katxarra.comunicador

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

class BoardStore(context: Context) {
    private val prefs = context.getSharedPreferences("comunicador_boards", Context.MODE_PRIVATE)
    private val key = "boards"

    fun load(): List<CommunicationBoard> {
        val raw = prefs.getString(key, null) ?: return DefaultBoards.all
        return runCatching {
            val array = JSONArray(raw)
            buildList {
                for (i in 0 until array.length()) {
                    val board = array.getJSONObject(i)
                    val items = board.getJSONArray("buttons")
                    val buttons = buildList {
                        for (j in 0 until items.length()) {
                            val item = items.getJSONObject(j)
                            add(CommunicationButton(
                                id = item.getString("id"),
                                label = item.getString("label"),
                                speech = item.optString("speech", item.getString("label")),
                                icon = item.optString("icon", "💬"),
                                visualType = runCatching { VisualType.valueOf(item.optString("visualType", "EMOJI")) }.getOrDefault(VisualType.EMOJI),
                                visualRef = item.optString("visualRef").ifBlank { null },
                                targetBoardId = item.optString("targetBoardId").ifBlank { null }
                            ))
                        }
                    }
                    add(CommunicationBoard(
                        id = board.getString("id"),
                        title = board.getString("title"),
                        parentBoardId = board.optString("parentBoardId").ifBlank { null },
                        buttons = buttons
                    ))
                }
            }
        }.getOrElse { DefaultBoards.all }
    }

    fun save(boards: List<CommunicationBoard>) {
        val array = JSONArray()
        boards.forEach { board ->
            val buttons = JSONArray()
            board.buttons.forEach { button ->
                buttons.put(JSONObject()
                    .put("id", button.id)
                    .put("label", button.label)
                    .put("speech", button.speech)
                    .put("icon", button.icon)
                    .put("visualType", button.visualType.name)
                    .put("visualRef", button.visualRef ?: "")
                    .put("targetBoardId", button.targetBoardId ?: ""))
            }
            array.put(JSONObject()
                .put("id", board.id)
                .put("title", board.title)
                .put("parentBoardId", board.parentBoardId ?: "")
                .put("buttons", buttons))
        }
        prefs.edit().putString(key, array.toString()).apply()
    }

    /** Restaura los tableros originales de fábrica descartando los cambios guardados. */
    fun reset() {
        prefs.edit().remove(key).apply()
    }
}
