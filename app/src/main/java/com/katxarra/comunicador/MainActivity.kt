package com.katxarra.comunicador

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class MainActivity : ComponentActivity() {
    private lateinit var voiceEngine: VoiceEngine
    private lateinit var boardStore: BoardStore
    private lateinit var grammarSettingsStore: GrammarSettingsStore
    private lateinit var securitySettingsStore: SecuritySettingsStore
    private lateinit var communicationSettingsStore: CommunicationSettingsStore
    private lateinit var userProfileStore: UserProfileStore
    private lateinit var accessibilitySettingsStore: AccessibilitySettingsStore
    private lateinit var licenseManager: LicenseManager
    private lateinit var analyticsStore: AacAnalyticsStore

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        voiceEngine = VoiceEngine(this)
        boardStore = BoardStore(this)
        grammarSettingsStore = GrammarSettingsStore(this)
        securitySettingsStore = SecuritySettingsStore(this)
        communicationSettingsStore = CommunicationSettingsStore(this)
        userProfileStore = UserProfileStore(this)
        accessibilitySettingsStore = AccessibilitySettingsStore(this)
        accessibilitySettingsStore.migrateOldAutoScanToOff()
        licenseManager = LicenseManager(this)
        analyticsStore = AacAnalyticsStore(this)

        setContent {
            MaterialTheme {
                Surface(modifier = Modifier.fillMaxSize()) {
                    CommunicatorScreen(
                        voiceEngine,
                        boardStore,
                        grammarSettingsStore,
                        securitySettingsStore,
                        communicationSettingsStore,
                        userProfileStore,
                        accessibilitySettingsStore,
                        licenseManager,
                        analyticsStore
                    )
                }
            }
        }
    }

    override fun onDestroy() {
        voiceEngine.shutdown()
        super.onDestroy()
    }
}

