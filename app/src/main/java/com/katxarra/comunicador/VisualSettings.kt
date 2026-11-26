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
    onPreviewVoice: (Int) -> Unit,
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

        Button(
            onClick = { onPreviewVoice(voiceId) },
            modifier = androidx.compose.ui.Modifier
        ) {
            Text(when (language) {
                "en" -> "▶ Preview selected voice"
                "pt" -> "▶ Ouvir voz selecionada"
                else -> "▶ Escuchar voz seleccionada"
            })
        }
        Text(when (language) {
            "en" -> "These are the model's general voice styles, not age-trained voices. Age-specific and imported custom voices will appear here when validated."
            "pt" -> "Estas são as vozes gerais do modelo, não vozes treinadas por idade. As vozes específicas por idade e as vozes personalizadas importadas serão apresentadas aqui quando forem validadas."
            else -> "Estas son las voces generales del modelo, no voces entrenadas por edad. Aquí aparecerán las voces específicas por edad y las voces personalizadas importadas cuando estén validadas."
        })

        Text(when (language) { "en" -> "Board layout"; "pt" -> "Disposição do tabuleiro"; else -> "Diseño del tablero" })
        Text(when (language) { "en" -> "Number of columns: $columns"; "pt" -> "Número de colunas: $columns"; else -> "Número de columnas: $columns" })

        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            (2..5).forEach { value ->
                Button(onClick = { onColumnsChanged(value) }, enabled = value != columns) {
                    Text(value.toString())
                }
            }
        }

        Text(when (language) { "en" -> "Speech speed: ${"%.1f".format(speechRate)}"; "pt" -> "Velocidade da voz: ${"%.1f".format(speechRate)}"; else -> "Velocidad de voz: ${"%.1f".format(speechRate)}" })

        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Button(onClick = { onSpeechRateChanged((speechRate - 0.1f).coerceAtLeast(0.5f)) }) {
                Text(when (language) { "en" -> "Slower"; "pt" -> "Mais lenta"; else -> "Más lenta" })
            }
            Button(onClick = { onSpeechRateChanged((speechRate + 0.1f).coerceAtMost(1.5f)) }) {
                Text(when (language) { "en" -> "Faster"; "pt" -> "Mais rápida"; else -> "Más rápida" })
            }
        }

        Text(when (language) { "en" -> "Voice volume: ${(volume * 100).toInt()}%"; "pt" -> "Volume da voz: ${(volume * 100).toInt()}%"; else -> "Volumen de voz: ${(volume * 100).toInt()}%" })

        Slider(
            value = volume,
            onValueChange = onVolumeChanged,
            valueRange = 0f..1f,
            steps = 9
        )
    }
}
