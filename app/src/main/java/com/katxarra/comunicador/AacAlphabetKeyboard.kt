package com.katxarra.comunicador

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.sizeIn
import androidx.compose.foundation.layout.weight
import androidx.compose.foundation.shape.RoundedCornerShape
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

private val spanishRows = listOf(
    listOf("a","b","c","d","e","f","g","h","i","j","k"),
    listOf("l","m","n","ñ","o","p","q","r","s","t","u"),
    listOf("v","w","x","y","z","espacio","¿","?","puntuación","números","mayúsculas"),
    listOf("⌫")
)

/** Large, one-tap AAC alphabet keyboard. Text remains part of the shared phrase. */
@Composable
fun AacAlphabetKeyboard(
    value: String,
    language: String,
    onValueChange: (String) -> Unit,
    onSpeak: () -> Unit
) {
    val keys = if (language == "en") spanishRows.map { row -> row.map { if (it == "ñ") "ñ" else it } } else spanishRows
    Column(
        modifier = Modifier.fillMaxWidth().background(Color(0xFF171717), RoundedCornerShape(14.dp)).padding(8.dp),
        verticalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(when (language) { "en" -> "abc  Keyboard"; "pt" -> "abc  Teclado"; else -> "abc  Teclado" }, color = Color.White, fontWeight = FontWeight.SemiBold)
            Spacer(Modifier.weight(1f))
            Text(if (value.isBlank()) "" else value, color = Color.White, maxLines = 1)
        }
        keys.forEachIndexed { rowIndex, row ->
            Row(horizontalArrangement = Arrangement.spacedBy(4.dp), modifier = Modifier.fillMaxWidth()) {
                row.forEach { key ->
                    val wide = key in setOf("espacio","puntuación","números","mayúsculas","⌫")
                    val label = when (key) {
                        "espacio" -> "—"
                        "puntuación" -> "¿  ?  !"
                        "números" -> "123"
                        "mayúsculas" -> "A–Z"
                        else -> key
                    }
                    val action: () -> Unit = {
                        when (key) {
                            "espacio" -> onValueChange(value + " ")
                            "⌫" -> onValueChange(value.dropLast(1))
                            "puntuación" -> onValueChange(value + ".")
                            "números" -> onValueChange(value + "0")
                            "mayúsculas" -> onValueChange(value + "A")
                            else -> onValueChange(value + key)
                        }
                    }
                    Surface(
                        modifier = Modifier.weight(if (wide) 1.45f else 1f).sizeIn(minHeight = 44.dp)
                            .clickable(onClick = action)
                            .semantics { contentDescription = key; role = Role.Button },
                        color = if (key in setOf("a","e","i","o","u")) Color(0xFF38A9E8) else Color(0xFFF4F4F4),
                        shape = RoundedCornerShape(5.dp)
                    ) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                            Text(label, color = Color(0xFF171717), fontSize = if (wide) 12.sp else 21.sp,
                                textAlign = TextAlign.Center, modifier = Modifier.padding(vertical = 5.dp, horizontal = 2.dp))
                        }
                    }
                }
            }
        }
    }
}
