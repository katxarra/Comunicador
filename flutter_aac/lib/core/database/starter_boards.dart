/// Vocabulary used the first time the app runs, and by the
/// "Restore starter boards" action in Settings.
///
/// Layout follows the reference board (7 columns) plus a final row of high
/// value quick words, for 7x8 slots on the home board. `icon` values are slugs
/// under `assets/pictograms/`; when a slug has no bundled image the app falls
/// back to its Material icon mapping.
class StarterButton {
  const StarterButton(this.en, this.es, this.icon, this.type, {this.folder});

  final String en;
  final String es;
  final String icon;

  /// Must match a [WordType] name, e.g. `pronoun`, `littleWord`.
  final String type;

  /// Key of the folder board this button opens, when it is a folder tile.
  final String? folder;
}

class StarterBoard {
  const StarterBoard({
    required this.key,
    required this.name,
    required this.columns,
    required this.rows,
    required this.buttons,
    this.isHome = false,
  });

  final String key;
  final String name;
  final int columns;
  final int rows;
  final bool isHome;
  final List<StarterButton> buttons;
}

const _coreWords = <StarterButton>[
  // Row 1 — pronouns
  StarterButton('I', 'Yo', 'i', 'pronoun'),
  StarterButton('You', 'Tú', 'you', 'pronoun'),
  StarterButton('He', 'Él', 'he', 'pronoun'),
  StarterButton('She', 'Ella', 'she', 'pronoun'),
  StarterButton('We', 'Nosotros', 'we', 'pronoun'),
  StarterButton('They', 'Ellos', 'they', 'pronoun'),
  StarterButton('My', 'Mi', 'my', 'pronoun'),
  // Row 2 — verbs and negation
  StarterButton('Want', 'Quiero', 'want', 'verb'),
  StarterButton('Go', 'Ir', 'go', 'verb'),
  StarterButton('Look', 'Mirar', 'look', 'verb'),
  StarterButton('Make', 'Hacer', 'make', 'verb'),
  StarterButton('Help', 'Ayuda', 'help', 'verb'),
  StarterButton('Like', 'Gustar', 'like', 'verb'),
  StarterButton('Not', 'No', 'not', 'littleWord'),
  // Row 3 — verbs
  StarterButton('Eat', 'Comer', 'eat', 'verb'),
  StarterButton('Drink', 'Beber', 'drink', 'verb'),
  StarterButton('Play', 'Jugar', 'play', 'verb'),
  StarterButton('Read', 'Leer', 'read', 'verb'),
  StarterButton('Sit', 'Sentarse', 'sit', 'verb'),
  StarterButton('Come', 'Venir', 'come', 'verb'),
  StarterButton('Stop', 'Parar', 'stop', 'verb'),
  // Row 4 — descriptors
  StarterButton('Good', 'Bueno', 'good', 'adjective'),
  StarterButton('Bad', 'Malo', 'bad', 'adjective'),
  StarterButton('Big', 'Grande', 'big', 'adjective'),
  StarterButton('Little', 'Pequeño', 'little', 'adjective'),
  StarterButton('Happy', 'Contento', 'happy', 'adjective'),
  StarterButton('Sad', 'Triste', 'sad', 'adjective'),
  StarterButton('More', 'Más', 'more', 'adjective'),
  // Row 5 — questions and social words
  StarterButton('What', 'Qué', 'what', 'question'),
  StarterButton('Where', 'Dónde', 'where', 'question'),
  StarterButton('Who', 'Quién', 'who', 'question'),
  StarterButton('Why', 'Por qué', 'why', 'question'),
  StarterButton('Yes', 'Sí', 'yes', 'social'),
  StarterButton('No', 'No', 'no', 'social'),
  StarterButton('Please', 'Por favor', 'please', 'social'),
  // Row 6 — little words
  StarterButton('In', 'En', 'in', 'littleWord'),
  StarterButton('On', 'Sobre', 'on', 'littleWord'),
  StarterButton('To', 'A', 'to', 'littleWord'),
  StarterButton('With', 'Con', 'with', 'littleWord'),
  StarterButton('For', 'Para', 'for', 'littleWord'),
  StarterButton('And', 'Y', 'and', 'littleWord'),
  StarterButton('Little Words', 'Palabras', 'folder-little-words', 'folder',
      folder: 'littleWords'),
  // Row 7 — category folders
  StarterButton('People', 'Personas', 'folder-people', 'folder', folder: 'people'),
  StarterButton('Actions', 'Acciones', 'folder-actions', 'folder', folder: 'actions'),
  StarterButton('Feelings', 'Sentimientos', 'folder-feelings', 'folder', folder: 'feelings'),
  StarterButton('Food', 'Comida', 'folder-food', 'folder', folder: 'food'),
  StarterButton('Classroom', 'Clase', 'folder-classroom', 'folder', folder: 'classroom'),
  StarterButton('Descriptions', 'Descripción', 'folder-descriptions', 'folder',
      folder: 'descriptions'),
  StarterButton('Places', 'Lugares', 'folder-places', 'folder', folder: 'places'),
  // Row 8 — quick words that the reference board leaves out
  StarterButton('Thank you', 'Gracias', 'thank-you', 'social'),
  StarterButton('Sorry', 'Perdón', 'sorry', 'social'),
  StarterButton('Bathroom', 'Baño', 'bathroom', 'noun'),
  StarterButton('I need', 'Necesito', 'need', 'verb'),
  StarterButton('Different', 'Diferente', 'different', 'adjective'),
  StarterButton('Feel', 'Sentir', 'feel', 'verb'),
  StarterButton('Wait', 'Espera', 'wait', 'verb'),
];

