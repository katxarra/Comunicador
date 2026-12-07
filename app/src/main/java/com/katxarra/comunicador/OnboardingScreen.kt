package com.katxarra.comunicador

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun OnboardingScreen(
    currentProfile: UserProfile,
    onSaveProfile: (UserProfile) -> Unit
) {
    var name by remember { mutableStateOf(currentProfile.userName) }
    var ageText by remember { mutableStateOf(currentProfile.age.toString()) }
    var selectedGender by remember { mutableStateOf(currentProfile.gender) }
    var selectedLanguage by remember { mutableStateOf(currentProfile.language) }

    Surface(
        modifier = Modifier.fillMaxSize(),
        color = Color(0xFF1E1E1E)
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(24.dp)
                .verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(20.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text(
                text = "👋 Bienvenido a Ziovo",
                fontSize = 28.sp,
                fontWeight = FontWeight.Bold,
                color = Color.White
            )

            Text(
                text = "Configura el perfil inicial para personalizar la experiencia de comunicación, el género gramatical y el idioma.",
                fontSize = 15.sp,
                color = Color.LightGray
            )

            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(16.dp),
                colors = CardDefaults.cardColors(containerColor = Color(0xFF2D2D2D))
            ) {
                Column(
                    modifier = Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(16.dp)
                ) {
                    Text("👤 Nombre de la persona usuaria", color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
                    OutlinedTextField(
                        value = name,
                        onValueChange = { name = it },
                        label = { Text("Nombre") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )

                    Text("🎂 Edad", color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
                    OutlinedTextField(
                        value = ageText,
                        onValueChange = { if (it.all { char -> char.isDigit() }) ageText = it },
                        label = { Text("Edad (años)") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )

                    Text("🚻 Género gramatical", color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
                    Text(
                        "Adapta las expresiones de la app (ej: 'Estoy contento' / 'Eu sou linda').",
                        fontSize = 13.sp,
                        color = Color.Gray
                    )
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        UserGender.entries.forEach { gender ->
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                RadioButton(
                                    selected = selectedGender == gender,
                                    onClick = { selectedGender = gender }
                                )
                                Text(
                                    text = gender.getLabel(selectedLanguage),
                                    color = Color.White,
                                    modifier = Modifier.padding(start = 8.dp)
                                )
                            }
                        }
                    }

                    HorizontalDivider(color = Color.Gray)

                    Text("🌐 Idioma de comunicación", color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        AppLanguage.entries.forEach { lang ->
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                RadioButton(
                                    selected = selectedLanguage == lang,
                                    onClick = { selectedLanguage = lang }
                                )
                                Text(
                                    text = lang.label,
                                    color = Color.White,
                                    modifier = Modifier.padding(start = 8.dp)
                                )
                            }
                        }
                    }
                }
            }

            Button(
                onClick = {
                    val age = ageText.toIntOrNull() ?: 8
                    onSaveProfile(
                        UserProfile(
                            userName = name.ifBlank { "Usuario" },
                            age = age,
                            gender = selectedGender,
                            language = selectedLanguage,
                            isCompleted = true
                        )
                    )
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp),
                shape = RoundedCornerShape(12.dp)
            ) {
                Text("🚀 Comenzar a usar Ziovo", fontSize = 18.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}
