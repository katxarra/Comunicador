package com.katxarra.comunicador

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.weight
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private data class ToolAction(
    val label: String,
    val symbol: String,
    val action: () -> Unit,
    val enabled: Boolean = true
)

/** Compact, high-contrast tool sheet inspired by the supplied AAC reference. */
@Composable
fun AacToolsPanel(
    language: String,
    onSearch: () -> Unit,
    onKeyboard: () -> Unit,
    onRecents: () -> Unit,
    onVolume: (Float) -> Unit,
    onClose: () -> Unit,
    onLanguage: () -> Unit
) {
    val labels = when (language) {
        "en" -> listOf("Search", "Keyboard", "Recent", "Soft", "Loud", "Shout", "Close", "Language")
        "pt" -> listOf("Buscar", "Teclado", "Recentes", "Suave", "Alto", "Gritar", "Fechar", "Idioma")
        else -> listOf("Buscar", "Teclado", "Recientes", "Suave", "Alto", "Grita", "Cerrar", "Idioma")
    }
    val actions = listOf(
        ToolAction(labels[0], "⌕", onSearch),
        ToolAction(labels[1], "⌨", onKeyboard),
        ToolAction(labels[2], "◷", onRecents),
        ToolAction(labels[3], "◖))", { onVolume(0.25f) }),
        ToolAction(labels[4], "◖)))", { onVolume(0.65f) }),
        ToolAction(labels[5], "◖≋", { onVolume(1f) }),
        ToolAction(labels[6], "×", onClose),
        ToolAction(labels[7], "◎", onLanguage)
    )

    Column(
        modifier = Modifier.fillMaxWidth().background(Color(0xFF171717), RoundedCornerShape(16.dp)).padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                when (language) { "en" -> "Tool panel"; "pt" -> "Quadro de ferramentas"; else -> "Cuadro de herramientas" },
                color = Color.White,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold
            )
            Spacer(Modifier.weight(1f))
            Text("×", color = Color.White, fontSize = 24.sp,
                modifier = Modifier.clickable(onClick = onClose).padding(horizontal = 8.dp)
                    .semantics { contentDescription = labels[6]; role = Role.Button })
        }
        actions.chunked(3).forEach { rowItems ->
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                rowItems.forEach { item ->
                    Surface(
                        modifier = Modifier.weight(1f).clickable(enabled = item.enabled, onClick = item.action)
                            .semantics { contentDescription = item.label; role = Role.Button },
                        color = Color(0xFFF4F4F4),
                        shape = RoundedCornerShape(8.dp)
                    ) {
                        Column(
                            modifier = Modifier.padding(vertical = 10.dp, horizontal = 4.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(2.dp)
                        ) {
                            Text(item.label, color = Color(0xFF333333), fontSize = 13.sp, textAlign = TextAlign.Center)
                            Text(item.symbol, color = Color(0xFF171717), fontSize = 28.sp, lineHeight = 30.sp)
                        }
                    }
                }
                repeat(3 - rowItems.size) { Spacer(Modifier.weight(1f)) }
            }
        }
    }
}
