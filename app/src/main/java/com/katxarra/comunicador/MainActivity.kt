package com.katxarra.comunicador

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.lazy.grid.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation

class MainActivity : ComponentActivity() {
    private lateinit var speechManager: SpeechManager
    private lateinit var boardStore: BoardStore
    private lateinit var grammarSettingsStore: GrammarSettingsStore
    private lateinit var securitySettingsStore: SecuritySettingsStore
    private lateinit var communicationSettingsStore: CommunicationSettingsStore

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        speechManager = SpeechManager(this)
        boardStore = BoardStore(this)
        grammarSettingsStore = GrammarSettingsStore(this)
        securitySettingsStore = SecuritySettingsStore(this)
        communicationSettingsStore = CommunicationSettingsStore(this)

        setContent {
            MaterialTheme {
                Surface(modifier = Modifier.fillMaxSize()) {
                    CommunicatorScreen(speechManager, boardStore, grammarSettingsStore, securitySettingsStore, communicationSettingsStore)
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
fun CommunicatorScreen(
    speechManager: SpeechManager,
    boardStore: BoardStore,
    grammarSettingsStore: GrammarSettingsStore,
    securitySettingsStore: SecuritySettingsStore,
    communicationSettingsStore: CommunicationSettingsStore
) {
    var phraseTokens by remember { mutableStateOf(emptyList<PhraseToken>()) }
    var navigation by remember { mutableStateOf(listOf("home")) }
    var boards by remember { mutableStateOf(boardStore.load()) }
    var editing by remember { mutableStateOf(false) }
    var showSettings by remember { mutableStateOf(false) }
    var showPinDialog by remember { mutableStateOf(false) }
    var pinError by remember { mutableStateOf(false) }
    var pinPurpose by remember { mutableStateOf("edit") }
    var showSpeechWarning by remember { mutableStateOf(false) }
    var grammarEnabled by remember { mutableStateOf(grammarSettingsStore.isGrammarEnabled()) }
    var columns by remember { mutableStateOf(communicationSettingsStore.columns()) }
    var speechRate by remember { mutableStateOf(communicationSettingsStore.speechRate()) }
    var volume by remember { mutableStateOf(communicationSettingsStore.volume()) }

    val boardId = navigation.last()
    val phrase = PhraseBuilder.render(phraseTokens, grammarEnabled)
    LaunchedEffect(speechRate) { speechManager.setSpeechRate(speechRate) }
    LaunchedEffect(volume) { speechManager.setVolume(volume) }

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
        showSettings = false
    }

    fun goBack() {
        if (navigation.size > 1) {
            navigation = navigation.dropLast(1)
        } else if (phraseTokens.isNotEmpty()) {
            phraseTokens = phraseTokens.dropLast(1)
        }
    }

    fun restoreBoards() {
        boardStore.reset()
        boards = boardStore.load()
        navigation = listOf("home")
        phraseTokens = emptyList()
        editing = false
    }

    if (showPinDialog) {
        PinDialog(
            error = pinError,
            onDismiss = { showPinDialog = false },
            onSubmit = { pin ->
                if (securitySettingsStore.verifyPin(pin)) {
                    showPinDialog = false
                    if (pinPurpose == "settings") showSettings = true else editing = true
                } else {
                    pinError = true
                }
            }
        )
    }

    if (showSpeechWarning) {
        AlertDialog(
            onDismissRequest = { showSpeechWarning = false },
            title = { Text("🔇 Voz no disponible") },
            text = {
                Text("No se ha detectado un motor de voz listo en este dispositivo. Abre Ajustes de Android → Sistema → Idiomas e introducción → Salida de texto a voz, instala una voz en español y selecciónala como motor predeterminado.")
            },
            confirmButton = {
                Button(onClick = { showSpeechWarning = false }) { Text("Entendido") }
            }
        )
    }

    if (showSettings) {
        SettingsScreen(
            grammarEnabled = grammarEnabled,
            onGrammarChanged = {
                grammarEnabled = it
                grammarSettingsStore.setGrammarEnabled(it)
            },
            securitySettingsStore = securitySettingsStore,
            columns = columns,
            onColumnsChanged = {
                columns = it
                communicationSettingsStore.setColumns(it)
            },
            speechRate = speechRate,
            onSpeechRateChanged = {
                speechRate = it
                communicationSettingsStore.setSpeechRate(it)
            },
            volume = volume,
            onVolumeChanged = {
                volume = it
                communicationSettingsStore.setVolume(it)
                speechManager.setVolume(it, applyToStream = true)
            },
            onRestoreBoards = ::restoreBoards,
            onBack = { showSettings = false }
        )
        return
    }

    Column(
        modifier = Modifier.fillMaxSize().background(Color(0xFF171717)).padding(10.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Surface(
            modifier = Modifier.fillMaxWidth(),
            color = Color.White,
            shape = RoundedCornerShape(14.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = if (editing) "Editar: " + board.title else phrase.ifBlank { board.title },
                    style = MaterialTheme.typography.headlineSmall.copy(fontSize = 24.sp),
                    modifier = Modifier.weight(1f),
                    color = Color.Black
                )
                if (!editing && phraseTokens.isNotEmpty()) {
                    TextButton(onClick = { phraseTokens = emptyList() }) {
                        Text("Borrar", color = Color.Black)
                    }
                }
            }
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            SmallTopButton("⌂ Inicio", onClick = { goHome() })
            SmallTopButton(
                text = when {
                    editing -> "✓ Listo"
                    navigation.size > 1 -> "← Atrás"
                    phraseTokens.isNotEmpty() -> "⌫ Deshacer"
                    else -> "← Atrás"
                },
                enabled = editing || navigation.size > 1 || phraseTokens.isNotEmpty(),
                onClick = { if (editing) editing = false else goBack() }
            )
            if (!editing) {
                SmallTopButton(
                    text = "🔊 Hablar",
                    enabled = phrase.isNotBlank(),
                    onClick = {
                        if (!speechManager.isReady()) {
                            showSpeechWarning = true
                        } else {
                            speechManager.speak(phrase)
                        }
                    }
                )
            }
        }

        if (editing) {
            BoardEditor(
                board = board,
                onBoardChanged = ::updateBoard,
                modifier = Modifier.weight(1f)
            )
        } else {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.End
            ) {
                TextButton(onClick = {
                    if (securitySettingsStore.isLockEnabled() && securitySettingsStore.hasPin()) {
                        pinPurpose = "settings"
                        pinError = false
                        showPinDialog = true
                    } else {
                        showSettings = true
                    }
                }) { Text("⚙️", color = Color.White, fontSize = 22.sp) }
                TextButton(onClick = {
                    if (securitySettingsStore.isLockEnabled() && securitySettingsStore.hasPin()) {
                        pinError = false
                        showPinDialog = true
                    } else {
                        editing = true
                    }
                }) { Text("✏️", color = Color.White, fontSize = 22.sp) }
            }

            LazyVerticalGrid(
                columns = GridCells.Fixed(columns),
                modifier = Modifier.fillMaxWidth().weight(1f),
                verticalArrangement = Arrangement.spacedBy(6.dp),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                items(board.buttons, key = { it.id }) { button ->
                    Surface(
                        modifier = Modifier.fillMaxWidth().clickable(role = Role.Button) {
                            if (button.targetBoardId != null) {
                                navigation = navigation + button.targetBoardId
                            } else {
                                val pronounContext = mapOf(
                                    "pronoun_i" to (1 to 1),
                                    "pronoun_you" to (2 to 1),
                                    "pronoun_he" to (3 to 1),
                                    "pronoun_she" to (3 to 1),
                                    "pronoun_we" to (1 to 2),
                                    "pronoun_you_plural" to (2 to 2),
                                    "pronoun_they" to (3 to 2)
                                )[button.id]

                                if (pronounContext != null) {
                                    phraseTokens = phraseTokens.filterNot { it.type == WordType.PRONOUN } +
                                        PhraseToken(
                                            id = button.id,
                                            text = button.speech,
                                            type = WordType.PRONOUN,
                                            person = pronounContext.first,
                                            number = pronounContext.second
                                        )
                                } else {
                                    val type = if (button.id in setOf(
                                        "want_action", "eat", "drink_action", "go", "sleep_action",
                                        "have_action", "make_action", "need_action", "can_action",
                                        "see_action", "stop"
                                    )) WordType.VERB else WordType.WORD

                                    phraseTokens = phraseTokens + PhraseToken(
                                        id = button.id,
                                        text = button.speech,
                                        lemma = button.speech,
                                        type = type
                                    )
                                }
                            }
                        },
                        color = buttonColor(button),
                        shape = RoundedCornerShape(10.dp)
                    ) {
                        Column(
                            modifier = Modifier.fillMaxWidth().padding(4.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.Center
                        ) {
                            ButtonVisual(button = button, modifier = Modifier.size(52.dp))
                            Text(button.label, fontSize = 14.sp, color = Color.Black, maxLines = 1)
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun SettingsScreen(
    grammarEnabled: Boolean,
    onGrammarChanged: (Boolean) -> Unit,
    securitySettingsStore: SecuritySettingsStore,
    columns: Int,
    onColumnsChanged: (Int) -> Unit,
    speechRate: Float,
    onSpeechRateChanged: (Float) -> Unit,
    volume: Float,
    onVolumeChanged: (Float) -> Unit,
    onRestoreBoards: () -> Unit,
    onBack: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(20.dp)
            .verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        Text("⚙️ Ajustes", style = MaterialTheme.typography.headlineMedium)

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text("Gramática")
                Text(
                    "Adapta algunos verbos automáticamente al hablar.",
                    style = MaterialTheme.typography.bodyMedium
                )
            }
            Switch(checked = grammarEnabled, onCheckedChange = onGrammarChanged)
        }

        Text(
            "La gramática es opcional. Desactívala para que los botones utilicen exactamente el texto configurado.",
            style = MaterialTheme.typography.bodySmall
        )

        var lockEnabled by remember { mutableStateOf(securitySettingsStore.isLockEnabled()) }
        var newPin by remember { mutableStateOf("") }

        HorizontalDivider()

        VisualSettings(
            columns = columns,
            onColumnsChanged = onColumnsChanged,
            speechRate = speechRate,
            onSpeechRateChanged = onSpeechRateChanged,
            volume = volume,
            onVolumeChanged = onVolumeChanged
        )

        HorizontalDivider()

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text("🔒 Bloqueo para niños")
                Text(
                    "Impide entrar en edición sin el PIN de adulto.",
                    style = MaterialTheme.typography.bodyMedium
                )
            }
            Switch(
                checked = lockEnabled,
                onCheckedChange = {
                    lockEnabled = it
                    securitySettingsStore.setLockEnabled(it)
                }
            )
        }

        OutlinedTextField(
            value = newPin,
            onValueChange = { value ->
                if (value.length <= 8 && value.all { it.isDigit() }) newPin = value
            },
            label = { Text("PIN de adulto") },
            supportingText = { Text("Mínimo 4 dígitos") },
            singleLine = true,
            visualTransformation = PasswordVisualTransformation(),
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword),
            enabled = lockEnabled,
            modifier = Modifier.fillMaxWidth()
        )

        Button(
            onClick = {
                securitySettingsStore.setPin(newPin)
                newPin = ""
            },
            enabled = lockEnabled && newPin.length >= 4,
            modifier = Modifier.fillMaxWidth()
        ) {
            Text("Guardar PIN")
        }

        HorizontalDivider()

        var showRestoreConfirm by remember { mutableStateOf(false) }

        Button(
            onClick = { showRestoreConfirm = true },
            modifier = Modifier.fillMaxWidth()
        ) {
            Text("♻️ Restaurar tableros originales")
        }

        if (showRestoreConfirm) {
            AlertDialog(
                onDismissRequest = { showRestoreConfirm = false },
                title = { Text("Restaurar tableros") },
                text = {
                    Text("Se descartarán todos los cambios y se recuperarán los tableros de fábrica. Esta acción no se puede deshacer.")
                },
                confirmButton = {
                    Button(onClick = {
                        onRestoreBoards()
                        showRestoreConfirm = false
                    }) { Text("Restaurar") }
                },
                dismissButton = {
                    Button(onClick = { showRestoreConfirm = false }) { Text("Cancelar") }
                }
            )
        }

        Button(onClick = onBack, modifier = Modifier.fillMaxWidth()) {
            Text("← Volver")
        }
    }
}


@Composable
fun PinDialog(
    error: Boolean,
    onDismiss: () -> Unit,
    onSubmit: (String) -> Unit
) {
    var pin by remember { mutableStateOf("") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("🔒 Modo protegido") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Introduce el PIN de adulto para editar el comunicador.")
                OutlinedTextField(
                    value = pin,
                    onValueChange = { value ->
                        if (value.length <= 8 && value.all { it.isDigit() }) pin = value
                    },
                    label = { Text("PIN") },
                    singleLine = true,
                    visualTransformation = PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword)
                )
                if (error) Text("PIN incorrecto.")
            }
        },
        confirmButton = {
            Button(onClick = { onSubmit(pin) }, enabled = pin.length >= 4) {
                Text("Desbloquear")
            }
        },
        dismissButton = {
            Button(onClick = onDismiss) { Text("Cancelar") }
        }
    )
}


@Composable
private fun SmallTopButton(
    text: String,
    enabled: Boolean = true,
    onClick: () -> Unit
) {
    TextButton(onClick = onClick, enabled = enabled) {
        Text(text, color = if (enabled) Color.White else Color.Gray, fontSize = 14.sp)
    }
}

private fun buttonColor(button: CommunicationButton): Color = when {
    button.id.startsWith("pronoun_") -> Color(0xFFFFE46B)
    button.id in setOf(
        "want_action", "have_action", "make_action", "go", "eat",
        "drink_action", "need_action", "can_action", "see_action", "stop"
    ) -> Color(0xFFF2A6E8)
    button.id in setOf(
        "yes", "no", "more", "less", "here", "there",
        "happy", "sad", "angry", "tired"
    ) -> Color(0xFF91D5F5)
    button.id in setOf("home_place", "school", "bathroom", "water") -> Color(0xFF9BE77D)
    button.id in setOf("apple", "food") -> Color(0xFFFFC56B)
    else -> Color(0xFFF2E7D5)
}
