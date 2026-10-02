package com.katxarra.comunicador

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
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

                OutlinedTextField(
                    value = visualRef,
                    onValueChange = { visualRef = it },
                    label = { Text("Referencia de imagen") },
                    placeholder = { Text("Ruta/recurso de imagen") },
                    singleLine = true
                )

                if (visualType == VisualType.PHOTO) {
                    Text("Aquí conectaremos el selector de fotos de la galería.")
                } else if (visualType == VisualType.PICTOGRAM) {
                    Text("Aquí conectaremos la biblioteca de pictogramas.")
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