const _people = <StarterButton>[
  StarterButton('Mom', 'Mamá', 'mom', 'noun'),
  StarterButton('Dad', 'Papá', 'dad', 'noun'),
  StarterButton('Grandma', 'Abuela', 'grandma', 'noun'),
  StarterButton('Grandpa', 'Abuelo', 'grandpa', 'noun'),
  StarterButton('Brother', 'Hermano', 'brother', 'noun'),
  StarterButton('Sister', 'Hermana', 'sister', 'noun'),
  StarterButton('Teacher', 'Profesor', 'teacher', 'noun'),
  StarterButton('Friend', 'Amigo', 'friend', 'noun'),
];

const _actions = <StarterButton>[
  StarterButton('Run', 'Correr', 'run', 'verb'),
  StarterButton('Jump', 'Saltar', 'jump', 'verb'),
  StarterButton('Walk', 'Andar', 'walk', 'verb'),
  StarterButton('Sleep', 'Dormir', 'sleep', 'verb'),
  StarterButton('Wash', 'Lavarse', 'wash', 'verb'),
  StarterButton('Write', 'Escribir', 'write', 'verb'),
  StarterButton('Draw', 'Dibujar', 'draw', 'verb'),
  StarterButton('Swim', 'Nadar', 'swim', 'verb'),
];

const _feelings = <StarterButton>[
  StarterButton('Happy', 'Contento', 'happy', 'adjective'),
  StarterButton('Sad', 'Triste', 'sad', 'adjective'),
  StarterButton('Angry', 'Enfadado', 'angry', 'adjective'),
  StarterButton('Scared', 'Asustado', 'scared', 'adjective'),
  StarterButton('Tired', 'Cansado', 'tired', 'adjective'),
  StarterButton('Sick', 'Enfermo', 'sick', 'adjective'),
  StarterButton('Excited', 'Emocionado', 'excited', 'adjective'),
  StarterButton('Calm', 'Tranquilo', 'calm', 'adjective'),
];

const _food = <StarterButton>[
  StarterButton('Apple', 'Manzana', 'apple', 'noun'),
  StarterButton('Banana', 'Plátano', 'banana', 'noun'),
  StarterButton('Bread', 'Pan', 'bread', 'noun'),
  StarterButton('Milk', 'Leche', 'milk', 'noun'),
  StarterButton('Water', 'Agua', 'water', 'noun'),
  StarterButton('Cheese', 'Queso', 'cheese', 'noun'),
  StarterButton('Pasta', 'Macarrones', 'pasta', 'noun'),
  StarterButton('Cookie', 'Galleta', 'cookie', 'noun'),
];

