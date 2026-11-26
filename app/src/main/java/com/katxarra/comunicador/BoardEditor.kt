package com.katxarra.comunicador

import android.content.Intent
import java.util.UUID
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

@Composable
fun BoardEditor(board: CommunicationBoard, onBoardChanged: (CommunicationBoard) -> Unit, language: String = "es") {
    fun tr(es: String, en: String, pt: String): String =
        when (language) { "en" -> en; "pt" -> pt; else -> es }
    var editingButton by remember { mutableStateOf<CommunicationButton?>(null) }
    var pendingDelete by remember { mutableStateOf<CommunicationButton?>(null) }

    Column(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text(tr("Modo edición", "Edit mode", "Modo de edição"), style = MaterialTheme.typography.titleMedium)
        Text(tr("Cada botón debe tener un apoyo visual: pictograma, foto o emoji provisional.", "Each button should have a visual aid: pictogram, photo or temporary emoji.", "Cada botão deve ter um apoio visual: pictograma, fotografia ou emoji provisório."))

        board.buttons.forEachIndexed { index, button ->
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                verticalAlignment = androidx.compose.ui.Alignment.CenterVertically
            ) {
                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(2.dp)
                ) {
                    Text(button.icon + " " + button.label)
                    Text(
                        if (button.targetBoardId != null) {
                            tr("Abre la categoría: ${button.targetBoardId}", "Opens category: ${button.targetBoardId}", "Abre a categoria: ${button.targetBoardId}")
                        } else button.speech,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
                OutlinedButton(
                    onClick = { moveButton(board, index, index - 1, onBoardChanged) },
                    enabled = index > 0,
                    contentPadding = PaddingValues(horizontal = 10.dp, vertical = 8.dp)
                ) { Text("↑") }
                OutlinedButton(
                    onClick = { moveButton(board, index, index + 1, onBoardChanged) },
                    enabled = index < board.buttons.lastIndex,
                    contentPadding = PaddingValues(horizontal = 10.dp, vertical = 8.dp)
                ) { Text("↓") }
                Button(onClick = { editingButton = button }) { Text(tr("Editar", "Edit", "Editar")) }
                OutlinedButton(onClick = { pendingDelete = button }) { Text(tr("Eliminar", "Delete", "Apagar")) }
            }
            HorizontalDivider()
        }

        Button(
            onClick = {
                editingButton = CommunicationButton(
                    id = "button-${UUID.randomUUID()}",
                    label = tr("Nuevo", "New", "Novo"),
                    speech = tr("nuevo", "new", "novo"),
                    icon = "💬"
                )
            },
            modifier = Modifier.fillMaxWidth()
        ) {
            Text(tr("➕ Añadir botón", "➕ Add button", "➕ Adicionar botão"))
        }
    }

    editingButton?.let { button ->
        EditButtonDialog(
            button = button,
            language = language,
            onDismiss = { editingButton = null },
            onSave = { edited ->
                val exists = board.buttons.any { it.id == edited.id }
                onBoardChanged(
                    if (exists) {
                        board.copy(buttons = board.buttons.map {
                            if (it.id == edited.id) edited else it
                        })
                    } else {
                        board.copy(buttons = board.buttons + edited)
                    }
                )
                editingButton = null
            }
        )
    }

    pendingDelete?.let { button ->
        AlertDialog(
            onDismissRequest = { pendingDelete = null },
            title = { Text(tr("Eliminar botón", "Delete button", "Apagar botão")) },
            text = {
                Text(
                    if (button.targetBoardId != null) {
                        tr(
                            "¿Quieres quitar «${button.label}» de este tablero? El contenido de la categoría no se eliminará.",
                            "Remove «${button.label}» from this board? The category contents will not be deleted.",
                            "Queres remover «${button.label}» deste quadro? O conteúdo da categoria não será eliminado."
                        )
                    } else {
                        tr(
                            "¿Quieres eliminar «${button.label}» de este tablero? Esta acción no se puede deshacer.",
                            "Delete «${button.label}» from this board? This action cannot be undone.",
                            "Queres eliminar «${button.label}» deste quadro? Esta ação não pode ser anulada."
                        )
                    }
                )
            },
            confirmButton = {
                Button(onClick = {
                    onBoardChanged(board.copy(buttons = board.buttons.filterNot { it.id == button.id }))
                    pendingDelete = null
                }) { Text(tr("Eliminar", "Delete", "Apagar")) }
            },
            dismissButton = {
                TextButton(onClick = { pendingDelete = null }) { Text(tr("Cancelar", "Cancel", "Cancelar")) }
            }
        )
    }
}

private fun moveButton(
    board: CommunicationBoard,
    from: Int,
    to: Int,
    onBoardChanged: (CommunicationBoard) -> Unit
) {
    if (from !in board.buttons.indices || to !in board.buttons.indices) return
    val reordered = board.buttons.toMutableList()
    val moved = reordered.removeAt(from)
    reordered.add(to, moved)
    onBoardChanged(board.copy(buttons = reordered))
}

