package com.katxarra.comunicador

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class MainActivity : ComponentActivity() {
    private lateinit var speechManager: SpeechManager
    private lateinit var boardStore: BoardStore

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        speechManager = SpeechManager(this)
        boardStore = BoardStore(this)

        setContent {
            MaterialTheme {
                Surface(modifier = Modifier.fillMaxSize()) {
                    CommunicatorScreen(speechManager, boardStore)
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
fun CommunicatorScreen(speechManager: SpeechManager, boardStore: BoardStore) {
    var phrase by remember { mutableStateOf("") }
    var navigation by remember { mutableStateOf(listOf("home")) }
    var boards by remember { mutableStateOf(boardStore.load()) }
    var editing by remember { mutableStateOf(false) }

    val boardId = navigation.last()
    val board = boards.firstOrNull { it.id == boardId }
        ?: boards.firstOrNull { it.id == "home" }
        ?: DefaultBoards.all.first()

    fun updateBoard(updated: CommunicationBoard) {
        boards = boards.map { if (it.id == updated.id) updated else it }
        boardStore.save(boards)
    }

    fun goHome() {
        navigation = listOf("home")
        editing = false
    }

    fun goBack() {
        if (navigation.size > 1) {
            navigation = navigation.dropLast(1)
        } else {
            phrase = ""
        }
    }

    Column(
        modifier = Modifier.fillMaxSize().padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        Text(
            text = if (editing) "Editar: " + board.title
            else phrase.ifBlank { board.title },
            style = MaterialTheme.typography.headlineSmall.copy(fontSize = 26.sp),
            modifier = Modifier.fillMaxWidth()
        )

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Button(
                onClick = { goHome() },
                modifier = Modifier.weight(1f)
            ) {
                Text("🏠 Inicio")
            }

            Button(
                onClick = { if (editing) editing = false else goBack() },
                modifier = Modifier.weight(1f)
            ) {
                Text(if (editing) "✓ Listo" else "← Atrás")
            }

            Button(
                onClick = {
                    if (editing) editing = false else speechManager.speak(phrase)
                },
                enabled = editing || phrase.isNotBlank(),
                modifier = Modifier.weight(1f)
            ) {
                Text(if (editing) "✓ Listo" else "🔊 Hablar")
            }
        }

        if (editing) {
            BoardEditor(board = board, onBoardChanged = ::updateBoard)
        } else {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.End
            ) {
                Button(onClick = { editing = true }) {
                    Text("✏️ Editar")
                }
            }

            LazyVerticalGrid(
                columns = GridCells.Fixed(3),
                modifier = Modifier.fillMaxSize(),
                verticalArrangement = Arrangement.spacedBy(10.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                items(board.buttons, key = { it.id }) { button ->
                    Button(
                        onClick = {
                            if (button.targetBoardId != null) {
                                navigation = navigation + button.targetBoardId
                            } else {
                                phrase = if (phrase.isBlank()) button.speech
                                else phrase + " " + button.speech
                            }
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(
                            text = button.icon + "\n" + button.label,
                            fontSize = 17.sp
                        )
                    }
                }
            }
        }
    }
}