const _classroom = <StarterButton>[
  StarterButton('Book', 'Libro', 'book', 'noun'),
  StarterButton('Pencil', 'Lápiz', 'pencil', 'noun'),
  StarterButton('Scissors', 'Tijeras', 'scissors', 'noun'),
  StarterButton('Glue', 'Pegamento', 'glue', 'noun'),
  StarterButton('Paper', 'Papel', 'paper', 'noun'),
  StarterButton('Backpack', 'Mochila', 'backpack', 'noun'),
  StarterButton('Computer', 'Ordenador', 'computer', 'noun'),
  StarterButton('Chair', 'Silla', 'chair', 'noun'),
];

const _descriptions = <StarterButton>[
  StarterButton('Hot', 'Caliente', 'hot', 'adjective'),
  StarterButton('Cold', 'Frío', 'cold', 'adjective'),
  StarterButton('Dirty', 'Sucio', 'dirty', 'adjective'),
  StarterButton('Clean', 'Limpio', 'clean', 'adjective'),
  StarterButton('Fast', 'Rápido', 'fast', 'adjective'),
  StarterButton('Slow', 'Lento', 'slow', 'adjective'),
  StarterButton('Loud', 'Ruidoso', 'loud', 'adjective'),
  StarterButton('Quiet', 'Silencio', 'quiet', 'adjective'),
];

const _places = <StarterButton>[
  StarterButton('Home', 'Casa', 'house', 'noun'),
  StarterButton('School', 'Colegio', 'school', 'noun'),
  StarterButton('Park', 'Parque', 'park', 'noun'),
  StarterButton('Shop', 'Tienda', 'shop', 'noun'),
  StarterButton('Hospital', 'Hospital', 'hospital', 'noun'),
  StarterButton('Playground', 'Parque infantil', 'playground', 'noun'),
  StarterButton('Car', 'Coche', 'car', 'noun'),
  StarterButton('Bus', 'Autobús', 'bus', 'noun'),
];

const _littleWords = <StarterButton>[
  StarterButton('The', 'El', 'the', 'littleWord'),
  StarterButton('A', 'Un', 'a', 'littleWord'),
  StarterButton('Some', 'Alguno', 'some', 'littleWord'),
  StarterButton('Very', 'Muy', 'very', 'littleWord'),
  StarterButton('Too', 'Demasiado', 'too', 'littleWord'),
  StarterButton('Again', 'Otra vez', 'again', 'littleWord'),
  StarterButton('Here', 'Aquí', 'here', 'littleWord'),
  StarterButton('There', 'Allí', 'there', 'littleWord'),
];

const starterBoards = <StarterBoard>[
  StarterBoard(
    key: 'home',
    name: 'Core Words',
    columns: 7,
    rows: 8,
    isHome: true,
    buttons: _coreWords,
  ),
  StarterBoard(key: 'people', name: 'People', columns: 4, rows: 2, buttons: _people),
  StarterBoard(key: 'actions', name: 'Actions', columns: 4, rows: 2, buttons: _actions),
  StarterBoard(
    key: 'feelings', name: 'Feelings', columns: 4, rows: 2, buttons: _feelings),
  StarterBoard(key: 'food', name: 'Food', columns: 4, rows: 2, buttons: _food),
  StarterBoard(
    key: 'classroom', name: 'Classroom', columns: 4, rows: 2, buttons: _classroom),
  StarterBoard(
    key: 'descriptions', name: 'Descriptions', columns: 4, rows: 2, buttons: _descriptions),
  StarterBoard(key: 'places', name: 'Places', columns: 4, rows: 2, buttons: _places),
  StarterBoard(
    key: 'littleWords', name: 'Little Words', columns: 4, rows: 2, buttons: _littleWords),
];
