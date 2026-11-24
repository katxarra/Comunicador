package com.katxarra.comunicador

import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics

@Composable
fun AacPhraseBar(
    tokens: List<PhraseToken>,
    language: String = "es",
    onRemove: (Int) -> Unit,
    onClear: () -> Unit,
    onSpeak: () -> Unit,
    onStop: () -> Unit
) {
    val phraseScrollState = rememberScrollState()
    LaunchedEffect(tokens.size, tokens.lastOrNull()?.id) {
        // Let Compose measure the newly added token before scrolling to the end.
        delay(16)
        phraseScrollState.animateScrollTo(phraseScrollState.maxValue)
    }
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        Row(
            modifier = Modifier.weight(1f).horizontalScroll(phraseScrollState),
            horizontalArrangement = Arrangement.spacedBy(5.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            if (tokens.isEmpty()) {
                Text(when (language) { "en" -> "Select symbols to build a message"; "pt" -> "Selecione símbolos para criar uma mensagem"; else -> "Selecciona pictogramas para construir una frase" }, color = Color(0xFF444444), fontSize = 12.sp)
            } else {
                tokens.forEachIndexed { index, token ->
                    Surface(
                        shape = RoundedCornerShape(8.dp),
                        color = Color(0xFFFFF4D6),
                        modifier = Modifier
                            .padding(vertical = 2.dp)
                            .heightIn(min = 44.dp)
                            .clickable { onRemove(index) }
                            .semantics {
                                contentDescription = when (language) {
                                    "en" -> "Remove " + token.text + " from message"
                                    "pt" -> "Remover " + token.text + " da mensagem"
                                    else -> "Quitar " + token.text + " de la frase"
                                }
                                role = Role.Button
                            }
                    ) {
                        Text(
                            text = "${token.text}  ×",
                            color = Color(0xFF252525),
                            fontSize = 14.sp,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 7.dp).heightIn(min = 30.dp)
                        )
                    }
                }
            }
        }
        Button(
            modifier = Modifier.heightIn(min = 48.dp),
            onClick = onSpeak,
            enabled = tokens.isNotEmpty(),
            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF3D9B63))
        ) {
            Text(
                when (language) { "en" -> "GO"; "pt" -> "FALAR"; else -> "HABLAR" },
                modifier = Modifier.semantics {
                    contentDescription = when (language) {
                        "en" -> "Speak message"
                        "pt" -> "Falar mensagem"
                        else -> "Hablar mensaje"
                    }
                }
            )
        }
        Button(
            modifier = Modifier.heightIn(min = 48.dp),
            onClick = onStop,
            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFB94B4B))
        ) {
            Text(
                when (language) { "en" -> "STOP"; "pt" -> "PARAR"; else -> "PARAR" },
                modifier = Modifier.semantics {
                    contentDescription = when (language) {
                        "en" -> "Stop speech"
                        "pt" -> "Parar a fala"
                        else -> "Detener voz"
                    }
                }
            )
        }
        Button(
            modifier = Modifier.heightIn(min = 48.dp),
            onClick = onClear,
            enabled = tokens.isNotEmpty(),
            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF666666))
        ) {
            Text(
                "✕",
                modifier = Modifier.semantics {
                    contentDescription = when (language) {
                        "en" -> "Clear message"
                        "pt" -> "Limpar mensagem"
                        else -> "Borrar frase"
                    }
                }
            )
        }
    }
}
