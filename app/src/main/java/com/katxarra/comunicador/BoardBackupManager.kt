package com.katxarra.comunicador

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.InputStream
import java.io.OutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.ByteArrayOutputStream
import java.util.UUID
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

/**
 * Portable, offline backup. A ZIP contains boards.json and every PHOTO stored
 * in the app's private pictograms directory. No external URI or network is used.
 */
class BoardBackupManager(context: Context) {
    private val imageDirectory = File(context.applicationContext.filesDir, "pictograms")

    fun export(boards: List<CommunicationBoard>, output: OutputStream) {
        BoardBackupValidator.validate(boards)
        ZipOutputStream(output.buffered()).use { zip ->
            val imageEntries = linkedMapOf<String, File>()
            val json = JSONObject().put("format", FORMAT).put("version", VERSION)
            val boardArray = JSONArray()
            boards.forEach { board ->
                val buttons = JSONArray()
                board.buttons.forEach { button ->
                    var visualRef = button.visualRef
                    if (button.visualType == VisualType.PHOTO && !visualRef.isNullOrBlank()) {
                        val source = File(visualRef)
                        if (source.isFile && source.canonicalPath.startsWith(imageDirectory.canonicalPath + File.separator)) {
                            val entryName = "images/${UUID.randomUUID()}.img"
                            imageEntries[entryName] = source
                            visualRef = "backup-image:$entryName"
                        } else {
                            // Never export an unusable device-specific absolute path.
                            visualRef = null
                        }
                    }
                    buttons.put(JSONObject()
                        .put("id", button.id)
                        .put("label", button.label)
                        .put("speech", button.speech)
                        .put("icon", button.icon)
                        .put("visualType", button.visualType.name)
                        .putNullable("visualRef", visualRef)
                        .putNullable("targetBoardId", button.targetBoardId))
                }
                boardArray.put(JSONObject()
                    .put("id", board.id)
                    .put("title", board.title)
                    .putNullable("parentBoardId", board.parentBoardId)
                    .put("buttons", buttons))
            }
            json.put("boards", boardArray)
            zip.putNextEntry(ZipEntry("boards.json"))
            zip.write(json.toString().toByteArray(Charsets.UTF_8))
            zip.closeEntry()
            imageEntries.forEach { (entryName, file) ->
                zip.putNextEntry(ZipEntry(entryName))
                file.inputStream().use { it.copyTo(zip) }
                zip.closeEntry()
            }
            zip.finish()
        }
    }