@Composable
fun CommunicatorScreen(
    voiceEngine: VoiceEngine,
    boardStore: BoardStore,
    grammarSettingsStore: GrammarSettingsStore,
    securitySettingsStore: SecuritySettingsStore,
    communicationSettingsStore: CommunicationSettingsStore,
    userProfileStore: UserProfileStore,
    accessibilitySettingsStore: AccessibilitySettingsStore,
    licenseManager: LicenseManager,
    analyticsStore: AacAnalyticsStore
) {
    val speechManager = voiceEngine.speechManager
    var userProfile by remember { mutableStateOf(userProfileStore.load()) }
    var phraseTokens by remember { mutableStateOf(emptyList<PhraseToken>()) }
    var navigation by remember { mutableStateOf(listOf("home")) }
    var boards by remember { mutableStateOf(boardStore.load()) }
    var editing by remember { mutableStateOf(false) }
    var showSettings by remember { mutableStateOf(false) }
    var showOnboarding by remember { mutableStateOf(!userProfile.isCompleted) }
    var showPinDialog by remember { mutableStateOf(false) }
    var pinError by remember { mutableStateOf(false) }
    var pinPurpose by remember { mutableStateOf("edit") }
    var showSpeechWarning by remember { mutableStateOf(false) }
    var grammarEnabled by remember { mutableStateOf(grammarSettingsStore.isGrammarEnabled()) }
    var columns by remember { mutableStateOf(communicationSettingsStore.columns()) }
    var speechRate by remember { mutableStateOf(communicationSettingsStore.speechRate()) }
    var volume by remember { mutableStateOf(communicationSettingsStore.volume()) }
    var scanMode by remember { mutableStateOf(accessibilitySettingsStore.scanMode()) }
    var scanIntervalMs by remember { mutableStateOf(accessibilitySettingsStore.scanIntervalMs()) }
    var showTypeDialog by remember { mutableStateOf(false) }

    if (showTypeDialog) {
        TypeModeDialog(
            onDismiss = { showTypeDialog = false },
            onAddWord = { typedWord ->
                phraseTokens = phraseTokens + PhraseToken(
                    id = "typed_${System.currentTimeMillis()}",
                    text = typedWord,
                    lemma = typedWord,
                    type = WordType.WORD
                )
            },
            onSpeakDirect = { typedText ->
                voiceEngine.speakOrPlay(null, typedText)
            }
        )
    }

    if (showOnboarding) {
        OnboardingScreen(
            currentProfile = userProfile,
            onSaveProfile = { newProfile ->
                userProfile = newProfile
                userProfileStore.save(newProfile)
                showOnboarding = false
            }
        )
        return
    }

    val boardId = navigation.last()
    val phrase = PhraseBuilder.render(phraseTokens, grammarEnabled, userProfile)
    var pitch by remember { mutableStateOf(communicationSettingsStore.pitch()) }
    LaunchedEffect(speechRate) { speechManager.setSpeechRate(speechRate) }
    LaunchedEffect(pitch) { speechManager.setPitch(pitch) }
    LaunchedEffect(volume) { speechManager.setVolume(volume) }

    val board = boards.firstOrNull { it.id == boardId }
        ?: boards.firstOrNull { it.id == "home" }
        ?: DefaultBoards.all.first()

    val scannedIndex = rememberScanningState(
        itemCount = board.buttons.size,
        enabled = scanMode != ScanMode.OFF,
        intervalMs = scanIntervalMs
    )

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
        if (navigation.size > 1) navigation = navigation.dropLast(1)
        else phraseTokens = emptyList()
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
            userProfile = userProfile,
            onProfileChanged = {
                userProfile = it
                userProfileStore.save(it)
            },
            grammarEnabled = grammarEnabled,
            onGrammarChanged = {
                grammarEnabled = it
                grammarSettingsStore.setGrammarEnabled(it)
            },
            securitySettingsStore = securitySettingsStore,
            communicationSettingsStore = communicationSettingsStore,
            accessibilitySettingsStore = accessibilitySettingsStore,
            onScanModeChanged = { scanMode = it },
            licenseManager = licenseManager,
            analyticsStore = analyticsStore,
            speechManager = speechManager,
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
        modifier = Modifier.fillMaxSize().background(Color(0xFFF3F5F8)).padding(horizontal = 12.dp, vertical = 10.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        Surface(
            modifier = Modifier.fillMaxWidth().height(100.dp),
            color = Color.White,
            shape = RoundedCornerShape(18.dp),
            border = androidx.compose.foundation.BorderStroke(1.dp, Color(0xFFE1E7ED)),
            shadowElevation = 2.dp
        ) {
            Row(
                modifier = Modifier.fillMaxSize().padding(horizontal = 12.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                if (phraseTokens.isEmpty()) {
                    Text(
                        text = if (editing) "Modo Edición: ${board.title}" else "Toca los pictogramas para construir tu frase...",
                        style = MaterialTheme.typography.bodyMedium,
                        color = Color(0xFF7B8794),
                        modifier = Modifier.weight(1f).padding(start = 8.dp)
                    )
                } else {
                    Row(
                        modifier = Modifier.weight(1f).horizontalScroll(rememberScrollState()),
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        phraseTokens.forEachIndexed { index, token ->
                            Surface(
                                modifier = Modifier.clickable {
                                    phraseTokens = phraseTokens.filterIndexed { i, _ -> i != index }
                                },
                                color = Color(0xFFF8F9FA),
                                shape = RoundedCornerShape(8.dp),
                                border = androidx.compose.foundation.BorderStroke(1.dp, Color(0xFFC9D2D8))
                            ) {
                                Column(
                                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    verticalArrangement = Arrangement.Center
                                ) {
                                    Text(token.icon, fontSize = 22.sp)
                                    Text(
                                        token.text,
                                        fontSize = 12.sp,
                                        color = Color(0xFF3B444B),
                                        fontWeight = androidx.compose.ui.text.font.FontWeight.Medium,
                                        maxLines = 1
                                    )
                                }
                            }
                        }
                    }
                }

                Row(
                    horizontalArrangement = Arrangement.spacedBy(4.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    IconButton(
                        onClick = {
                            if (phraseTokens.isNotEmpty()) {
                                phraseTokens = phraseTokens.dropLast(1)
                            }
                        },
                        modifier = Modifier.size(40.dp)
                    ) {
                        Text("⌫", fontSize = 20.sp)
                    }
                    IconButton(
                        onClick = {
                            if (phraseTokens.isNotEmpty()) {
                                phraseTokens = emptyList()
                            }
                        },
                        modifier = Modifier.size(40.dp)
                    ) {
                        Text("🗑️", fontSize = 18.sp)
                    }
                    Button(
                        enabled = phrase.isNotBlank(),
                        onClick = {
                            if (!speechManager.isReady()) {
                                showSpeechWarning = true
                            } else {
                                analyticsStore.logPhraseSpoken(phrase)
                                voiceEngine.speakOrPlay(null, phrase)
                            }
                        },
                        modifier = Modifier.height(48.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF176B67))
                    ) {
                        Text("🔊 Hablar", fontSize = 16.sp, fontWeight = androidx.compose.ui.text.font.FontWeight.Bold)
                    }
                }
            }
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            SmallTopButton("⌂ Inicio", onClick = { goHome() })
            SmallTopButton(if (editing) "✓ Listo" else "← Atrás", onClick = { if (editing) editing = false else goBack() })
            SmallTopButton("⌨️ Escribir", onClick = { showTypeDialog = true })
            SmallTopButton(
                if (editing) "✓ Listo" else "🔊 Hablar",
                enabled = editing || phrase.isNotBlank(),
                onClick = {
                    if (editing) {
                        editing = false
                    } else if (!speechManager.isReady()) {
                        showSpeechWarning = true
                    } else {
                        speechManager.speak(phrase)
                    }
                }
            )
        }

        if (editing) {
            BoardEditor(board = board, onBoardChanged = ::updateBoard)
        } else {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = navigation.joinToString(" > ") { id ->
                        boards.firstOrNull { it.id == id }?.title ?: id
                    },
                    color = Color(0xFF52606D),
                    fontSize = 14.sp,
                    modifier = Modifier.padding(start = 4.dp)
                )

                Row {
                    TextButton(onClick = {
                        if (securitySettingsStore.isLockEnabled() && securitySettingsStore.hasPin()) {
                            pinPurpose = "settings"
                            pinError = false
                            showPinDialog = true
                        } else {
                            showSettings = true
                        }
                    }) { Text("⚙️ Ajustes", color = Color(0xFF425466), fontSize = 14.sp) }

                    TextButton(onClick = {
                        if (securitySettingsStore.isLockEnabled() && securitySettingsStore.hasPin()) {
                            pinError = false
                            showPinDialog = true
                        } else {
                            editing = true
                        }
                    }) { Text("✏️ Editar", color = Color(0xFF425466), fontSize = 14.sp) }
                }
            }

            LazyVerticalGrid(
                columns = GridCells.Fixed(columns),
                modifier = Modifier.fillMaxWidth().weight(1f),
                verticalArrangement = Arrangement.spacedBy(10.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                itemsIndexed(board.buttons, key = { _, button -> button.id }) { index, button ->
                    val option = PictogramLibrary.options.firstOrNull { it.id == button.visualRef }
                        ?: PictogramLibrary.options.firstOrNull { it.label.equals(button.label, ignoreCase = true) }
                    val category = option?.fitzgeraldCategory ?: PictogramLibrary.inferCategory(button.label, button.targetBoardId)

                    Surface(
                        modifier = Modifier
                            .fillMaxWidth()
                            .accessibleButton(
                                label = button.label,
                                categoryName = category.categoryName,
                                isScannedFocused = index == scannedIndex
                            )
                            .clickable {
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
                                            number = pronounContext.second,
                                            icon = button.icon,
                                            visualRef = button.visualRef
                                        )
                                } else {
                                    val libraryCategory = PictogramLibrary.options
                                        .firstOrNull { it.id == button.visualRef }?.category.orEmpty()
                                    val isLibraryVerb = libraryCategory.startsWith("acciones") ||
                                        libraryCategory.startsWith("verbos") || button.speech.lowercase() in setOf(
                                            "colorear", "bailar", "vestirse", "desvestirse", "ducharse",
                                            "lavarse", "cepillarse", "escalar", "patinar", "esquiar"
                                        )
                                    val type = if (isLibraryVerb || button.id in setOf(
                                        "want_action", "eat", "drink_action", "go", "sleep_action",
                                        "have_action", "make_action", "need_action", "can_action",
                                        "see_action", "stop"
                                    )) WordType.VERB else WordType.WORD

                                    phraseTokens = phraseTokens + PhraseToken(
                                        id = button.id,
                                        text = button.speech,
                                        lemma = button.speech,
                                        type = type,
                                        icon = button.icon,
                                        visualRef = button.visualRef
                                    )
                                }
                                voiceEngine.speakOrPlay(button.id, button.speech)
                            }
                        },
                        color = category.backgroundColor,
                        shape = RoundedCornerShape(16.dp),
                        border = androidx.compose.foundation.BorderStroke(1.5.dp, category.borderColor.copy(alpha = 0.72f)),
                        shadowElevation = 1.dp
                    ) {
                        Column(
                            modifier = Modifier.fillMaxWidth().defaultMinSize(minHeight = 104.dp).padding(horizontal = 6.dp, vertical = 8.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.Center
                        ) {
                            ButtonVisual(button = button, modifier = Modifier.size(62.dp))
                            Text(
                                button.label,
                                fontSize = 15.sp,
                                color = Color(0xFF202B36),
                                fontWeight = androidx.compose.ui.text.font.FontWeight.SemiBold,
                                maxLines = 1
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun SettingsScreen(
    userProfile: UserProfile,
    onProfileChanged: (UserProfile) -> Unit,
    grammarEnabled: Boolean,
    onGrammarChanged: (Boolean) -> Unit,
    securitySettingsStore: SecuritySettingsStore,
    communicationSettingsStore: CommunicationSettingsStore,
    accessibilitySettingsStore: AccessibilitySettingsStore,
    onScanModeChanged: (ScanMode) -> Unit,
    licenseManager: LicenseManager,
    analyticsStore: AacAnalyticsStore,
    speechManager: SpeechManager,
    volume: Float,
    onVolumeChanged: (Float) -> Unit,
    onRestoreBoards: () -> Unit,
    onBack: () -> Unit
) {
    val context = LocalContext.current
    var showLicenseScreen by remember { mutableStateOf(false) }

    if (showLicenseScreen) {
        LicenseScreen(
            licenseManager = licenseManager,
            analyticsStore = analyticsStore,
            onBack = { showLicenseScreen = false }
        )
        return
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(20.dp)
            .verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        Text("⚙️ Ajustes de Ziovo", style = MaterialTheme.typography.headlineMedium)

        Card(
            modifier = Modifier.fillMaxWidth(),
            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
        ) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("💎 Licencia y Estadísticas", style = MaterialTheme.typography.titleMedium)
                Text("Consulta tu estado de licencia (${licenseManager.getTier().title}) y estadísticas clínicas para terapeutas.")
                Button(onClick = { showLicenseScreen = true }, modifier = Modifier.fillMaxWidth()) {
                    Text("💎 Ver Licencia y Estadísticas")
                }
            }
        }

        HorizontalDivider()
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("🗣️ Voz y Tono Humano", style = MaterialTheme.typography.titleMedium)
                Text("Ajusta la velocidad y el tono para que la voz suene más natural y menos metálica.")

                var currentRate by remember { mutableFloatStateOf(communicationSettingsStore.speechRate()) }
                Text("Velocidad de habla: ${(currentRate * 100).toInt()}%")
                Slider(
                    value = currentRate,
                    onValueChange = {
                        currentRate = it
                        communicationSettingsStore.setSpeechRate(it)
                        speechManager.setSpeechRate(it)
                    },
                    valueRange = 0.5f..1.5f
                )

                var currentPitch by remember { mutableFloatStateOf(communicationSettingsStore.pitch()) }
                Text("Tono de voz (Grave ↔ Agudo/Natural): ${String.format("%.2f", currentPitch)}")
                Slider(
                    value = currentPitch,
                    onValueChange = {
                        currentPitch = it
                        communicationSettingsStore.setPitch(it)
                        speechManager.setPitch(it)
                    },
                    valueRange = 0.5f..2.0f
                )

                Button(
                    onClick = { speechManager.speak("Hola, esta es mi voz probando el tono y la velocidad en Ziovo.") },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("🔊 Probar voz actual")
                }

                Button(
                    onClick = {
                        runCatching {
                            val intent = android.content.Intent("com.android.settings.TTS_SETTINGS")
                            context.startActivity(intent)
                        }.onFailure {
                            val intent = android.content.Intent(android.provider.Settings.ACTION_SETTINGS)
                            context.startActivity(intent)
                        }
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("📥 Descargar / Instalar más voces (Ajustes de Android)")
                }
            }
        }
        Card(
            modifier = Modifier.fillMaxWidth(),
            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
        ) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("♿ Accesibilidad y Escaneo", style = MaterialTheme.typography.titleMedium)

                var currentScanMode by remember { mutableStateOf(accessibilitySettingsStore.scanMode()) }
                var currentInterval by remember { mutableLongStateOf(accessibilitySettingsStore.scanIntervalMs()) }

                Text("Modo de Escaneo para Pulsadores / Conmutadores:")
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    ScanMode.entries.forEach { mode ->
                        FilterChip(
                            selected = currentScanMode == mode,
                            onClick = {
                                currentScanMode = mode
                                accessibilitySettingsStore.setScanMode(mode)
                                onScanModeChanged(mode)
                            },
                            label = { Text(when(mode) {
                                ScanMode.OFF -> "Desactivado"
                                ScanMode.LINEAR -> "Lineal"
                                ScanMode.ROW_COLUMN -> "Fila-Columna"
                            }) }
                        )
                    }
                }

                if (currentScanMode != ScanMode.OFF) {
                    Text("Velocidad de escaneo: ${currentInterval / 1000f}s por paso")
                    Slider(
                        value = currentInterval.toFloat(),
                        onValueChange = {
                            currentInterval = it.toLong()
                            accessibilitySettingsStore.setScanIntervalMs(currentInterval)
                        },
                        valueRange = 500f..4000f,
                        steps = 6
                    )
                }
            }
        }

        HorizontalDivider()

        val backupManager = remember { BoardBackupManager(context) }
        var exportStatus by remember { mutableStateOf<String?>(null) }

        val exportLauncher = androidx.activity.compose.rememberLauncherForActivityResult(
            androidx.activity.result.contract.ActivityResultContracts.CreateDocument("application/zip")
        ) { uri ->
            if (uri != null) {
                val success = backupManager.exportBackup(uri)
                exportStatus = if (success) "Copia de seguridad exportada con éxito." else "Error al exportar la copia."
            }
        }

        val importLauncher = androidx.activity.compose.rememberLauncherForActivityResult(
            androidx.activity.result.contract.ActivityResultContracts.GetContent()
        ) { uri ->
            if (uri != null) {
                val success = backupManager.importBackup(uri)
                exportStatus = if (success) "Copia de seguridad restaurada con éxito." else "Error al restaurar la copia."
                if (success) onRestoreBoards()
            }
        }

        Card(
            modifier = Modifier.fillMaxWidth(),
            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
        ) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("📦 Copias de Seguridad y Datos", style = MaterialTheme.typography.titleMedium)
                Text("Exporta o restaura todos tus tableros y grabaciones familiares en un archivo ZIP seguro.")

                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Button(onClick = { exportLauncher.launch("ziovo_backup.zip") }, modifier = Modifier.weight(1f)) {
                        Text("📤 Exportar ZIP")
                    }
                    Button(onClick = { importLauncher.launch("application/zip") }, modifier = Modifier.weight(1f)) {
                        Text("📥 Importar ZIP")
                    }
                }

                if (exportStatus != null) {
                    Text(exportStatus!!, color = Color.Green, style = MaterialTheme.typography.bodySmall)
                }
            }
        }

        HorizontalDivider()

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text("Gramática Asistida")
                Text(
                    "Adapta verbos y adjetivos según el perfil (${userProfile.gender.getLabel(userProfile.language)}).",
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
                    singleLine = true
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
        Text(text, color = Color(0xFF425466), fontSize = 14.sp)
    }
}

private fun buttonColor(button: CommunicationButton): Color {
    val option = PictogramLibrary.options.firstOrNull { it.id == button.visualRef }
        ?: PictogramLibrary.options.firstOrNull { it.label.equals(button.label, ignoreCase = true) }
    val fitzgerald = option?.fitzgeraldCategory
        ?: PictogramLibrary.inferCategory(button.label, button.targetBoardId)
    return fitzgerald.backgroundColor
}
