package com.katxarra.comunicador

import android.os.Bundle
import android.net.Uri
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch
import kotlinx.coroutines.delay
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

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
    var boards by remember { mutableStateOf(DefaultBoards.all) }
    var boardsLoaded by remember { mutableStateOf(false) }
    var storageError by remember { mutableStateOf(false) }
    val coroutineScope = rememberCoroutineScope()
    // Serialize Room writes so rapid edits cannot finish out of order.
    val boardSaveMutex = remember { Mutex() }
    var editing by remember { mutableStateOf(false) }
    var showSettings by remember { mutableStateOf(false) }
    var pendingBackupBoards by remember { mutableStateOf<List<CommunicationBoard>?>(null) }
    var backupMessage by remember { mutableStateOf<String?>(null) }
    val context = LocalContext.current
    val backupManager = remember(context) { BoardBackupManager(context) }
    var showPinDialog by remember { mutableStateOf(false) }
    var pinError by remember { mutableStateOf(false) }
    var pinPurpose by remember { mutableStateOf("edit") }
    var showSpeechWarning by remember { mutableStateOf(false) }
    var showTextComposer by remember { mutableStateOf(false) }
    var typedSpeechText by remember { mutableStateOf("") }
    var showToolsPanel by remember { mutableStateOf(false) }
    var showAlphabetKeyboard by remember { mutableStateOf(false) }
    var showSearchDialog by remember { mutableStateOf(false) }
    var recentWords by remember { mutableStateOf(emptyList<String>()) }
    var grammarEnabled by remember { mutableStateOf(grammarSettingsStore.isGrammarEnabled()) }
    var columns by remember { mutableStateOf(communicationSettingsStore.columns()) }
    var speechRate by remember { mutableStateOf(communicationSettingsStore.speechRate()) }
    var volume by remember { mutableStateOf(communicationSettingsStore.volume()) }
    var voiceId by remember { mutableStateOf(communicationSettingsStore.voiceId()) }
    var language by remember { mutableStateOf(communicationSettingsStore.language()) }
    val profileStore = remember(context) { UserProfileStore(context) }
    var userProfile by remember { mutableStateOf(profileStore.load()) }
    val speechStatus by speechManager.status.collectAsState()
    val speechError by speechManager.playbackError.collectAsState()

    LaunchedEffect(speechError) {
        if (speechError != null) showSpeechWarning = true
    }

    LaunchedEffect(boardStore) {
        boards = runCatching { boardStore.load() }.getOrElse {
            storageError = true
            DefaultBoards.all
        }
        boardsLoaded = true
    }
    LaunchedEffect(language) { speechManager.setLanguage(language) }
    LaunchedEffect(speechRate) { speechManager.setSpeechRate(speechRate) }
    LaunchedEffect(volume) { speechManager.setVolume(volume) }
    LaunchedEffect(voiceId) { speechManager.setSpeakerId(voiceId) }

    if (!boardsLoaded) {
        Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            CircularProgressIndicator()
        }
        return
    }

    if (userProfile == null) {
        ProfileSetupScreen(initialLanguage = language) { profile ->
            profileStore.save(profile)
            userProfile = profile
            language = profile.language
            communicationSettingsStore.setLanguage(profile.language)
        }
        return
    }

    val boardId = navigation.last()
    val phrase = PhraseBuilder.render(phraseTokens, grammarEnabled, userProfile?.gender ?: GrammaticalGender.NEUTRAL, language)

    // Start preparing as soon as the phrase changes. Preparation runs on
    // the speech worker in the background, overlapping the user's next action.
    LaunchedEffect(phrase, speechStatus) {
        if (speechStatus == SpeechStatus.READY && phrase.isNotBlank()) {
            speechManager.prepare(phrase)
        }
    }

    val board = boards.firstOrNull { it.id == boardId }
        ?: boards.firstOrNull { it.id == "home" }
        ?: DefaultBoards.all.first()
    val boardForUi = board.localized(language).let { current ->
        val gender = userProfile?.gender ?: GrammaticalGender.NEUTRAL
        current.copy(buttons = current.buttons.map { button -> button.withProfileGender(gender, language) })
    }

    fun updateBoards(updatedBoards: List<CommunicationBoard>) {
        boards = updatedBoards
        val validNavigation = navigation.takeWhile { id -> updatedBoards.any { it.id == id } }
        navigation = validNavigation.ifEmpty { listOf("home") }
        coroutineScope.launch {
            if (runCatching { boardSaveMutex.withLock { boardStore.save(updatedBoards) } }.isFailure) {
                storageError = true
            }
        }
    }

    fun updateBoard(updated: CommunicationBoard) {
        updateBoards(boards.map { if (it.id == updated.id) updated else it })
    }

    val exportBackupLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.CreateDocument("application/zip")
    ) { uri: Uri? ->
        if (uri != null) coroutineScope.launch {
            runCatching {
                context.contentResolver.openOutputStream(uri)?.use { backupManager.export(boards, it) }
                    ?: error("No se pudo crear el archivo de copia")
            }.onSuccess { backupMessage = "Copia de seguridad creada correctamente." }
                .onFailure { backupMessage = "No se pudo crear la copia: ${it.message ?: "error desconocido"}" }
        }
    }
    val importBackupLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri: Uri? ->
        if (uri != null) coroutineScope.launch {
            runCatching {
                context.contentResolver.openInputStream(uri)?.use { backupManager.importBackup(it) }
                    ?: error("No se pudo abrir el archivo seleccionado")
            }.onSuccess { pendingBackupBoards = it }
                .onFailure { backupMessage = "No se pudo leer la copia: ${it.message ?: "archivo no válido"}" }
        }
    }

    fun goHome() {
        navigation = listOf("home")
        editing = false
        showSettings = false
    }

    fun goBack() {
        if (navigation.size > 1) navigation = navigation.dropLast(1)
        else phraseTokens = emptyList()
    }

    fun restoreBoards() {
        coroutineScope.launch {
            runCatching {
                boardSaveMutex.withLock {
                    boardStore.reset()
                    boardStore.load()
                }
            }.onSuccess { restored ->
                boards = restored
                navigation = listOf("home")
                phraseTokens = emptyList()
                editing = false
            }.onFailure {
                storageError = true
            }
        }
    }

    if (showPinDialog) {
        PinDialog(
            error = pinError,
            language = language,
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

    if (pendingBackupBoards != null) {
        AlertDialog(
            onDismissRequest = { pendingBackupBoards = null },
            title = { Text(when (language) { "en" -> "Import backup"; "pt" -> "Importar cópia de segurança"; else -> "Importar copia de seguridad" }) },
            text = { Text(when (language) { "en" -> "All current boards will be replaced by the ${pendingBackupBoards!!.size} boards in this backup. This action cannot be undone."; "pt" -> "Todos os tabuleiros atuais serão substituídos pelos ${pendingBackupBoards!!.size} tabuleiros desta cópia. Esta ação não pode ser anulada."; else -> "Se sustituirán todos los tableros actuales por los ${pendingBackupBoards!!.size} tableros de la copia. Esta acción no se puede deshacer." }) },
            confirmButton = {
                Button(onClick = {
                    val imported = pendingBackupBoards!!
                    pendingBackupBoards = null
                    coroutineScope.launch {
                        runCatching { boardSaveMutex.withLock { boardStore.save(imported) } }
                            .onSuccess {
                                boards = imported
                                navigation = listOf("home")
                                phraseTokens = emptyList()
                                editing = false
                                backupMessage = "Copia importada correctamente."
                            }
                            .onFailure { backupMessage = "No se pudo importar la copia: ${it.message ?: "error de almacenamiento"}" }
                    }
                }) { Text("Importar y sustituir") }
            },
            dismissButton = {
                TextButton(onClick = { pendingBackupBoards = null }) { Text(when (language) { "en" -> "Cancel"; "pt" -> "Cancelar"; else -> "Cancelar" }) }
            }
        )
    }

    if (storageError) {
        AlertDialog(
            onDismissRequest = { storageError = false },
            title = { Text("Error de almacenamiento") },
            text = {
                Text("No se han podido guardar o cargar los tableros. Los datos antiguos se conservan para intentar recuperarlos.")
            },
            confirmButton = {
                Button(onClick = { storageError = false }) { Text("Entendido") }
            }
        )
    }


    if (showSearchDialog) {
        var query by remember { mutableStateOf("") }
        AlertDialog(
            onDismissRequest = { showSearchDialog = false },
            title = { Text(when (language) { "en" -> "Search vocabulary"; "pt" -> "Pesquisar vocabulário"; else -> "Buscar vocabulario" }) },
            text = {
                OutlinedTextField(
                    value = query,
                    onValueChange = { query = it },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text(when (language) { "en" -> "Word"; "pt" -> "Palavra"; else -> "Palabra" }) },
                    singleLine = true
                )
            },
            confirmButton = {
                TextButton(onClick = {
                    val target = boards.asSequence().flatMap { it.buttons.asSequence() }
                        .firstOrNull { it.label.contains(query, true) || it.speech.contains(query, true) }
                    if (target != null) {
                        if (target.targetBoardId != null) navigation = navigation + target.targetBoardId
                        else phraseTokens = phraseTokens + PhraseToken(id = target.id, text = target.speech, lemma = target.speech, type = WordType.WORD)
                    }
                    showSearchDialog = false
                }, enabled = query.isNotBlank()) { Text(when (language) { "en" -> "Find"; "pt" -> "Procurar"; else -> "Buscar" }) }
            },
            dismissButton = { TextButton(onClick = { showSearchDialog = false }) { Text(when (language) { "en" -> "Cancel"; "pt" -> "Cancelar"; else -> "Cancelar" }) } }
        )
    }

    if (showTextComposer) {
        AlertDialog(
            onDismissRequest = { showTextComposer = false },
            title = { Text(when (language) { "en" -> "Write a message"; "pt" -> "Escrever uma mensagem"; else -> "Escribe un mensaje" }) },
            text = {
                OutlinedTextField(
                    value = typedSpeechText,
                    onValueChange = { typedSpeechText = it },
                    modifier = Modifier.fillMaxWidth(),
                    minLines = 4,
                    maxLines = 8,
                    placeholder = {
                        Text(when (language) { "en" -> "Type anything you want the communicator to say…"; "pt" -> "Escreva o que pretende que o comunicador diga…"; else -> "Escribe lo que quieras que diga el comunicador…" })
                    },
                    label = { Text(when (language) { "en" -> "Message"; "pt" -> "Mensagem"; else -> "Mensaje" }) }
                )
            },
            confirmButton = {
                Button(
                    onClick = {
                        if (speechManager.isReady() && typedSpeechText.isNotBlank()) {
                            speechManager.speak(typedSpeechText)
                            showTextComposer = false
                        } else if (!speechManager.isReady()) {
                            showTextComposer = false
                            showSpeechWarning = true
                        }
                    },
                    enabled = typedSpeechText.isNotBlank()
                ) {
                    Text(when (language) { "en" -> "SPEAK"; "pt" -> "FALAR"; else -> "HABLAR" })
                }
            },
            dismissButton = {
                TextButton(onClick = { showTextComposer = false }) {
                    Text(when (language) { "en" -> "Cancel"; "pt" -> "Cancelar"; else -> "Cancelar" })
                }
            }
        )
    }

    if (showSpeechWarning) {
        AlertDialog(
            onDismissRequest = { showSpeechWarning = false },
            title = {
                Text(
                    if (speechStatus == SpeechStatus.LOADING) {
                        "🔊 Preparando voz neuronal"
                    } else {
                        "🔇 Voz neuronal no disponible"
                    }
                )
            },
            text = {
                Text(
                    speechError
                        ?: speechManager.getInitializationError()?.let { error ->
                            "No se pudo iniciar la voz neuronal local. Detalle: $error"
                        } ?: "La voz neuronal se está cargando. Espera unos segundos y vuelve a intentarlo. No necesita instalar voces de Android ni conexión a Internet."
                )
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
            communicationSettingsStore = communicationSettingsStore,
            language = language,
            voiceId = voiceId,
            onPreviewVoice = { previewVoiceId ->
                speechManager.setSpeakerId(previewVoiceId)
                val previewText = when (language) {
                    "en" -> "Hello. This is my voice. I can communicate with you."
                    "pt" -> "Olá. Esta é a minha voz. Posso comunicar contigo."
                    else -> "Hola. Esta es mi voz. Puedo comunicarme contigo."
                }
                speechManager.speak(previewText)
            },
            onVoiceIdChanged = {
                voiceId = it
                communicationSettingsStore.setVoiceId(it)
                speechManager.setSpeakerId(it)
            },
            volume = volume,
            onVolumeChanged = {
                volume = it
                communicationSettingsStore.setVolume(it)
                speechManager.setVolume(it)
            },
            onRestoreBoards = ::restoreBoards,
            onExportBackup = { exportBackupLauncher.launch("comunicador-copia.zip") },
            onImportBackup = { importBackupLauncher.launch(arrayOf("application/zip", "application/octet-stream")) },
            backupMessage = backupMessage,
            onClearBackupMessage = { backupMessage = null },
            onBack = { showSettings = false }
        )
        return
    }

    Column(
        modifier = Modifier.fillMaxSize().background(Color(0xFFF3F2EE)).safeDrawingPadding().padding(10.dp),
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
                    text = if (editing) (if (language == "en") "Edit: " else "Editar: ") + boardForUi.title else phrase.ifBlank { boardForUi.title },
                    style = MaterialTheme.typography.headlineSmall.copy(fontSize = 24.sp),
                    modifier = Modifier.weight(1f),
                    color = Color.Black
                )
                TextButton(onClick = {
                    language = when (language) { "es" -> "en"; "en" -> "pt"; else -> "es" }
                    communicationSettingsStore.setLanguage(language)
                }) {
                    Text(when (language) { "es" -> "ES  |  EN  |  PT"; "en" -> "EN  |  PT  |  ES"; else -> "PT  |  ES  |  EN" }, color = Color.Black, fontSize = 13.sp)
                }
                Text(
                    when (speechStatus) {
                        SpeechStatus.LOADING -> "⏳"
                        SpeechStatus.READY -> "🔊"
                        SpeechStatus.ERROR -> "🔇"
                    },
                    fontSize = 28.sp
                )
            }
        }

        Surface(
            modifier = Modifier.fillMaxWidth(),
            color = Color.White,
            shape = RoundedCornerShape(12.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(horizontal = 4.dp, vertical = 2.dp),
                horizontalArrangement = Arrangement.SpaceEvenly,
                verticalAlignment = Alignment.CenterVertically
            ) {
                SmallTopButton(when (language) { "en" -> "⌂ Home"; "pt" -> "⌂ Início"; else -> "⌂ Inicio" }, onClick = { goHome() })
                SmallTopButton(if (editing) "✓ Done" else "← Back", onClick = { if (editing) editing = false else goBack() })
                if (!editing) {
                    SmallTopButton("⌨ " + when (language) { "en" -> "Type"; "pt" -> "Escrever"; else -> "Escribir" }, onClick = { showAlphabetKeyboard = !showAlphabetKeyboard; showToolsPanel = false })
                    SmallTopButton("⋯", onClick = { showToolsPanel = !showToolsPanel; showAlphabetKeyboard = false })
                }
                SmallTopButton("⚙", onClick = {
                    if (securitySettingsStore.isLockEnabled() && securitySettingsStore.hasPin()) {
                        pinPurpose = "settings"; pinError = false; showPinDialog = true
                    } else showSettings = true
                })
                SmallTopButton("✏", onClick = {
                    if (securitySettingsStore.isLockEnabled() && securitySettingsStore.hasPin()) {
                        pinError = false; showPinDialog = true
                    } else editing = !editing
                })
            }
        }

        if (!editing) {
            AacPhraseBar(
                tokens = phraseTokens,
                language = language,
                onRemove = { index ->
                    phraseTokens = phraseTokens.filterIndexed { tokenIndex, _ -> tokenIndex != index }
                },
                onClear = { phraseTokens = emptyList() },
                onSpeak = {
                    if (!speechManager.isReady()) showSpeechWarning = true
                    else speechManager.speak(phrase)
                },
                onStop = { speechManager.stop() }
            )
            if (showToolsPanel) {
                AacToolsPanel(
                    language = language,
                    onSearch = { showSearchDialog = true; showToolsPanel = false },
                    onKeyboard = { showAlphabetKeyboard = true; showToolsPanel = false },
                    onRecents = {
                        typedSpeechText = recentWords.take(12).joinToString(" · ")
                        showTextComposer = true
                        showToolsPanel = false
                    },
                    onVolume = { level ->
                        volume = level
                        communicationSettingsStore.setVolume(level)
                        speechManager.setVolume(level)
                    },
                    onClose = { showToolsPanel = false },
                    onLanguage = {
                        language = when (language) { "es" -> "en"; "en" -> "pt"; else -> "es" }
                        communicationSettingsStore.setLanguage(language)
                        showToolsPanel = false
                    }
                )
            }
            if (showAlphabetKeyboard) {
                AacAlphabetKeyboard(
                    value = typedSpeechText,
                    language = language,
                    onValueChange = { typedSpeechText = it },
                    onSpeak = {
                        if (typedSpeechText.isNotBlank() && speechManager.isReady()) {
                            speechManager.speak(typedSpeechText)
                            typedSpeechText = ""
                        } else if (!speechManager.isReady()) showSpeechWarning = true
                    }
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                    Button(onClick = { typedSpeechText = typedSpeechText.dropLast(1) }, modifier = Modifier.weight(1f)) { Text("⌫") }
                    Button(onClick = {
                        if (typedSpeechText.isNotBlank()) {
                            phraseTokens = phraseTokens + PhraseToken(id = "typed-" + phraseTokens.size, text = typedSpeechText.trim(), lemma = typedSpeechText.trim(), type = WordType.WORD)
                            typedSpeechText = ""
                        }
                    }, modifier = Modifier.weight(1f), enabled = typedSpeechText.isNotBlank()) { Text(when (language) { "en" -> "Add to phrase"; "pt" -> "Adicionar"; else -> "Añadir" }) }
                    Button(onClick = {
                        if (typedSpeechText.isNotBlank() && speechManager.isReady()) speechManager.speak(typedSpeechText)
                        else if (!speechManager.isReady()) showSpeechWarning = true
                    }, modifier = Modifier.weight(1f), enabled = typedSpeechText.isNotBlank()) { Text(when (language) { "en" -> "Speak"; "pt" -> "Falar"; else -> "Hablar" }) }
                }
            }
        }
        if (editing) {
            Column(
                modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                CategoryManager(
                    boards = boards,
                    parentBoardId = board.id,
                    onBoardsChanged = ::updateBoards,
                    onOpenCategory = { categoryId -> navigation = navigation + categoryId },
                    language = language
                )
                HorizontalDivider(color = Color.DarkGray)
                BoardEditor(board = board, onBoardChanged = ::updateBoard, language = language)
            }
        } else {
            AacBoardLayout(
                board = boardForUi,
                preferredColumns = columns,
                language = language,
                onButtonClick = { button ->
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
                            recentWords = (listOf(button.speech) + recentWords.filterNot { it == button.speech }).take(30)
                        }
                    }
                }
            )
            }
        }
    }

