package com.katxarra.comunicador

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

data class CommunicationButton(
    val label: String,
    val speech: String = label
)

class MainActivity : ComponentActivity() {
    private lateinit var speechManager: SpeechManager
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        speechManager = SpeechManager(this)

        setContent {
            MaterialTheme {
                Surface(modifier = Modifier.fillMaxSize()) {
                    CommunicatorScreen(speechManager)
                }
            }
        }
    }

    override fun onDestroy() {
        speechManager.shutdown()
        super.onDestroy()
    }
}

@Composable
fun CommunicatorScreen(speechManager: SpeechManager) {
    var phrase by remember { mutableStateOf("") }

    val buttons = listOf(
        CommunicationButton("Quiero"),
        CommunicationButton("Comer"),
        CommunicationButton("Beber"),
        CommunicationButton("Baño"),
        CommunicationButton("Dormir"),
        CommunicationButton("Mamá"),
        CommunicationButton("Papá"),
        CommunicationButton("Feliz"),
        CommunicationButton("Triste"),
        CommunicationButton("Ayuda")
    )

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        Text(
            text = if (phrase.isBlank()) "Selecciona una palabra" else phrase,
            style = MaterialTheme.typography.headlineSmall.copy(fontSize = 26.sp),
            modifier = Modifier.fillMaxWidth()
        )

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Button(
                onClick = { phrase = "" },
                modifier = Modifier.weight(1f)
            ) {
                Text("Borrar")
            }

            Button(
                onClick = { speechManager.speak(phrase) },
                modifier = Modifier.weight(1f)
            ) {
                Text("🔊 Hablar")
            }
        }

        LazyVerticalGrid(
            columns = GridCells.Fixed(3),
            modifier = Modifier.fillMaxSize(),
            verticalArrangement = Arrangement.spacedBy(10.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            items(buttons) { button ->
                Button(
                    onClick = {
                        phrase = if (phrase.isBlank()) {
                            button.speech
                        } else {
                            phrase + " " + button.speech
                        }
                    }
                ) {
                    Text(button.label)
                }
            }
        }
    }
}
