package com.katxarra.comunicador

import android.content.Intent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

@Composable
fun BoardEditor(board: CommunicationBoard, onBoardChanged: (CommunicationBoard) -> Unit) {
    var editingButton by remember { mutableStateOf<CommunicationButton?>(null) }

    Column(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp),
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
                    id = "new-button-" + (board.buttons.size + 1),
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
    var photoError by remember(button.id) { mutableStateOf<String?>(null) }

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
                    photoError = error.message ?: "No se pudo importar la imagen"
                }
        }
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("Editar botón") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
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
                            onClick = { visualType = type },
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

                    photoError?.let {
                        Text(it, color = MaterialTheme.colorScheme.error)
                    }
                    if (visualRef.isNotBlank()) {
                        Text(
                            "Foto guardada en el dispositivo.",
                            style = MaterialTheme.typography.bodySmall
                        )
                    }
                } else if (visualType == VisualType.PICTOGRAM) {
                    Text("Pictograma")
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        PictogramLibrary.options.forEach { option ->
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