@Composable
fun SettingsScreen(
    grammarEnabled: Boolean,
    language: String,
    voiceId: Int,
    onPreviewVoice: (Int) -> Unit,
    onVoiceIdChanged: (Int) -> Unit,
    onGrammarChanged: (Boolean) -> Unit,
    securitySettingsStore: SecuritySettingsStore,
    communicationSettingsStore: CommunicationSettingsStore,
    volume: Float,
    onVolumeChanged: (Float) -> Unit,
    onRestoreBoards: () -> Unit,
    onExportBackup: () -> Unit,
    onImportBackup: () -> Unit,
    backupMessage: String?,
    onClearBackupMessage: () -> Unit,
    onBack: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(20.dp)
            .verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        Text(when (language) { "en" -> "⚙️ Settings"; "pt" -> "⚙️ Definições"; else -> "⚙️ Ajustes" }, style = MaterialTheme.typography.headlineMedium)

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(when (language) { "en" -> "Grammar"; "pt" -> "Gramática"; else -> "Gramática" })
                Text(
                    when (language) { "en" -> "Automatically adjusts some verbs when speaking."; "pt" -> "Adapta automaticamente alguns verbos durante a fala."; else -> "Adapta algunos verbos automáticamente al hablar." },
                    style = MaterialTheme.typography.bodyMedium
                )
            }
            Switch(checked = grammarEnabled, onCheckedChange = onGrammarChanged)
        }

        Text(
            when (language) { "en" -> "Grammar is optional. Turn it off to use the exact text configured on each button."; "pt" -> "A gramática é opcional. Desative-a para utilizar exatamente o texto configurado em cada botão."; else -> "La gramática es opcional. Desactívala para que los botones utilicen exactamente el texto configurado." },
            style = MaterialTheme.typography.bodySmall
        )

        var lockEnabled by remember { mutableStateOf(securitySettingsStore.isLockEnabled()) }
        var newPin by remember { mutableStateOf("") }

        HorizontalDivider()

        var boardColumns by remember { mutableStateOf(communicationSettingsStore.columns()) }
        var voiceRate by remember { mutableStateOf(communicationSettingsStore.speechRate()) }

        VisualSettings(
            columns = boardColumns,
            onColumnsChanged = {
                boardColumns = it
                communicationSettingsStore.setColumns(it)
            },
            speechRate = voiceRate,
            onSpeechRateChanged = {
                voiceRate = it
                communicationSettingsStore.setSpeechRate(it)
            },
            volume = volume,
            onVolumeChanged = onVolumeChanged,
            voiceId = voiceId,
            onPreviewVoice = onPreviewVoice,
            onVoiceIdChanged = onVoiceIdChanged,
            language = language
        )

        HorizontalDivider()

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(when (language) { "en" -> "🔒 Child lock"; "pt" -> "🔒 Bloqueio para crianças"; else -> "🔒 Bloqueo para niños" })
                Text(
                    when (language) { "en" -> "Prevents editing without the adult PIN."; "pt" -> "Impede a edição sem o PIN de adulto."; else -> "Impide entrar en edición sin el PIN de adulto." },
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
            label = { Text(when (language) { "en" -> "Adult PIN"; "pt" -> "PIN de adulto"; else -> "PIN de adulto" }) },
            supportingText = { Text(when (language) { "en" -> "At least 4 digits"; "pt" -> "Pelo menos 4 dígitos"; else -> "Mínimo 4 dígitos" }) },
            singleLine = true,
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
            Text(when (language) { "en" -> "Save PIN"; "pt" -> "Guardar PIN"; else -> "Guardar PIN" })
        }

        HorizontalDivider()

        Text(when (language) { "en" -> "Backup"; "pt" -> "Cópia de segurança"; else -> "Copia de seguridad" }, style = MaterialTheme.typography.titleMedium)
        Text(
            when (language) { "en" -> "Save boards, categories, buttons and local photos in a ZIP file to move them to another tablet. Everything is processed on this device."; "pt" -> "Guarda tabuleiros, categorias, botões e fotografias locais num ficheiro ZIP para os transferir para outro tablet. Tudo é processado neste dispositivo."; else -> "Guarda tableros, categorías, botones y fotografías locales en un archivo ZIP para trasladarlos a otra tablet. Todo se procesa en el dispositivo." },
            style = MaterialTheme.typography.bodyMedium
        )
        Button(onClick = onExportBackup, modifier = Modifier.fillMaxWidth()) {
            Text(when (language) { "en" -> "⬇️ Export backup"; "pt" -> "⬇️ Exportar cópia"; else -> "⬇️ Exportar copia" })
        }
        OutlinedButton(onClick = onImportBackup, modifier = Modifier.fillMaxWidth()) {
            Text(when (language) { "en" -> "⬆️ Import backup"; "pt" -> "⬆️ Importar cópia"; else -> "⬆️ Importar copia" })
        }
        if (backupMessage != null) {
            Text(backupMessage, style = MaterialTheme.typography.bodySmall)
            TextButton(onClick = onClearBackupMessage) { Text(when (language) { "en" -> "Dismiss"; "pt" -> "Fechar aviso"; else -> "Cerrar aviso" }) }
        }

        var showRestoreConfirm by remember { mutableStateOf(false) }

        Button(
            onClick = { showRestoreConfirm = true },
            modifier = Modifier.fillMaxWidth()
        ) {
            Text(when (language) { "en" -> "♻️ Restore original boards"; "pt" -> "♻️ Restaurar tabuleiros originais"; else -> "♻️ Restaurar tableros originales" })
        }

        if (showRestoreConfirm) {
            AlertDialog(
                onDismissRequest = { showRestoreConfirm = false },
                title = { Text(when (language) { "en" -> "Restore boards"; "pt" -> "Restaurar tabuleiros"; else -> "Restaurar tableros" }) },
                text = {
                    Text(when (language) { "en" -> "All changes will be discarded and the factory boards restored. This action cannot be undone."; "pt" -> "Todas as alterações serão descartadas e os tabuleiros originais serão repostos. Esta ação não pode ser anulada."; else -> "Se descartarán todos los cambios y se recuperarán los tableros de fábrica. Esta acción no se puede deshacer." })
                },
                confirmButton = {
                    Button(onClick = {
                        onRestoreBoards()
                        showRestoreConfirm = false
                    }) { Text(when (language) { "en" -> "Restore"; "pt" -> "Restaurar"; else -> "Restaurar" }) }
                },
                dismissButton = {
                    Button(onClick = { showRestoreConfirm = false }) { Text(when (language) { "en" -> "Cancel"; "pt" -> "Cancelar"; else -> "Cancelar" }) }
                }
            )
        }

        Button(onClick = onBack, modifier = Modifier.fillMaxWidth()) {
            Text(when (language) { "en" -> "← Back"; "pt" -> "← Voltar"; else -> "← Volver" })
        }
    }
}


