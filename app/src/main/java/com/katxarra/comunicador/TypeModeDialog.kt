package com.katxarra.comunicador

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

@Composable
fun TypeModeDialog(
    onDismiss: () -> Unit,
    onAddWord: (String) -> Unit,
    onSpeakDirect: (String) -> Unit
) {
    var textInput by remember { mutableStateOf("") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("⌨️ Modo Teclado / Escribir") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("Escribe cualquier palabra o frase libremente usando el teclado:")
                OutlinedTextField(
                    value = textInput,
                    onValueChange = { textInput = it },
                    label = { Text("Escribe aquí...") },
                    singleLine = false,
                    modifier = Modifier.fillMaxWidth()
                )
            }
        },
        confirmButton = {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(
                    onClick = {
                        if (textInput.isNotBlank()) {
                            onSpeakDirect(textInput.trim())
                        }
                    },
                    enabled = textInput.isNotBlank()
                ) {
                    Text("🔊 Escuchar")
                }
                Button(
                    onClick = {
                        if (textInput.isNotBlank()) {
                            onAddWord(textInput.trim())
                            onDismiss()
                        }
                    },
                    enabled = textInput.isNotBlank()
                ) {
                    Text("➕ Añadir a frase")
                }
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("Cancelar")
            }
        }
    )
}
