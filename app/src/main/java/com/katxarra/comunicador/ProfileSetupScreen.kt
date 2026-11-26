package com.katxarra.comunicador

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

@Composable
fun ProfileSetupScreen(initialLanguage: String, onComplete: (UserProfile) -> Unit) {
    var name by remember { mutableStateOf("") }
    var age by remember { mutableIntStateOf(8) }
    var gender by remember { mutableStateOf(GrammaticalGender.NEUTRAL) }
    var language by remember { mutableStateOf(initialLanguage) }
    Column(
        modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(24.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
        horizontalAlignment = Alignment.Start
    ) {
        Text(when (language) { "en" -> "Let's personalise your communicator"; "pt" -> "Vamos personalizar o teu comunicador"; else -> "Vamos a personalizar tu comunicador" }, style = MaterialTheme.typography.headlineMedium)
        Text(when (language) { "en" -> "These choices are saved on this tablet and can be changed later."; "pt" -> "Estas escolhas ficam guardadas neste tablet."; else -> "Estas opciones se guardan en esta tablet y podrás cambiarlas más adelante." })
        OutlinedTextField(value = name, onValueChange = { name = it }, singleLine = true, label = { Text(when (language) { "en" -> "Name (optional)"; "pt" -> "Nome (opcional)"; else -> "Nombre (opcional)" }) }, modifier = Modifier.fillMaxWidth())
        Text(when (language) { "en" -> "Age"; "pt" -> "Idade"; else -> "Edad" }, style = MaterialTheme.typography.titleMedium)
        Row(verticalAlignment = Alignment.CenterVertically) {
            TextButton(onClick = { age = (age - 1).coerceAtLeast(2) }) { Text("−") }
            Text("$age", style = MaterialTheme.typography.titleLarge)
            TextButton(onClick = { age = (age + 1).coerceAtMost(18) }) { Text("+") }
        }
        Text(when (language) { "en" -> "Grammatical form"; "pt" -> "Forma gramatical"; else -> "Forma gramatical" }, style = MaterialTheme.typography.titleMedium)
        listOf(
            GrammaticalGender.FEMININE to when (language) { "en" -> "Feminine"; "pt" -> "Feminino"; else -> "Femenino" },
            GrammaticalGender.MASCULINE to when (language) { "en" -> "Masculine"; "pt" -> "Masculino"; else -> "Masculino" },
            GrammaticalGender.NEUTRAL to when (language) { "en" -> "Neutral / don't adapt"; "pt" -> "Neutro / não adaptar"; else -> "Neutro / no adaptar" }
        ).forEach { (value, label) ->
            Row(verticalAlignment = Alignment.CenterVertically) { RadioButton(selected = gender == value, onClick = { gender = value }); Text(label) }
        }
        Text(when (language) { "en" -> "App language"; "pt" -> "Idioma da aplicação"; else -> "Idioma de la aplicación" }, style = MaterialTheme.typography.titleMedium)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            listOf("es" to "Español", "pt" to "Português", "en" to "English").forEach { (code, label) ->
                FilterChip(selected = language == code, onClick = { language = code }, label = { Text(label) })
            }
        }
        Button(onClick = { onComplete(UserProfile(name, age, gender, language)) }, modifier = Modifier.fillMaxWidth()) {
            Text(when (language) { "en" -> "Save and continue"; "pt" -> "Guardar e continuar"; else -> "Guardar y continuar" })
        }
    }
}
