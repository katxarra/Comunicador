package com.katxarra.comunicador

import android.content.Intent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import java.util.UUID

@Composable
fun BoardEditor(
    board: CommunicationBoard,
    onBoardChanged: (CommunicationBoard) -> Unit,
    modifier: Modifier = Modifier
) {
    var editingButton by remember { mutableStateOf<CommunicationButton?>(null) }

    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 12.dp)
            .verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text("Modo edición")
        Text("Cada botón debe tener un apoyo visual: pictograma, foto o emoji provisional.")

        board.buttons.forEach { button ->
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Button(onClick = { editingButton = button }, modifier = Modifier.weight(1f)) {
                    Text(button.icon + " " + button.label)
                }
                Button(onClick = {
                    onBoardChanged(board.copy(buttons = board.buttons.filterNot { it.id == button.id }))
                }) {
                    Text("Eliminar")
                }
            }
        }

        Button(
            onClick = {
                editingButton = CommunicationButton(
                    id = "button-${UUID.randomUUID()}",
                    label = "Nuevo",
                    speech = "nuevo",
                    icon = "💬"
                )
            },
            modifier = Modifier.fillMaxWidth()
        ) {
            Text("➕ Añadir botón")
        }
    }

    editingButton?.let { button ->
        EditButtonDialog(
            button = button,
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
}

@Composable
private fun EditButtonDialog(
    button: CommunicationButton,
    onDismiss: () -> Unit,
    onSave: (CommunicationButton) -> Unit
) {
    var label by remember(button.id) { mutableStateOf(button.label) }
    var speech by remember(button.id) { mutableStateOf(button.speech) }
    var icon by remember(button.id) { mutableStateOf(button.icon) }
    var visualType by remember(button.id) { mutableStateOf(button.visualType) }
    var visualRef by remember(button.id) { mutableStateOf(button.visualRef ?: "") }
    var pictogramSearch by remember(button.id) {
        mutableStateOf(PictogramLibrary.options.firstOrNull { it.id == button.visualRef }?.label.orEmpty())
    }

    val context = LocalContext.current

    val photoPicker = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            runCatching {
                val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                context.contentResolver.takePersistableUriPermission(uri, flags)
            }
            visualType = VisualType.PHOTO
            visualRef = uri.toString()
        }
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("Editar botón") },
        text = {
            Column(
                modifier = Modifier.heightIn(max = 560.dp).verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                OutlinedTextField(
                    value = label,
                    onValueChange = { label = it },
                    label = { Text("Nombre") },
                    singleLine = true
                )
                OutlinedTextField(
                    value = speech,
                    onValueChange = { speech = it },
                    label = { Text("Texto hablado") },
                    singleLine = true
                )

                Text("Tipo de imagen")
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    VisualType.entries.forEach { type ->
                        Button(
                            onClick = {
                                if (visualType != type) {
                                    visualType = type
                                    val isPhotoUri = visualRef.startsWith("content://") ||
                                        visualRef.startsWith("file://")
                                    visualRef = when (type) {
                                        VisualType.EMOJI -> ""
                                        VisualType.PICTOGRAM -> if (isPhotoUri) "" else visualRef
                                        VisualType.PHOTO -> if (isPhotoUri) visualRef else ""
                                    }
                                }
                            },
                            enabled = visualType != type
                        ) {
                            Text(
                                when (type) {
                                    VisualType.EMOJI -> "Emoji"
                                    VisualType.PICTOGRAM -> "Pictograma"
                                    VisualType.PHOTO -> "Foto"
                                }
                            )
                        }
                    }
                }

                if (visualType == VisualType.PHOTO) {
                    Button(
                        onClick = {
                            photoPicker.launch(arrayOf("image/*"))
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(if (visualRef.isBlank()) "📷 Elegir foto" else "📷 Cambiar foto")
                    }

                    if (visualRef.isNotBlank()) {
                        Text(
                            "Foto seleccionada correctamente.",
                            style = MaterialTheme.typography.bodySmall
                        )
                    }
                } else if (visualType == VisualType.PICTOGRAM) {
                    val matchingOptions = remember(pictogramSearch) {
                        val query = pictogramSearch.trim()
                        PictogramLibrary.options.filter { option ->
                            query.isBlank() ||
                                option.label.contains(query, ignoreCase = true) ||
                                option.category.contains(query, ignoreCase = true)
                        }
                    }
                    val visibleOptions = matchingOptions.take(30)

                    OutlinedTextField(
                        value = pictogramSearch,
                        onValueChange = { pictogramSearch = it },
                        label = { Text("Buscar pictograma") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )
                    Text(
                        when {
                            matchingOptions.isEmpty() -> "No se han encontrado pictogramas."
                            matchingOptions.size > visibleOptions.size ->
                                "Mostrando ${visibleOptions.size} de ${matchingOptions.size} resultados. Afina la búsqueda."
                            else -> "${matchingOptions.size} resultados"
                        },
                        style = MaterialTheme.typography.bodySmall
                    )
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .heightIn(max = 220.dp)
                            .verticalScroll(rememberScrollState()),
                        verticalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        visibleOptions.forEach { option ->
                            Button(
                                onClick = { visualRef = option.id },
                                enabled = visualRef != option.id,
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                Text("🖼️ " + option.label)
                            }
                        }
                    }
                } else {
                    OutlinedTextField(
                        value = visualRef,
                        onValueChange = { visualRef = it },
                        label = { Text("Referencia de imagen") },
                        placeholder = { Text("Nombre del pictograma/recurso") },
                        singleLine = true
                    )
                }

                OutlinedTextField(
                    value = icon,
                    onValueChange = { icon = it },
                    label = { Text("Emoji de respaldo") },
                    singleLine = true
                )
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    onSave(
                        button.copy(
                            label = label.ifBlank { "Nuevo" },
                            speech = speech.ifBlank { label },
                            icon = icon.ifBlank { "💬" },
                            visualType = visualType,
                            visualRef = visualRef.ifBlank { null }
                        )
                    )
                }
            ) {
                Text("Guardar")
            }
        },
        dismissButton = {
            Button(onClick = onDismiss) { Text("Cancelar") }
        }
    )
}