    fun importBackup(input: InputStream): List<CommunicationBoard> {
        val entries = linkedMapOf<String, ByteArray>()
        ZipInputStream(input.buffered()).use { zip ->
            var total = 0L
            while (true) {
                val entry = zip.nextEntry ?: break
                require(!entry.isDirectory) { "El archivo de copia contiene una carpeta no válida" }
                require(entry.name == "boards.json" || entry.name.matches(Regex("images/[A-Za-z0-9-]+\\.img"))) {
                    "La copia contiene una ruta no permitida"
                }
                require(entry.name !in entries) { "La copia contiene archivos duplicados" }
                val buffer = ByteArrayOutputStream()
                val chunk = ByteArray(DEFAULT_BUFFER_SIZE)
                while (true) {
                    val count = zip.read(chunk)
                    if (count < 0) break
                    total += count
                    require(total <= MAX_BACKUP_BYTES) { "La copia supera el límite de 100 MB" }
                    buffer.write(chunk, 0, count)
                }
                entries[entry.name] = buffer.toByteArray()
                zip.closeEntry()
            }
        }
        val manifest = entries["boards.json"] ?: error("La copia no contiene boards.json")
        val root = JSONObject(manifest.toString(Charsets.UTF_8))
        require(root.optString("format") == FORMAT) { "El formato de copia no es válido" }
        require(root.optInt("version", -1) == VERSION) { "Versión de copia no compatible" }
        val array = root.getJSONArray("boards")
        val boards = buildList {
            for (i in 0 until array.length()) {
                val board = array.getJSONObject(i)
                val buttonsJson = board.getJSONArray("buttons")
                val buttons = buildList {
                    for (j in 0 until buttonsJson.length()) {
                        val item = buttonsJson.getJSONObject(j)
                        val visualType = VisualType.valueOf(item.getString("visualType"))
                        val visualRef = item.optNullableString("visualRef")
                        if (visualRef?.startsWith("backup-image:") == true) {
                            require(visualRef.removePrefix("backup-image:") in entries) {
                                "Falta una imagen de la copia"
                            }
                        }
                        add(CommunicationButton(
                            id = item.getString("id"),
                            label = item.getString("label"),
                            speech = item.optString("speech", item.getString("label")),
                            icon = item.optString("icon", "💬"),
                            visualType = visualType,
                            visualRef = visualRef,
                            targetBoardId = item.optNullableString("targetBoardId")
                        ))
                    }
                }
                add(CommunicationBoard(
                    id = board.getString("id"),
                    title = board.getString("title"),
                    parentBoardId = board.optNullableString("parentBoardId"),
                    buttons = buttons
                ))
            }
        }
        BoardBackupValidator.validate(boards)
        return boards.map { board ->
            board.copy(buttons = board.buttons.map { button ->
                val ref = button.visualRef
                if (ref?.startsWith("backup-image:") == true) {
                    val bytes = entries[ref.removePrefix("backup-image:")]!!
                    imageDirectory.mkdirs()
                    val destination = File(imageDirectory, "${UUID.randomUUID()}.img")
                    FileOutputStream(destination).use { it.write(bytes) }
                    button.copy(visualRef = destination.absolutePath)
                } else button
            })
        }
    }

    private companion object {
        const val FORMAT = "comunicador-board-backup"
        const val VERSION = 1
        const val MAX_BACKUP_BYTES = 100L * 1024L * 1024L
    }
}

internal object BoardBackupValidator {
    fun validate(boards: List<CommunicationBoard>) {
        require(boards.isNotEmpty()) { "La copia no contiene tableros" }
        val ids = boards.map { it.id }
        require(ids.all { it.isNotBlank() } && ids.distinct().size == ids.size) {
            "Hay identificadores de tablero vacíos o duplicados"
        }
        require("home" in ids) { "La copia no contiene el tablero Inicio" }
        val idSet = ids.toSet()
        boards.forEach { board ->
            require(board.title.isNotBlank()) { "Hay un tablero sin nombre" }
            require(board.parentBoardId == null || board.parentBoardId in idSet) {
                "Un tablero hace referencia a una categoría inexistente"
            }
            val buttonIds = board.buttons.map { it.id }
            require(buttonIds.all { it.isNotBlank() } && buttonIds.distinct().size == buttonIds.size) {
                "Hay botones con identificadores vacíos o duplicados"
            }
            board.buttons.forEach { button ->
                require(button.label.isNotBlank()) { "Hay un botón sin texto" }
                require(button.targetBoardId == null || button.targetBoardId in idSet) {
                    "Un botón apunta a un tablero inexistente"
                }
                require(button.targetBoardId != board.id) { "Un botón no puede abrir su propio tablero" }
            }
        }
        boards.forEach { board ->
            val visited = mutableSetOf<String>()
            var current = board
            while (current.parentBoardId != null) {
                require(visited.add(current.id)) { "La jerarquía de categorías contiene un ciclo" }
                current = boards.first { it.id == current.parentBoardId }
            }
        }
    }
}

private fun JSONObject.putNullable(key: String, value: String?): JSONObject =
    put(key, value ?: JSONObject.NULL)

private fun JSONObject.optNullableString(key: String): String? =
    if (isNull(key)) null else optString(key).takeIf { it.isNotBlank() }
