package com.katxarra.comunicador

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun LicenseScreen(
    licenseManager: LicenseManager,
    analyticsStore: AacAnalyticsStore,
    onBack: () -> Unit
) {
    var currentTier by remember { mutableStateOf(licenseManager.getTier()) }
    var showSuccessDialog by remember { mutableStateOf(false) }

    Surface(
        modifier = Modifier.fillMaxSize(),
        color = Color(0xFF171717)
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(20.dp)
                .verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            Text("💎 Licencia y Estadísticas Ziovo", style = MaterialTheme.typography.headlineMedium, color = Color.White)

            Card(
                modifier = Modifier.fillMaxWidth(),
                colors = CardDefaults.cardColors(containerColor = Color(0xFF2D2D2D))
            ) {
                Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("Estado actual:", color = Color.LightGray, fontSize = 14.sp)
                    Text(currentTier.title, color = Color.Yellow, fontSize = 20.sp, fontWeight = FontWeight.Bold)

                    if (currentTier == LicenseTier.START) {
                        Spacer(modifier = Modifier.height(8.dp))
                        Button(
                            onClick = {
                                licenseManager.setTier(LicenseTier.FAMILY)
                                currentTier = LicenseTier.FAMILY
                                showSuccessDialog = true
                            },
                            modifier = Modifier.fillMaxWidth(),
                            colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF4CAF50))
                        ) {
                            Text("⭐ Desbloquear Ziovo Family (59,99 € - Pago Único)", fontWeight = FontWeight.Bold)
                        }
                    } else {
                        Text("✅ Licencia familiar vitalicia activada en este dispositivo.", color = Color.Green, fontSize = 14.sp)
                    }
                }
            }

            Card(
                modifier = Modifier.fillMaxWidth(),
                colors = CardDefaults.cardColors(containerColor = Color(0xFF2D2D2D))
            ) {
                Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("📊 Estadísticas de Comunicación (Terapeuta / Familia)", color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
                    Text(analyticsStore.getUsageSummary(), color = Color.LightGray, fontSize = 14.sp)
                }
            }

            Button(onClick = onBack, modifier = Modifier.fillMaxWidth()) {
                Text("← Volver a Ajustes")
            }
        }
    }

    if (showSuccessDialog) {
        AlertDialog(
            onDismissRequest = { showSuccessDialog = false },
            title = { Text("🎉 ¡Licencia Activada!") },
            text = { Text("Gracias por adquirir Ziovo Family. Ahora disfrutas de acceso ilimitado a todas las funciones avanzadas, respaldos y soporte prioritario.") },
            confirmButton = {
                Button(onClick = { showSuccessDialog = false }) { Text("¡Genial!") }
            }
        )
    }
}