@Composable
fun PinDialog(
    error: Boolean,
    language: String,
    onDismiss: () -> Unit,
    onSubmit: (String) -> Unit
) {
    var pin by remember { mutableStateOf("") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(when (language) { "en" -> "🔒 Protected mode"; "pt" -> "🔒 Modo protegido"; else -> "🔒 Modo protegido" }) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(when (language) { "en" -> "Enter the adult PIN to edit the communicator."; "pt" -> "Introduza o PIN de adulto para editar o comunicador."; else -> "Introduce el PIN de adulto para editar el comunicador." })
                OutlinedTextField(
                    value = pin,
                    onValueChange = { value ->
                        if (value.length <= 8 && value.all { it.isDigit() }) pin = value
                    },
                    label = { Text("PIN") },
                    singleLine = true
                )
                if (error) Text(when (language) { "en" -> "Incorrect PIN."; "pt" -> "PIN incorreto."; else -> "PIN incorrecto." })
            }
        },
        confirmButton = {
            Button(onClick = { onSubmit(pin) }, enabled = pin.length >= 4) {
                Text(when (language) { "en" -> "Unlock"; "pt" -> "Desbloquear"; else -> "Desbloquear" })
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
        Text(text, color = Color(0xFF252525), fontSize = 12.sp, maxLines = 1)
    }
}

internal fun buttonColor(button: CommunicationButton): Color = when {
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
