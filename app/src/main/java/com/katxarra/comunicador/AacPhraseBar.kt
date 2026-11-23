package com.katxarra.comunicador

import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun AacPhraseBar(
    tokens: List<PhraseToken>,\n    language: String = "es",
    onRemove: (Int) -> Unit,
    onClear: () -> Unit,
    onSpeak: () -> Unit,
    onStop: () -> Unit
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        Row(
            modifier = Modifier.weight(1f).horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(5.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            if (tokens.isEmpty()) {
                Text(if (language == "en") "Select symbols to build a message" else "Selecciona pictogramas para construir una frase", color = Color.White, fontSize = 12.sp)
            } else {
                tokens.forEachIndexed { index, token ->
                    Surface(
                        shape = RoundedCornerShape(8.dp),
                        color = Color(0xFFFFF4D6),
                        modifier = Modifier.padding(vertical = 2.dp).clickable { onRemove(index) }
                    ) {
                        Text(
                            text = "${token.text}  ×",
                            color = Color(0xFF252525),
                            fontSize = 14.sp,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 7.dp)
                        )
                    }
                }
            }
        }
        Button(
            onClick = onSpeak,
            enabled = tokens.isNotEmpty(),
            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF3D9B63))
        ) { Text(if (language == "en") "GO" else "HABLAR") }
        Button(
            onClick = onStop,
            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFB94B4B))
        ) { Text(if (language == "en") "STOP" else "PARAR") }
        Button(
            onClick = onClear,
            enabled = tokens.isNotEmpty(),
            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF666666))
        ) { Text("✕") }
    }
}
