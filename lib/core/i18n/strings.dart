/// Single place for every visible string in the app.
///
/// The English text doubles as the lookup key, so screens can keep writing
/// `tr(language, 'Speak')` and only the translation tables need entries. A
/// missing key falls back to the English text instead of showing an empty
/// button.
library;

const Map<String, Map<String, String>> _translations = <String, Map<String, String>>{
  'es': _es,
  'pt': _pt,
};

/// Translates [key] to the given [language]. English is the key itself.
String tr(String language, String key) =>
    _translations[language]?[key] ?? key;

/// Same as [tr], but fills `{name}` placeholders with [args].
String trArgs(String language, String key, Map<String, String> args) {
  var text = tr(language, key);
  args.forEach((name, value) {
    text = text.replaceAll('{$name}', value);
  });
  return text;
}

const Map<String, String> _es = <String, String>{
  // Navigation, message window and toolbar.
  'Home': 'Inicio',
  'Speak': 'Hablar',
  'Stop': 'Parar',
  'Clear': 'Limpiar',
  'Message cleared': 'Mensaje borrado',
  'Undo': 'Deshacer',
  'History': 'Historial',
  'Type': 'Escribir',
  'Edit': 'Editar',
  'Lock': 'Bloquear',
  'Settings': 'Ajustes',
  'Cancel': 'Cancelar',
  'Add': 'Añadir',
  'Continue': 'Continuar',
  'Tap words to build a message': 'Toca palabras para crear un mensaje',
  'Tap words to build a sentence': 'Toca palabras para crear una frase',
  'Remove {word}': 'Quitar {word}',
  'Delete last word': 'Borrar la última palabra',
  'Clear sentence': 'Borrar la frase',
  'Saved phrases': 'Frases guardadas',
  'Save sentence': 'Guardar frase',
  'No saved phrases yet.': 'Todavía no hay frases guardadas.',
  'Remove saved phrase': 'Quitar frase guardada',
  'Voice volume: {percent}%': 'Volumen de la voz: {percent} %',
  'Voice': 'Voz',
  'Voice pitch: {percent}%': 'Tono de la voz: {percent} %',
  'Automatic (best installed offline voice)':
      'Automática (la mejor voz sin conexión instalada)',
  'Lower is deeper, higher is lighter. Useful when the voice should sound closer to the person using the board.':
      'Más bajo es más grave, más alto es más agudo. Útil cuando la voz debe '
          'parecerse más a la persona que usa el tablero.',
  'online': 'en línea',
  'No installed voices found. Download voice data in Android Settings, then reopen the communicator.':
      'No hay voces instaladas. Descarga los datos de voz en los ajustes de '
          'Android y vuelve a abrir el comunicador.',
  'How loud the voice is on this tablet. Android media volume still applies on top of this.':
      'Cómo de fuerte suena la voz en este tablet. El volumen multimedia de '
          'Android se sigue aplicando por encima.',
  'Vocabulary level': 'Nivel de vocabulario',
  'Level {n}': 'Nivel {n}',
  'Vocabulary level set to {n}': 'Nivel de vocabulario: {n}',
  'Each level draws a larger grid. Words above the current level stay saved but hidden, so raising it never loses vocabulary.':
      'Cada nivel dibuja una rejilla más grande. Las palabras por encima del '
          'nivel actual se guardan pero no se muestran, así que subir de nivel '
          'nunca pierde vocabulario.',
  'Edit mode: tap a tile to change it, or an empty slot to add one.':
      'Modo edición: toca una casilla para cambiarla o una vacía para crear.',
  'Edit mode: {n} more words are stored but hidden at this level. Raise the level in Settings to reach them.':
      'Modo edición: hay {n} palabras guardadas pero ocultas en este nivel. Sube '
          'el nivel en Ajustes para llegar a ellas.',
  'Lock editing': 'Bloquear edición',
  'Message history': 'Historial de mensajes',
  'Nothing spoken yet.': 'Todavía no has dicho nada.',
  'Clear history': 'Borrar historial',
  'Type a message': 'Escribir un mensaje',
  'Words are added to the message bar': 'Las palabras se añaden a la barra',
  'Boards': 'Tableros',
  'Back': 'Atrás',
  'Editing': 'Editando',
  'Jump straight to a board.': 'Salta directamente a un tablero.',
  'Show labels under symbols': 'Mostrar etiquetas bajo los símbolos',
  'Turn the words off to leave a symbol-only board. A symbol-only grid fits more vocabulary, but the learner must already know the symbols.':
      'Desactiva las palabras para dejar un tablero solo con símbolos. Cabe más '
          'vocabulario, pero el usuario debe conocer ya los símbolos.',
  'Voice speed: {percent}%': 'Velocidad de la voz: {percent} %',
  'Slower speech is easier to follow for many children.':
      'Una voz más lenta suele ser más fácil de seguir.',
  'Test voice': 'Probar voz',
  'Voice test failed: {error}': 'No se pudo probar la voz: {error}',
  'Edit mode': 'Modo edición',
  'Hold any word for 3 seconds, then enter the caregiver PIN. In edit mode, tap a word to change it or an empty slot to add one.':
      'Mantén pulsada cualquier palabra 3 segundos y escribe el PIN del '
          'cuidador. En modo edición, toca una palabra para cambiarla o una '
          'casilla vacía para crear.',
  'Offline speech unavailable: {error}':
      'Voz sin conexión no disponible: {error}',
  'Board error: {error}': 'Error del tablero: {error}',
  'Database error: {error}': 'Error de la base de datos: {error}',

  // Caregiver PIN prompts.
  'Create caregiver PIN': 'Crear PIN del cuidador',
  'Confirm caregiver PIN': 'Confirmar PIN del cuidador',
  'Caregiver unlock': 'Desbloqueo del cuidador',
  'Verify caregiver PIN': 'Verificar PIN del cuidador',
  'Set new caregiver PIN': 'Crear un PIN nuevo',
  'Confirm new caregiver PIN': 'Confirmar el PIN nuevo',
  'Choose 6–8 digits': 'Elige de 6 a 8 dígitos',
  'Enter the same PIN again': 'Escribe el mismo PIN otra vez',
  'Enter your 6–8 digit PIN': 'Escribe tu PIN de 6 a 8 dígitos',
  'Enter your current PIN': 'Escribe tu PIN actual',
  'Enter the new PIN again': 'Escribe el PIN nuevo otra vez',
  'Caregiver PIN required': 'Se necesita el PIN del cuidador',
  'Enter your PIN to replace all boards':
      'Escribe tu PIN para sustituir los tableros',
  'PINs do not match': 'Los PIN no coinciden',
  'Invalid PIN': 'PIN no válido',
  'Incorrect PIN': 'PIN incorrecto',
  'Caregiver PIN created': 'PIN del cuidador creado',
  'Caregiver PIN updated': 'PIN del cuidador actualizado',
  'Too many attempts. Try again in {n} seconds.':
      'Demasiados intentos. Vuelve a intentarlo en {n} segundos.',
  'Too many attempts. Editing is locked for one minute.':
      'Demasiados intentos. La edición está bloqueada durante un minuto.',
  'PIN changes are locked. Try again in {n} seconds.':
      'No se puede cambiar el PIN. Vuelve a intentarlo en {n} segundos.',
  'Settings are locked. Try again in {n} seconds.':
      'Los ajustes están bloqueados. Vuelve a intentarlo en {n} segundos.',

  // Backup and restore.
  'Export ZIP': 'Exportar ZIP',
  'Import ZIP': 'Importar ZIP',
  'Backup export failed: {error}': 'Error al exportar la copia: {error}',
  'Backup restore failed: {error}': 'Error al restaurar la copia: {error}',
  'Replace current AAC boards?': '¿Sustituir los tableros actuales?',
  'Importing a backup replaces the boards and custom photos currently stored on this tablet. The app will keep a temporary rollback copy while restoring.':
      'Importar una copia sustituye los tableros y las fotos guardadas en este tablet. '
          'La app mantiene una copia temporal de seguridad mientras restaura.',
  'Replace data': 'Sustituir datos',
  'AAC backup restored successfully': 'Copia de seguridad restaurada',

  // Caregiver button editor.
  'Create AAC button': 'Crear botón',
  'Edit AAC button': 'Editar botón',
  'English label': 'Etiqueta en inglés',
  'Spanish label': 'Etiqueta en español',
  'Portuguese label': 'Etiqueta en portugués',
  'English speech text (optional)': 'Texto hablado en inglés (opcional)',
  'Spanish speech text (optional)': 'Texto hablado en español (opcional)',
  'Portuguese speech text (optional)':
      'Texto hablado en portugués (opcional)',
  'Pictogram': 'Pictograma',
  'Word type / Fitzgerald colour': 'Tipo de palabra / color Fitzgerald',
  'Destination board': 'Tablero de destino',
  'Choose a destination board for this folder':
      'Elige un tablero de destino para esta carpeta',
  'Camera': 'Cámara',
  'Gallery': 'Galería',
  'Remove photo': 'Quitar foto',
  'Image selected': 'Imagen seleccionada',
  'Could not add image: {error}': 'No se pudo añadir la imagen: {error}',
  'Could not save button: {error}': 'No se pudo guardar el botón: {error}',
  'This slot already holds a word. Clear it first.':
      'Esta casilla ya tiene una palabra. Vacíala primero.',
  'Save button': 'Guardar botón',
  'Saving…': 'Guardando…',
  'Clear this slot': 'Vaciar esta casilla',
  'Clear this slot?': '¿Vaciar esta casilla?',
  '"{word}" will be removed and its slot left empty, ready for a new word.':
      'Se quitará «{word}» y la casilla quedará vacía, lista para otra palabra.',
  'Clear slot': 'Vaciar casilla',
  'Could not clear the button: {error}':
      'No se pudo vaciar la casilla: {error}',

  // Settings screen.
  'Touch & display settings': 'Ajustes de pulsación y pantalla',
  'Language / Idioma': 'Idioma / Language',
  'Words on the board speak and display in this language.':
      'Las palabras del tablero se muestran y se hablan en este idioma.',
  'Tap on release': 'Activar al levantar el dedo',
  'Slide across the grid and activate the button under your finger when you lift.':
      'Desliza el dedo por la rejilla y activa el botón que esté debajo al '
          'levantarlo.',
  'Hold delay / tap debounce: {ms} ms': 'Retardo / antirrebote: {ms} ms',
  'After a button activates, repeated contacts inside this interval are ignored. Set to 0 ms to turn debounce off.':
      'Después de activar un botón se ignoran los toques repetidos dentro de '
          'este intervalo. Pon 0 ms para desactivarlo.',
  'Caregiver PIN': 'PIN del cuidador',
  'Set or change the PIN used to protect board editing.':
      'Crea o cambia el PIN que protege la edición de los tableros.',
  'Restore starter boards': 'Restaurar tableros iniciales',
  'Replace the boards on this tablet with the bundled 7x8 core vocabulary. Caregiver-made buttons are removed; exported backups can restore them.':
      'Sustituye los tableros por el vocabulario inicial de 7x8. Se eliminan '
          'los botones creados; puedes recuperarlos con una copia exportada.',
  'Offline operation': 'Funcionamiento sin conexión',
  'Boards, button text, custom photos and these preferences stay on this tablet. Download Android English, Spanish and Portuguese offline speech voices before disconnecting.':
      'Los tableros, los textos, las fotos y estas preferencias se quedan en '
          'este tablet. Descarga las voces sin conexión en inglés, español y '
          'portugués de Android antes de desconectarte.',
  'Pictograms': 'Pictogramas',
  'Symbols by ARASAAC (Gobierno de Aragon), CC BY-NC-SA 4.0. They are bundled in the app and never downloaded at runtime.':
      'Símbolos de ARASAAC (Gobierno de Aragón), CC BY-NC-SA 4.0. Van '
          'incluidos en la app y nunca se descargan.',
  'Replace all boards?': '¿Sustituir todos los tableros?',
  'Every board and button on this tablet will be replaced by the starter vocabulary. This cannot be undone unless you exported a backup.':
      'Todos los tableros y botones se sustituirán por el vocabulario inicial. '
          'No se puede deshacer salvo que hayas exportado una copia.',
  'Starter boards restored': 'Tableros iniciales restaurados',

  // Word categories (Fitzgerald key).
  'pronoun': 'pronombre',
  'verb': 'verbo',
  'noun': 'sustantivo',
  'adjective': 'adjetivo',
  'social': 'social',
  'folder': 'carpeta',
  'question': 'pregunta',
  'littleWord': 'palabra corta',
};