@Composable
private fun EditButtonDialog(
    button: CommunicationButton,
    language: String,
    onDismiss: () -> Unit,
    onSave: (CommunicationButton) -> Unit
) {
    fun tr(es: String, en: String, pt: String): String =
        when (language) { "en" -> en; "pt" -> pt; else -> es }
    var label by remember(button.id) { mutableStateOf(button.label) }
    var speech by remember(button.id) { mutableStateOf(button.speech) }
    var icon by remember(button.id) { mutableStateOf(button.icon) }
    var visualType by remember(button.id) { mutableStateOf(button.visualType) }
    var visualRef by remember(button.id) { mutableStateOf(button.visualRef ?: "") }
    var photoError by remember(button.id) { mutableStateOf<String?>(null) }
    var pictogramSearch by remember(button.id) { mutableStateOf("") }

    val context = LocalContext.current

    val photoPicker = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            runCatching { LocalImageStore(context).importImage(uri) }
                .onSuccess { privatePath ->
                    visualType = VisualType.PHOTO
                    visualRef = privatePath
                    photoError = null
                }
                .onFailure { error ->
                    photoError = error.message ?: tr("No se pudo importar la imagen", "Could not import the image", "Não foi possível importar a imagem")
                }
        }
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(tr("Editar botón", "Edit button", "Editar botão")) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(
                    value = label,
                    onValueChange = { label = it },
                    label = { Text(tr("Nombre", "Label", "Nome")) },
                    singleLine = true
                )
                OutlinedTextField(
                    value = speech,
                    onValueChange = { speech = it },
                    label = { Text(tr("Texto hablado", "Spoken text", "Texto falado")) },
                    singleLine = true
                )

                Text(tr("Tipo de imagen", "Image type", "Tipo de imagem"))
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    VisualType.entries.forEach { type ->
                        Button(
                            onClick = { visualType = type },
                            enabled = visualType != type
                        ) {
                            Text(
                                when (type) {
                                    VisualType.EMOJI -> "Emoji"
                                    VisualType.PICTOGRAM -> tr("Pictograma", "Pictogram", "Pictograma")
                                    VisualType.PHOTO -> "Foto"
                                }
                            )
                        }
                    }
                }

                if (visualType == VisualType.PHOTO) {
                    Button(
                        onClick = { photoPicker.launch(arrayOf("image/*")) },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(if (visualRef.isBlank()) tr("📷 Elegir foto", "📷 Choose photo", "📷 Escolher fotografia") else tr("📷 Cambiar foto", "📷 Change photo", "📷 Alterar fotografia"))
                    }
                    photoError?.let {
                        Text(it, color = MaterialTheme.colorScheme.error)
                    }
                    if (visualRef.isNotBlank()) {
                        Text(tr("Foto guardada en el dispositivo.", "Photo saved on this device.", "Fotografia guardada neste dispositivo."), style = MaterialTheme.typography.bodySmall)
                    }
                } else if (visualType == VisualType.PICTOGRAM) {
                    Text(tr("Buscar entre los 500 pictogramas", "Search 500 pictograms", "Pesquisar entre os 500 pictogramas"), style = MaterialTheme.typography.titleSmall)
                    OutlinedTextField(
                        value = pictogramSearch,
                        onValueChange = { pictogramSearch = it },
                        label = { Text(tr("Buscar palabra o categoría", "Search word or category", "Pesquisar palavra ou categoria")) },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )
                    val matchingPictograms = remember(pictogramSearch) {
                        PictogramLibrary.options.filter { option ->
                            pictogramSearch.isBlank() ||
                                option.label.contains(pictogramSearch.trim(), ignoreCase = true) ||
                                option.category.contains(pictogramSearch.trim(), ignoreCase = true)
                        }.take(30)
                    }
                    val selectedPictogram = PictogramLibrary.options.firstOrNull { it.id == visualRef }
                    if (selectedPictogram != null) {
                        Card(modifier = Modifier.fillMaxWidth()) {
                            Row(
                                modifier = Modifier.fillMaxWidth().padding(10.dp),
                                verticalAlignment = androidx.compose.ui.Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(12.dp)
                            ) {
                                ButtonVisual(
                                    button = button.copy(visualType = VisualType.PICTOGRAM, visualRef = selectedPictogram.id),
                                    modifier = Modifier.size(52.dp)
                                )
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(tr("Pictograma seleccionado", "Selected pictogram", "Pictograma selecionado"), style = MaterialTheme.typography.labelMedium)
                                    Text(selectedPictogram.label, style = MaterialTheme.typography.titleSmall)
                                    Text(selectedPictogram.category, style = MaterialTheme.typography.bodySmall)
                                }
                                TextButton(onClick = { visualRef = "" }) { Text(tr("Quitar", "Remove", "Remover")) }
                            }
                        }
                    }
                    Text(
                        if (matchingPictograms.isEmpty()) tr("No se han encontrado pictogramas.", "No pictograms found.", "Não foram encontrados pictogramas.")
                        else "${matchingPictograms.size} resultados${if (matchingPictograms.size == 30) " (máximo mostrado)" else ""}",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        matchingPictograms.forEach { option ->
                            OutlinedButton(
                                onClick = { visualRef = option.id },
                                enabled = visualRef != option.id,
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                Text("🖼️ ${option.label} · ${option.category}")
                            }
                        }
                    }
                } else {
                    OutlinedTextField(
                        value = visualRef,
                        onValueChange = { visualRef = it },
                        label = { Text(tr("Referencia de imagen", "Image reference", "Referência da imagem")) },
                        placeholder = { Text(tr("Nombre del pictograma/recurso", "Pictogram/resource name", "Nome do pictograma/recurso")) },
                        singleLine = true
                    )
                }

                OutlinedTextField(
                    value = icon,
                    onValueChange = { icon = it },
                    label = { Text(tr("Emoji de respaldo", "Fallback emoji", "Emoji alternativo")) },
                    singleLine = true
                )
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    onSave(
                        button.copy(
                            label = label.ifBlank { tr("Nuevo", "New", "Novo") },
                            speech = speech.ifBlank { label },
                            icon = icon.ifBlank { "💬" },
                            visualType = visualType,
                            visualRef = visualRef.ifBlank { null }
                        )
                    )
                }
            ) { Text(tr("Guardar", "Save", "Guardar")) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(tr(tr("Cancelar", "Cancel", "Cancelar"), "Cancel", tr("Cancelar", "Cancel", "Cancelar"))) }
        }
    )
}
