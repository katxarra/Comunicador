package com.katxarra.comunicador

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.material3.Button
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.dp

@Composable
fun VisualSettings(
    columns: Int,
    onColumnsChanged: (Int) -> Unit,
    speechRate: Float,
    onSpeechRateChanged: (Float) -> Unit,
    volume: Float,
    onVolumeChanged: (Float) -> Unit,
    voiceId: Int,
    onVoiceIdChanged: (Int) -> Unit,
    language: String
) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text(when (language) { "en" -> "Voice library"; "pt" -> "Biblioteca de vozes"; else -> "Biblioteca de voces" })
        Text(when (language) { "en" -> "Female voices"; "pt" -> "Vozes femininas"; else -> "Voces femeninas" })
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            (0..4).forEach { id ->
                Button(onClick = { onVoiceIdChanged(id) }, enabled = voiceId != id) {
                    Text("F${id + 1}")
                }
            }
        }
        Text(when (language) { "en" -> "Male voices"; "pt" -> "Vozes masculinas"; else -> "Voces masculinas" })
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            (5..9).forEach { id ->
                Button(onClick = { onVoiceIdChanged(id) }, enabled = voiceId != id) {
                    Text("M${id - 4}")
                }
            }
        }
        Text(when (language) {
            "en" -> "Selected voice: ${if (voiceId < 5) "Female" else "Male"} ${if (voiceId < 5) voiceId + 1 else voiceId - 4}. Age-specific voices will be added when a suitable model is available."
            "pt" -> "Voz selecionada: ${if (voiceId < 5) "Feminina" else "Masculina"} ${if (voiceId < 5) voiceId + 1 else voiceId - 4}. Serão adicionadas vozes específicas por idade quando existir um modelo adequado."
            else -> "Voz seleccionada: ${if (voiceId < 5) "Femenina" else "Masculina"} ${if (voiceId < 5) voiceId + 1 else voiceId - 4}. Añadiremos voces específicas por edad cuando exista un modelo adecuado."
        })

        Text("Diseño del tablero")
        Text("Número de columnas: " + columns)

        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            (2..5).forEach { value ->
                Button(onClick = { onColumnsChanged(value) }, enabled = value != columns) {
                    Text(value.toString())
                }
            }
        }

        Text("Velocidad de voz: " + "%.1f".format(speechRate))

        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Button(onClick = { onSpeechRateChanged((speechRate - 0.1f).coerceAtLeast(0.5f)) }) {
                Text("Más lenta")
            }
            Button(onClick = { onSpeechRateChanged((speechRate + 0.1f).coerceAtMost(1.5f)) }) {
                Text("Más rápida")
            }
        }

        Text("Volumen de voz: " + (volume * 100).toInt() + "%")

        Slider(
            value = volume,
            onValueChange = onVolumeChanged,
            valueRange = 0f..1f,
            steps = 9
        )
    }
}