const Map<String, String> _pt = <String, String>{
  // Navigation, message window and toolbar.
  'Home': 'Início',
  'Speak': 'Falar',
  'Stop': 'Parar',
  'Clear': 'Limpar',
  'Message cleared': 'Mensagem apagada',
  'Undo': 'Desfazer',
  'History': 'Histórico',
  'Type': 'Escrever',
  'Edit': 'Editar',
  'Lock': 'Bloquear',
  'Settings': 'Configurações',
  'Cancel': 'Cancelar',
  'Add': 'Adicionar',
  'Continue': 'Continuar',
  'Tap words to build a message':
      'Toque nas palavras para montar uma mensagem',
  'Tap words to build a sentence': 'Toque nas palavras para montar uma frase',
  'Remove {word}': 'Remover {word}',
  'Delete last word': 'Apagar a última palavra',
  'Clear sentence': 'Apagar a frase',
  'Saved phrases': 'Frases salvas',
  'Save sentence': 'Salvar frase',
  'No saved phrases yet.': 'Ainda não há frases salvas.',
  'Remove saved phrase': 'Remover frase salva',
  'Voice volume: {percent}%': 'Volume da voz: {percent} %',
  'Voice': 'Voz',
  'Voice pitch: {percent}%': 'Tom da voz: {percent} %',
  'Automatic (best installed offline voice)':
      'Automática (a melhor voz offline instalada)',
  'Lower is deeper, higher is lighter. Useful when the voice should sound closer to the person using the board.':
      'Mais baixo é mais grave, mais alto é mais agudo. Útil quando a voz deve '
          'soar mais parecida com a pessoa que usa a prancha.',
  'online': 'online',
  'No installed voices found. Download voice data in Android Settings, then reopen the communicator.':
      'Nenhuma voz instalada. Baixe os dados de voz nas configurações do Android '
          'e abra o comunicador novamente.',
  'How loud the voice is on this tablet. Android media volume still applies on top of this.':
      'O quão alto a voz soa neste tablet. O volume de mídia do Android ainda '
          'se aplica por cima.',
  'Vocabulary level': 'Nível de vocabulário',
  'Level {n}': 'Nível {n}',
  'Vocabulary level set to {n}': 'Nível de vocabulário: {n}',
  'Each level draws a larger grid. Words above the current level stay saved but hidden, so raising it never loses vocabulary.':
      'Cada nível desenha uma grade maior. As palavras acima do nível atual '
          'ficam salvas mas ocultas, então subir de nível nunca perde '
          'vocabulário.',
  'Edit mode: tap a tile to change it, or an empty slot to add one.':
      'Modo de edição: toque em uma casinha para mudá-la ou em uma vazia para '
          'criar.',
  'Edit mode: {n} more words are stored but hidden at this level. Raise the level in Settings to reach them.':
      'Modo de edição: há {n} palavras salvas mas ocultas neste nível. Suba o '
          'nível em Configurações para alcançá-las.',
  'Lock editing': 'Bloquear edição',
  'Message history': 'Histórico de mensagens',
  'Nothing spoken yet.': 'Você ainda não disse nada.',
  'Clear history': 'Apagar histórico',
  'Type a message': 'Escrever uma mensagem',
  'Words are added to the message bar': 'As palavras são adicionadas à barra',
  'Boards': 'Pranchas',
  'Back': 'Voltar',
  'Editing': 'Editando',
  'Jump straight to a board.': 'Vá direto para uma prancha.',
  'Show labels under symbols': 'Mostrar nomes abaixo dos símbolos',
  'Turn the words off to leave a symbol-only board. A symbol-only grid fits more vocabulary, but the learner must already know the symbols.':
      'Desative as palavras para deixar uma prancha só com símbolos. Cabe mais '
          'vocabulário, mas o usuário precisa já conhecer os símbolos.',
  'Voice speed: {percent}%': 'Velocidade da voz: {percent} %',
  'Slower speech is easier to follow for many children.':
      'Uma voz mais lenta costuma ser mais fácil de acompanhar.',
  'Test voice': 'Testar voz',
  'Voice test failed: {error}': 'Não foi possível testar a voz: {error}',
  'Edit mode': 'Modo de edição',
  'Hold any word for 3 seconds, then enter the caregiver PIN. In edit mode, tap a word to change it or an empty slot to add one.':
      'Mantenha qualquer palavra pressionada por 3 segundos e digite o PIN do '
          'cuidador. No modo de edição, toque em uma palavra para mudá-la ou em '
          'uma casinha vazia para criar.',
  'Offline speech unavailable: {error}': 'Voz offline indisponível: {error}',
  'Board error: {error}': 'Erro na prancha: {error}',
  'Database error: {error}': 'Erro no banco de dados: {error}',

  // Caregiver PIN prompts.
  'Create caregiver PIN': 'Criar PIN do cuidador',
  'Confirm caregiver PIN': 'Confirmar PIN do cuidador',
  'Caregiver unlock': 'Desbloqueio do cuidador',
  'Verify caregiver PIN': 'Verificar PIN do cuidador',
  'Set new caregiver PIN': 'Criar um novo PIN',
  'Confirm new caregiver PIN': 'Confirmar o novo PIN',
  'Choose 6–8 digits': 'Escolha de 6 a 8 dígitos',
  'Enter the same PIN again': 'Digite o mesmo PIN novamente',
  'Enter your 6–8 digit PIN': 'Digite seu PIN de 6 a 8 dígitos',
  'Enter your current PIN': 'Digite seu PIN atual',
  'Enter the new PIN again': 'Digite o novo PIN novamente',
  'Caregiver PIN required': 'É necessário o PIN do cuidador',
  'Enter your PIN to replace all boards':
      'Digite seu PIN para substituir as pranchas',
  'PINs do not match': 'Os PINs não coincidem',
  'Invalid PIN': 'PIN inválido',
  'Incorrect PIN': 'PIN incorreto',
  'Caregiver PIN created': 'PIN do cuidador criado',
  'Caregiver PIN updated': 'PIN do cuidador atualizado',
  'Too many attempts. Try again in {n} seconds.':
      'Muitas tentativas. Tente novamente em {n} segundos.',
  'Too many attempts. Editing is locked for one minute.':
      'Muitas tentativas. A edição está bloqueada por um minuto.',
  'PIN changes are locked. Try again in {n} seconds.':
      'A alteração do PIN está bloqueada. Tente novamente em {n} segundos.',
  'Settings are locked. Try again in {n} seconds.':
      'As configurações estão bloqueadas. Tente novamente em {n} segundos.',

  // Backup and restore.
  'Export ZIP': 'Exportar ZIP',
  'Import ZIP': 'Importar ZIP',
  'Backup export failed: {error}': 'Falha ao exportar a cópia: {error}',
  'Backup restore failed: {error}': 'Falha ao restaurar a cópia: {error}',
  'Replace current AAC boards?': 'Substituir as pranchas atuais?',
  'Importing a backup replaces the boards and custom photos currently stored on this tablet. The app will keep a temporary rollback copy while restoring.':
      'Importar uma cópia substitui as pranchas e as fotos salvas neste tablet. '
          'O app mantém uma cópia temporária de segurança durante a restauração.',
  'Replace data': 'Substituir dados',
  'AAC backup restored successfully': 'Cópia de segurança restaurada',

  // Caregiver button editor.
  'Create AAC button': 'Criar botão',
  'Edit AAC button': 'Editar botão',
  'English label': 'Nome em inglês',
  'Spanish label': 'Nome em espanhol',
  'Portuguese label': 'Nome em português',
  'English speech text (optional)': 'Texto falado em inglês (opcional)',
  'Spanish speech text (optional)': 'Texto falado em espanhol (opcional)',
  'Portuguese speech text (optional)':
      'Texto falado em português (opcional)',
  'Pictogram': 'Pictograma',
  'Word type / Fitzgerald colour': 'Tipo de palavra / cor Fitzgerald',
  'Destination board': 'Prancha de destino',
  'Choose a destination board for this folder':
      'Escolha uma prancha de destino para esta pasta',
  'Camera': 'Câmera',
  'Gallery': 'Galeria',
  'Remove photo': 'Remover foto',
  'Image selected': 'Imagem selecionada',
  'Could not add image: {error}':
      'Não foi possível adicionar a imagem: {error}',
  'Could not save button: {error}':
      'Não foi possível salvar o botão: {error}',
  'This slot already holds a word. Clear it first.':
      'Esta casinha já tem uma palavra. Esvazie-a primeiro.',
  'Save button': 'Salvar botão',
  'Saving…': 'Salvando…',
  'Clear this slot': 'Esvaziar esta casinha',
  'Clear this slot?': 'Esvaziar esta casinha?',
  '"{word}" will be removed and its slot left empty, ready for a new word.':
      '«{word}» será removido e a casinha ficará vazia, pronta para outra '
          'palavra.',
  'Clear slot': 'Esvaziar casinha',
  'Could not clear the button: {error}':
      'Não foi possível esvaziar a casinha: {error}',

  // Settings screen.
  'Touch & display settings': 'Ajustes de toque e tela',
  'Language / Idioma': 'Idioma / Language',
  'Words on the board speak and display in this language.':
      'As palavras da prancha são exibidas e faladas neste idioma.',
  'Tap on release': 'Ativar ao soltar',
  'Slide across the grid and activate the button under your finger when you lift.':
      'Deslize o dedo pela grade e ative o botão que estiver embaixo ao soltar.',
  'Hold delay / tap debounce: {ms} ms':
      'Atraso / antirrepetição: {ms} ms',
  'After a button activates, repeated contacts inside this interval are ignored. Set to 0 ms to turn debounce off.':
      'Depois que um botão é ativado, toques repetidos dentro desse intervalo '
          'são ignorados. Coloque 0 ms para desativar.',
  'Caregiver PIN': 'PIN do cuidador',
  'Set or change the PIN used to protect board editing.':
      'Crie ou altere o PIN que protege a edição das pranchas.',
  'Restore starter boards': 'Restaurar pranchas iniciais',
  'Replace the boards on this tablet with the bundled 7x8 core vocabulary. Caregiver-made buttons are removed; exported backups can restore them.':
      'Substitui as pranchas pelo vocabulário inicial de 7x8. Os botões '
          'criados são removidos; você pode recuperá-los com uma cópia '
          'exportada.',
  'Offline operation': 'Funcionamento offline',
  'Boards, button text, custom photos and these preferences stay on this tablet. Download Android English, Spanish and Portuguese offline speech voices before disconnecting.':
      'As pranchas, os textos, as fotos e estas preferências ficam neste '
          'tablet. Baixe as vozes offline de inglês, espanhol e português no '
          'Android antes de desconectar.',
  'Pictograms': 'Pictogramas',
  'Symbols by ARASAAC (Gobierno de Aragon), CC BY-NC-SA 4.0. They are bundled in the app and never downloaded at runtime.':
      'Símbolos do ARASAAC (Governo de Aragão), CC BY-NC-SA 4.0. Eles vêm '
          'incluídos no app e nunca são baixados.',
  'Replace all boards?': 'Substituir todas as pranchas?',
  'Every board and button on this tablet will be replaced by the starter vocabulary. This cannot be undone unless you exported a backup.':
      'Todas as pranchas e botões deste tablet serão substituídos pelo '
          'vocabulário inicial. Não é possível desfazer, a não ser que você '
          'tenha exportado uma cópia.',
  'Starter boards restored': 'Pranchas iniciais restauradas',

  // Word categories (Fitzgerald key).
  'pronoun': 'pronome',
  'verb': 'verbo',
  'noun': 'substantivo',
  'adjective': 'adjetivo',
  'social': 'social',
  'folder': 'pasta',
  'question': 'pergunta',
  'littleWord': 'palavra curta',
};
