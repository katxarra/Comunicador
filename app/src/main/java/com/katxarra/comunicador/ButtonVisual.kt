package com.katxarra.comunicador

import android.graphics.BitmapFactory
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

@Composable
fun ButtonVisual(
    button: CommunicationButton,
    modifier: Modifier = Modifier
) {
    when (button.visualType) {
        VisualType.EMOJI -> Text(button.icon, modifier = modifier, fontSize = 42.sp)
        VisualType.PHOTO -> PhotoVisual(button.visualRef, button.icon, modifier)
        VisualType.PICTOGRAM -> {
            // Prefer the button's concept-specific symbol. The old category-only
            // drawing rendered the same generic person/house/food shape for many
            // unrelated words, making AAC choices hard to distinguish quickly.
            val option = PictogramLibrary.options.firstOrNull { it.id == button.visualRef }
                ?: PictogramLibrary.options.firstOrNull { it.label.equals(button.label, ignoreCase = true) }
            val symbol = button.icon.takeIf { it.isNotBlank() && it != "💬" }
                ?: option?.let { pictogramSymbol(it.label) }
            if (!symbol.isNullOrBlank()) {
                Text(
                    text = symbol,
                    modifier = modifier,
                    fontSize = 46.sp,
                    textAlign = androidx.compose.ui.text.style.TextAlign.Center,
                    lineHeight = 48.sp
                )
            } else if (option != null) {
                DrawPictogram(option.category, modifier)
            } else {
                Text(button.icon, modifier = modifier, fontSize = 42.sp)
            }
        }
    }
}

