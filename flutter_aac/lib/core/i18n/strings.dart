/// Single place for every visible string in the app.
///
/// The English text doubles as the lookup key, so screens can keep writing
/// `tr(language, 'Speak')` and only Spanish needs an entry. A missing key falls
/// back to the English text instead of showing an empty button.
library;

const Map<String, String> _es = <String, String>{
  // Navigation, message window and toolbar.
  'Home': 'Inicio',
  'Speak': 'Hablar',
  'Stop': 'Parar',
  'Clear': 'Limpiar',
  'History': 'Historial',
  'Type': 'Escribir',
  'Edit': 'Editar',
  'Lock': 'Bloquear',
  'Settings': 'Ajustes',
  'Cancel': 'Cancelar',
  'Add': 'Añadir',
  'Continue': 'Continuar',
  'Tap words to build a message': 'Toca palabras para crear un mensaje',
  'Edit mode: tap a tile to change it, or an empty slot to add one.':
      'Modo edición: toca una casilla para cambiarla o una vacía para crear.',
  'Lock editing': 'Bloquear edición',
  'Message history': 'Historial de mensajes',
  'Nothing spoken yet.': 'Todavía no has dicho nada.',
  'Clear history': 'Borrar historial',
  'Type a message': 'Escribir un mensaje',
  'Words are added to the message bar': 'Las palabras se añaden a la barra',
  'Boards': 'Tableros',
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
  'English speech text (optional)': 'Texto hablado en inglés (opcional)',
  'Spanish speech text (optional)': 'Texto hablado en español (opcional)',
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
  'Boards, button text, custom photos and these preferences stay on this tablet. Download Android English and Spanish offline speech voices before disconnecting.':
      'Los tableros, los textos, las fotos y estas preferencias se quedan en '
          'este tablet. Descarga las voces sin conexión en inglés y español de '
          'Android antes de desconectarte.',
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

/// Translates [key] to the given [language]. English is the key itself.
String tr(String language, String key) {
  if (language != 'es') return key;
  return _es[key] ?? key;
}

/// Same as [tr], but fills `{name}` placeholders with [args].
String trArgs(String language, String key, Map<String, String> args) {
  var text = tr(language, key);
  args.forEach((name, value) {
    text = text.replaceAll('{$name}', value);
  });
  return text;
}
