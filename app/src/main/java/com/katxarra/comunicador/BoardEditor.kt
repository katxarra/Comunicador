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
        Text("Pulsa un botón para modificarlo o eliminarlo.")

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
                    icon = "➕"
                )
            },
            modifier = Modifier.fillMaxWidth()
        ) {
            Text("➕ Añadir botón")
        }
    }

    editingButton?.let { button ->
        AlertDialog(
            onDismissRequest = { editingButton = null },
            title = { Text("Editar botón") },
            text = {
                var label by remember(button.id) { mutableStateOf(button.label) }
                var speech by remember(button.id) { mutableStateOf(button.speech) }
                var icon by remember(button.id) { mutableStateOf(button.icon) }

                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(label, { label = it }, label = { Text("Nombre") }, singleLine = true)
                    OutlinedTextField(speech, { speech = it }, label = { Text("Texto hablado") }, singleLine = true)
                    OutlinedTextField(icon, { icon = it }, label = { Text("Pictograma / emoji") }, singleLine = true)

                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Button(onClick = { editingButton = null }) { Text("Cancelar") }
                        Button(onClick = {
                            val edited = button.copy(
                                label = label.ifBlank { "Nuevo" },
                                speech = speech.ifBlank { label },
                                icon = icon.ifBlank { "💬" }
                            )
                            val exists = board.buttons.any { it.id == edited.id }
                            onBoardChanged(
                                if (exists) board.copy(buttons = board.buttons.map { if (it.id == edited.id) edited else it })
                                else board.copy(buttons = board.buttons + edited)
                            )
                            editingButton = null
                        }) { Text("Guardar") }
                    }
                }
            },
            confirmButton = {}
        )
    }
}