@Composable
private fun DrawPictogram(category: String, modifier: Modifier) {
    Canvas(modifier = modifier) {
        val s = minOf(size.width, size.height)
        val cx = size.width / 2f
        val cy = size.height / 2f
        val stroke = s * 0.055f
        val dark = Color.Black
        val accent = when {
            category.contains("comida") || category == "fruta" || category == "bebidas" -> Color(0xFFFFD54F)
            category.contains("emoc") || category == "personas" || category == "familia" -> Color(0xFFFF80AB)
            category.contains("lugar") || category == "casa" || category == "colegio" -> Color(0xFF81D4FA)
            category.contains("naturaleza") -> Color(0xFF81C784)
            category.contains("acciones") || category.contains("verbos") -> Color(0xFFE1BEE7)
            category.contains("salud") || category.contains("neces") -> Color(0xFFFFCC80)
            else -> Color(0xFFB3E5FC)
        }

        drawCircle(accent, s * 0.38f, Offset(cx, cy))
        when {
            category.contains("person") || category == "familia" -> {
                drawCircle(dark, s * 0.12f, Offset(cx, cy - s * 0.14f))
                drawLine(dark, Offset(cx, cy - s * 0.01f), Offset(cx, cy + s * 0.22f), strokeWidth = stroke)
                drawLine(dark, Offset(cx, cy + s * 0.05f), Offset(cx - s * 0.18f, cy + s * 0.14f), strokeWidth = stroke)
                drawLine(dark, Offset(cx, cy + s * 0.05f), Offset(cx + s * 0.18f, cy + s * 0.14f), strokeWidth = stroke)
                drawLine(dark, Offset(cx, cy + s * 0.22f), Offset(cx - s * 0.13f, cy + s * 0.35f), strokeWidth = stroke)
                drawLine(dark, Offset(cx, cy + s * 0.22f), Offset(cx + s * 0.13f, cy + s * 0.35f), strokeWidth = stroke)
            }
            category.contains("comida") || category == "fruta" -> {
                drawOval(dark, topLeft = Offset(cx - s*.25f, cy - s*.08f), size = Size(s*.5f, s*.36f), style = androidx.compose.ui.graphics.drawscope.Stroke(stroke))
                drawLine(dark, Offset(cx, cy - s*.08f), Offset(cx + s*.12f, cy - s*.27f), strokeWidth = stroke)
            }
            category == "bebidas" -> {
                drawRect(dark, Offset(cx-s*.2f,cy-s*.25f), Size(s*.4f,s*.5f), style=androidx.compose.ui.graphics.drawscope.Stroke(stroke))
                drawLine(dark, Offset(cx,cy-s*.38f), Offset(cx+s*.18f,cy-s*.25f), strokeWidth=stroke)
            }
            category.contains("lugar") || category == "casa" || category == "colegio" -> {
                val roof=Path().apply{moveTo(cx-s*.34f,cy);lineTo(cx,cy-s*.3f);lineTo(cx+s*.34f,cy);close()}
                drawPath(roof,dark,style=androidx.compose.ui.graphics.drawscope.Stroke(stroke))
                drawRect(dark,Offset(cx-s*.25f,cy),Size(s*.5f,s*.32f),style=androidx.compose.ui.graphics.drawscope.Stroke(stroke))
                drawRect(dark,Offset(cx-s*.06f,cy+s*.1f),Size(s*.12f,s*.22f))
            }
            category.contains("naturaleza") || category == "exterior" -> {
                drawLine(dark,Offset(cx,cy+s*.1f),Offset(cx,cy+s*.32f),strokeWidth=stroke)
                drawCircle(dark,s*.22f,Offset(cx,cy-s*.05f))
                drawCircle(dark,s*.16f,Offset(cx-s*.14f,cy+s*.02f))
                drawCircle(dark,s*.16f,Offset(cx+s*.14f,cy+s*.02f))
            }
            category.contains("emoc") -> {
                drawCircle(dark,s*.27f,Offset(cx,cy))
                drawCircle(Color.White,s*.035f,Offset(cx-s*.1f,cy-s*.06f))
                drawCircle(Color.White,s*.035f,Offset(cx+s*.1f,cy-s*.06f))
                drawArc(dark,20f,140f,false,Offset(cx-s*.12f,cy),Size(s*.24f,s*.18f),style=androidx.compose.ui.graphics.drawscope.Stroke(stroke))
            }
            category.contains("acciones") || category.contains("verbos") -> {
                drawCircle(dark,s*.1f,Offset(cx,cy-s*.22f))
                drawLine(dark,Offset(cx,cy-s*.1f),Offset(cx,cy+s*.18f),strokeWidth=stroke)
                drawLine(dark,Offset(cx,cy),Offset(cx+s*.2f,cy-s*.08f),strokeWidth=stroke)
                drawLine(dark,Offset(cx,cy+s*.18f),Offset(cx-s*.14f,cy+s*.34f),strokeWidth=stroke)
                drawLine(dark,Offset(cx,cy+s*.18f),Offset(cx+s*.16f,cy+s*.34f),strokeWidth=stroke)
                drawLine(dark,Offset(cx+s*.2f,cy-s*.08f),Offset(cx+s*.32f,cy-s*.08f),strokeWidth=stroke)
            }
            category.contains("salud") || category.contains("neces") -> {
                drawLine(dark,Offset(cx-s*.2f,cy),Offset(cx+s*.2f,cy),strokeWidth=stroke*1.5f)
                drawLine(dark,Offset(cx,cy-s*.2f),Offset(cx,cy+s*.2f),strokeWidth=stroke*1.5f)
            }
            else -> {
                drawRoundRect(dark,Offset(cx-s*.28f,cy-s*.28f),Size(s*.56f,s*.56f),cornerRadius=androidx.compose.ui.geometry.CornerRadius(s*.06f),style=androidx.compose.ui.graphics.drawscope.Stroke(stroke))
            }
        }
    }
}

