package com.katxarra.comunicador

import java.util.UUID
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

internal object CategoryOperations {
    fun create(boards: List<CommunicationBoard>, parentId: String, rawTitle: String): List<CommunicationBoard> {
        val title = rawTitle.trim()
        require(title.isNotEmpty()) { "El nombre de la categoría no puede estar vacío." }
        require(boards.any { it.id == parentId }) { "No existe el tablero padre." }
        val id = "category-${UUID.randomUUID()}"
        val category = CommunicationBoard(id = id, title = title, parentBoardId = parentId, buttons = emptyList())
        val shortcut = CommunicationButton(
            id = "category-link-${UUID.randomUUID()}",
            label = title,
            speech = title,
            icon = "📁",
            targetBoardId = id
        )
        return boards.map { if (it.id == parentId) it.copy(buttons = it.buttons + shortcut) else it } + category
    }

    fun rename(boards: List<CommunicationBoard>, categoryId: String, rawTitle: String): List<CommunicationBoard> {
        val title = rawTitle.trim()
        require(title.isNotEmpty()) { "El nombre de la categoría no puede estar vacío." }
        require(categoryId != "home") { "El tablero de inicio no se puede renombrar como categoría." }
        require(boards.any { it.id == categoryId }) { "La categoría ya no existe." }
        return boards.map { board ->
            when {
                board.id == categoryId -> board.copy(title = title)
                else -> board.copy(buttons = board.buttons.map { button ->
                    if (button.targetBoardId == categoryId) button.copy(label = title, speech = title) else button
                })
            }
        }
    }

    fun deleteTree(boards: List<CommunicationBoard>, categoryId: String): List<CommunicationBoard> {
        require(categoryId != "home") { "No se puede eliminar el tablero de inicio." }
        require(boards.any { it.id == categoryId }) { "La categoría ya no existe." }
        val descendants = mutableSetOf(categoryId)
        var changed: Boolean
        do {
            changed = false
            boards.forEach { board ->
                if (board.parentBoardId != null && board.parentBoardId in descendants && descendants.add(board.id)) changed = true
            }
        } while (changed)
        return boards.filterNot { it.id in descendants }.map { board ->
            board.copy(buttons = board.buttons.filterNot { it.targetBoardId != null && it.targetBoardId in descendants })
        }
    }
}

@Composable
fun CategoryManager(
    boards: List<CommunicationBoard>,
    parentBoardId: String,
    onBoardsChanged: (List<CommunicationBoard>) -> Unit,
    onOpenCategory: (String) -> Unit
) {
    var showCreate by remember { mutableStateOf(false) }
    var renaming by remember { mutableStateOf<CommunicationBoard?>(null) }
    var deleting by remember { mutableStateOf<CommunicationBoard?>(null) }
    var operationError by remember { mutableStateOf<String?>(null) }

    val children = boards.filter { it.parentBoardId == parentBoardId }.sortedBy { it.title.lowercase() }
    val linkedIds = boards.firstOrNull { it.id == parentBoardId }?.buttons
        ?.mapNotNull { it.targetBoardId }?.toSet().orEmpty()

    Column(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text("Categorías", style = MaterialTheme.typography.titleMedium)
        Text(
            "Organiza carpetas y subcategorías. Los cambios se guardan en este dispositivo.",
            style = MaterialTheme.typography.bodySmall
        )
        children.forEach { category ->
            Card(modifier = Modifier.fillMaxWidth()) {
                Row(
                    modifier = Modifier.fillMaxWidth().padding(10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text("📁 ${category.title}", style = MaterialTheme.typography.titleSmall)
                        Text(
                            "${category.buttons.count { it.targetBoardId == null }} elementos · " +
                                if (category.id in linkedIds) "Acceso directo activo" else "Sin acceso directo en este tablero",
                            style = MaterialTheme.typography.bodySmall
                        )
                    }
                    TextButton(onClick = { onOpenCategory(category.id) }) { Text("Abrir") }
                    TextButton(onClick = { renaming = category }) { Text("Renombrar") }
                    TextButton(onClick = { deleting = category }) { Text("Borrar") }
                }
            }
        }
        if (children.isEmpty()) {
            Text("Todavía no hay subcategorías.")
        }
        Button(onClick = { showCreate = true }, modifier = Modifier.fillMaxWidth()) {
            Text("➕ Crear categoría")
        }
        operationError?.let { Text(it, color = MaterialTheme.colorScheme.error) }
    }

    if (showCreate) {
        CategoryNameDialog(
            title = "Nueva categoría",
            initialValue = "",
            onDismiss = { showCreate = false },
            onConfirm = { name ->
                runCatching { CategoryOperations.create(boards, parentBoardId, name) }
                    .onSuccess(onBoardsChanged)
                    .onFailure { operationError = it.message ?: "No se pudo crear la categoría." }
                showCreate = false
            }
        )
    }

    renaming?.let { category ->
        CategoryNameDialog(
            title = "Renombrar categoría",
            initialValue = category.title,
            onDismiss = { renaming = null },
            onConfirm = { name ->
                runCatching { CategoryOperations.rename(boards, category.id, name) }
                    .onSuccess(onBoardsChanged)
                    .onFailure { operationError = it.message ?: "No se pudo renombrar." }
                renaming = null
            }
        )
    }

    deleting?.let { category ->
        val descendantsCount = remember(boards, category.id) {
            boards.size - CategoryOperations.deleteTree(boards, category.id).size
        }
        AlertDialog(
            onDismissRequest = { deleting = null },
            title = { Text("Eliminar categoría") },
            text = {
                Text(
                    "Se eliminará «${category.title}», sus subcategorías (${(descendantsCount - 1).coerceAtLeast(0)}) " +
                        "y todos los accesos directos que apunten a ellas. Esta acción no se puede deshacer."
                )
            },
            confirmButton = {
                Button(onClick = {
                    runCatching { CategoryOperations.deleteTree(boards, category.id) }
                        .onSuccess(onBoardsChanged)
                        .onFailure { operationError = it.message ?: "No se pudo eliminar." }
                    deleting = null
                }) { Text("Eliminar todo") }
            },
            dismissButton = { TextButton(onClick = { deleting = null }) { Text("Cancelar") } }
        )
    }
}

@Composable
private fun CategoryNameDialog(
    title: String,
    initialValue: String,
    onDismiss: () -> Unit,
    onConfirm: (String) -> Unit
) {
    var name by remember(title, initialValue) { mutableStateOf(initialValue) }
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(title) },
        text = {
            OutlinedTextField(
                value = name,
                onValueChange = { name = it },
                label = { Text("Nombre") },
                singleLine = true
            )
        },
        confirmButton = {
            Button(onClick = { onConfirm(name) }, enabled = name.isNotBlank()) { Text("Guardar") }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text("Cancelar") } }
    )
}
