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
    onVolumeChanged: (Float) -> Unit
) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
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