@Composable
private fun PhotoVisual(uriString: String?, fallback: String, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    var bitmap by remember(uriString) { mutableStateOf<android.graphics.Bitmap?>(null) }
    LaunchedEffect(uriString) {
        bitmap = if (!uriString.isNullOrBlank()) {
            withContext(Dispatchers.IO) {
                runCatching {
                    val file = java.io.File(uriString)
                    if (file.isFile) {
                        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                        BitmapFactory.decodeFile(file.absolutePath, bounds)
                        val sample = maxOf(
                            1,
                            Integer.highestOneBit(maxOf(bounds.outWidth, bounds.outHeight) / 1024)
                        )
                        val options = BitmapFactory.Options().apply { inSampleSize = sample }
                        BitmapFactory.decodeFile(file.absolutePath, options)
                    } else {
                        context.contentResolver.openInputStream(android.net.Uri.parse(uriString))?.use {
                            BitmapFactory.decodeStream(it)
                        }
                    }
                }.getOrNull()
            }
        } else null
    }
    if (bitmap != null) {
        Image(bitmap=bitmap!!.asImageBitmap(), contentDescription=null, modifier=modifier, contentScale=ContentScale.Crop)
    } else {
        Box(modifier=modifier, contentAlignment=Alignment.Center) { Text(fallback, fontSize=42.sp) }
    }
}


/**
 * Distinct offline symbols for common AAC concepts when a caregiver has not
 * assigned a custom icon. Unknown concepts keep the category fallback.
 */
private fun pictogramSymbol(label: String): String? = when (label.trim().lowercase()) {
    "yo", "mí", "me" -> "🧍"
    "tú", "usted" -> "🫵"
    "él", "ella", "persona" -> "🧑"
    "mamá", "madre" -> "👩"
    "papá", "padre" -> "👨"
    "hermano", "hermana" -> "🧒"
    "familia" -> "👨‍👩‍👧"
    "amigo", "amiga" -> "🧑‍🤝‍🧑"
    "profesor", "profesora" -> "🧑‍🏫"
    "médico", "doctora", "enfermera" -> "🧑‍⚕️"
    "policía" -> "👮"
    "bombero" -> "🧑‍🚒"
    "querer", "quiero" -> "❤️"
    "necesitar", "necesito" -> "🙋"
    "tener" -> "🤲"
    "hacer" -> "🛠️"
    "ir", "venir", "caminar" -> "🚶"
    "comer", "comida" -> "🍽️"
    "beber", "agua" -> "💧"
    "dormir", "sueño" -> "😴"
    "jugar" -> "🧸"
    "correr" -> "🏃"
    "saltar" -> "🤸"
    "sentarse" -> "🪑"
    "parar" -> "✋"
    "esperar" -> "⏳"
    "ayuda", "ayudar" -> "🆘"
    "mirar", "ver" -> "👀"
    "escuchar", "oír" -> "👂"
    "hablar", "decir" -> "🗣️"
    "abrir" -> "📂"
    "cerrar" -> "🔒"
    "baño" -> "🚻"
    "dolor" -> "🤕"
    "hambre" -> "🍎"
    "sed" -> "🥤"
    "frío" -> "🥶"
    "calor" -> "🥵"
    "miedo" -> "😨"
    "tristeza", "triste" -> "😢"
    "enfado", "enfadado" -> "😠"
    "alegría", "feliz" -> "😄"
    "cansancio", "cansado" -> "🥱"
    "bien" -> "👍"
    "mal" -> "👎"
    "más" -> "➕"
    "menos" -> "➖"
    "pan" -> "🍞"
    "arroz" -> "🍚"
    "pasta" -> "🍝"
    "carne" -> "🥩"
    "pollo" -> "🍗"
    "pescado" -> "🐟"
    "huevo" -> "🥚"
    "queso" -> "🧀"
    "yogur" -> "🥣"
    "pizza" -> "🍕"
    "hamburguesa" -> "🍔"
    "manzana" -> "🍎"
    "plátano" -> "🍌"
    "naranja" -> "🍊"
    "fresa" -> "🍓"
    "casa" -> "🏠"
    "colegio", "escuela" -> "🏫"
    "parque" -> "🛝"
    "coche" -> "🚗"
    "autobús" -> "🚌"
    "libro", "leer" -> "📖"
    "música" -> "🎵"
    "teléfono" -> "📱"
    "bañera", "ducha" -> "🚿"
    "ropa" -> "👕"
    "zapatos" -> "👟"
    "pelota" -> "⚽"
    "sol" -> "☀️"
    "lluvia" -> "🌧️"
    "árbol" -> "🌳"
    else -> null
}
