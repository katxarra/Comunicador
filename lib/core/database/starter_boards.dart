/// Vocabulary used the first time the app runs, and by the
/// "Restore starter boards" action in Settings.
///
/// Layout follows the reference board (7 columns) plus a final row of high
/// value quick words, for 7x8 slots on the home board. `icon` values are slugs
/// under `assets/pictograms/`; when a slug has no bundled image the app falls
/// back to its Material icon mapping.
///
/// Every word carries English, Spanish and Portuguese labels so the language
/// switch in Settings changes the board itself, not only the app chrome.
class StarterButton {
  const StarterButton(this.en, this.es, this.pt, this.icon, this.type,
      {this.folder});

  final String en, es, pt;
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
    required this.nameEs,
    required this.namePt,
    required this.columns,
    required this.rows,
    required this.buttons,
    this.isHome = false,
  });

  final String key;
  final String name, nameEs, namePt;
  final int columns;
  final int rows;
  final bool isHome;
  final List<StarterButton> buttons;
}

/// Level a fresh install starts at.
///
/// Fifteen words in a 3×5 grid is the smallest board that still lets someone
/// say something useful. The caregiver raises it from Settings; existing
/// tablets are migrated to the highest level instead, so no word disappears
/// from a board that is already in use.
const int kStarterLevel = 1;

/// Core vocabulary in the order it becomes reachable.
///
/// The list is a single sequence, not a set of independent rows: level 1 draws
/// the first 15 entries, level 2 the first 24, level 3 the first 35 and level 4
/// all 56. Words therefore keep their order as the grid grows, and the folder
/// row only appears at the highest level together with the quick words.
const _coreWords = <StarterButton>[
  // Level 1 — the fifteen words a beginner starts with.
  StarterButton('I', 'Yo', 'Eu', 'i', 'pronoun'),
  StarterButton('You', 'Tú', 'Você', 'you', 'pronoun'),
  StarterButton('My', 'Mi', 'Meu', 'my', 'pronoun'),
  StarterButton('Want', 'Quiero', 'Quero', 'want', 'verb'),
  StarterButton('Go', 'Voy', 'Vou', 'go', 'verb'),
  StarterButton('More', 'Más', 'Mais', 'more', 'adjective'),
  StarterButton('Stop', 'Paro', 'Paro', 'stop', 'verb'),
  StarterButton('Help', 'Ayuda', 'Ajuda', 'help', 'verb'),
  StarterButton('Like', 'Me gusta', 'Gosto', 'like', 'verb'),
  StarterButton('No', 'No', 'Não', 'no', 'social'),
  StarterButton('Yes', 'Sí', 'Sim', 'yes', 'social'),
  StarterButton('Please', 'Por favor', 'Por favor', 'please', 'social'),
  StarterButton('Look', 'Miro', 'Olho', 'look', 'verb'),
  StarterButton('Eat', 'Como', 'Como', 'eat', 'verb'),
  StarterButton('We', 'Nosotros', 'Nós', 'we', 'pronoun'),
  // Level 2 — grow to 24 by adding people and daily verbs.
  StarterButton('He', 'Él', 'Ele', 'he', 'pronoun'),
  StarterButton('She', 'Ella', 'Ela', 'she', 'pronoun'),
  StarterButton('They', 'Ellos', 'Eles', 'they', 'pronoun'),
  StarterButton('Drink', 'Bebo', 'Bebo', 'drink', 'verb'),
  StarterButton('Play', 'Juego', 'Brinco', 'play', 'verb'),
  StarterButton('Come', 'Vengo', 'Venho', 'come', 'verb'),
  StarterButton('Sit', 'Sentarse', 'Sentar', 'sit', 'verb'),
  StarterButton('Read', 'Leo', 'Leio', 'read', 'verb'),
  StarterButton('Make', 'Hago', 'Faço', 'make', 'verb'),
  // Level 3 — grow to 35 with negation, descriptors and questions.
  StarterButton('Not', 'No', 'Não', 'not', 'littleWord'),
  StarterButton('Good', 'Bueno', 'Bom', 'good', 'adjective'),
  StarterButton('Bad', 'Malo', 'Mau', 'bad', 'adjective'),
  StarterButton('Big', 'Grande', 'Grande', 'big', 'adjective'),
  StarterButton('Little', 'Pequeño', 'Pequeno', 'little', 'adjective'),
  StarterButton('Happy', 'Contento', 'Feliz', 'happy', 'adjective'),
  StarterButton('Sad', 'Triste', 'Triste', 'sad', 'adjective'),
  StarterButton('What', 'Qué', 'O quê', 'what', 'question'),
  StarterButton('Where', 'Dónde', 'Onde', 'where', 'question'),
  StarterButton('Who', 'Quién', 'Quem', 'who', 'question'),
  StarterButton('Why', 'Por qué', 'Por quê', 'why', 'question'),
  // Level 4 — little words, then the folder row, then the quick words.
  StarterButton('In', 'En', 'Em', 'in', 'littleWord'),
  StarterButton('On', 'Sobre', 'Sobre', 'on', 'littleWord'),
  StarterButton('To', 'A', 'Para', 'to', 'littleWord'),
  StarterButton('With', 'Con', 'Com', 'with', 'littleWord'),
  StarterButton('For', 'Para', 'Para', 'for', 'littleWord'),
  StarterButton('And', 'Y', 'E', 'and', 'littleWord'),
  // Category folders close level 4, so the seventh-level user gets a full 6x8
  // board with a way in to every category.
  StarterButton('People', 'Personas', 'Pessoas', 'folder-people', 'folder',
      folder: 'people'),
  StarterButton('Verbs', 'Verbos', 'Verbos', 'folder-actions', 'folder',
      folder: 'actions'),
  StarterButton('Feelings', 'Sentimientos', 'Sentimentos', 'folder-feelings',
      'folder',
      folder: 'feelings'),
  StarterButton('Food', 'Comida', 'Comida', 'folder-food', 'folder',
      folder: 'food'),
  StarterButton('Classroom', 'Clase', 'Sala de aula', 'folder-classroom',
      'folder',
      folder: 'classroom'),
  StarterButton('Descriptions', 'Descripción', 'Descrição',
      'folder-descriptions', 'folder',
      folder: 'descriptions'),
  StarterButton('Places', 'Lugares', 'Lugares', 'folder-places', 'folder',
      folder: 'places'),
  // Level 5 — the last folder plus the quick words kept from the first seed.
  StarterButton('Little Words', 'Palabras', 'Palavras', 'folder-little-words',
      'folder',
      folder: 'littleWords'),
  StarterButton('Thank you', 'Gracias', 'Obrigado', 'thank-you', 'social'),
  StarterButton('Sorry', 'Perdón', 'Desculpa', 'sorry', 'social'),
  StarterButton('Bathroom', 'Baño', 'Banheiro', 'bathroom', 'noun'),
  StarterButton('I need', 'Necesito', 'Preciso', 'need', 'verb'),
  StarterButton('Different', 'Diferente', 'Diferente', 'different',
      'adjective'),
  StarterButton('Feel', 'Siento', 'Sinto', 'feel', 'verb'),
  StarterButton('Wait', 'Espera', 'Espera', 'wait', 'verb'),
];

const _people = <StarterButton>[
  StarterButton('Mom', 'Mamá', 'Mamãe', 'mom', 'noun'),
  StarterButton('Dad', 'Papá', 'Papai', 'dad', 'noun'),
  StarterButton('Grandma', 'Abuela', 'Vovó', 'grandma', 'noun'),
  StarterButton('Grandpa', 'Abuelo', 'Vovô', 'grandpa', 'noun'),
  StarterButton('Brother', 'Hermano', 'Irmão', 'brother', 'noun'),
  StarterButton('Sister', 'Hermana', 'Irmã', 'sister', 'noun'),
  StarterButton('Teacher', 'Profesor', 'Professor', 'teacher', 'noun'),
  StarterButton('Friend', 'Amigo', 'Amigo', 'friend', 'noun'),
];

/// High-frequency verbs, ordered the way Proloquo2Go groups its Verbs folder:
/// manipulation first, then movement, daily living and social play. Keeping
/// the position of a verb stable is what lets the user build motor memory, so
/// new words are appended inside these rows instead of reshuffling the set.
const _actions = <StarterButton>[
  // Row 1 — manipulating objects
  StarterButton('Open', 'Abrir', 'Abrir', 'open', 'verb'),
  StarterButton('Close', 'Cerrar', 'Fechar', 'close', 'verb'),
  StarterButton('Give', 'Dar', 'Dar', 'give', 'verb'),
  StarterButton('Take', 'Tomar', 'Pegar', 'take', 'verb'),
  StarterButton('Put', 'Poner', 'Pôr', 'put', 'verb'),
  StarterButton('Listen', 'Escuchar', 'Escutar', 'listen', 'verb'),
  // Row 2 — movement
  StarterButton('Run', 'Correr', 'Correr', 'run', 'verb'),
  StarterButton('Jump', 'Saltar', 'Pular', 'jump', 'verb'),
  StarterButton('Walk', 'Andar', 'Caminhar', 'walk', 'verb'),
  StarterButton('Swim', 'Nadar', 'Nadar', 'swim', 'verb'),
  StarterButton('Ride', 'Montar', 'Montar', 'ride', 'verb'),
  StarterButton('Dance', 'Bailar', 'Dançar', 'dance', 'verb'),
  // Row 3 — daily living and school
  StarterButton('Wash', 'Lavarse', 'Lavar-se', 'wash', 'verb'),
  StarterButton('Sleep', 'Dormir', 'Dormir', 'sleep', 'verb'),
  StarterButton('Write', 'Escribir', 'Escrever', 'write', 'verb'),
  StarterButton('Draw', 'Dibujar', 'Desenhar', 'draw', 'verb'),
  StarterButton('Cut', 'Cortar', 'Cortar', 'cut', 'verb'),
  StarterButton('Talk', 'Hablar', 'Falar', 'talk', 'verb'),
  // Row 4 — social play
  StarterButton('Sing', 'Cantar', 'Cantar', 'sing', 'verb'),
  StarterButton('Hug', 'Abrazar', 'Abraçar', 'hug', 'verb'),
  StarterButton('Push', 'Empujar', 'Empurrar', 'push', 'verb'),
  StarterButton('Pull', 'Tirar', 'Puxar', 'pull', 'verb'),
  StarterButton('Throw', 'Lanzar', 'Jogar', 'throw', 'verb'),
  StarterButton('Catch', 'Atrapar', 'Agarrar', 'catch', 'verb'),
];

const _feelings = <StarterButton>[
  StarterButton('Happy', 'Contento', 'Feliz', 'happy', 'adjective'),
  StarterButton('Sad', 'Triste', 'Triste', 'sad', 'adjective'),
  StarterButton('Angry', 'Enfadado', 'Bravo', 'angry', 'adjective'),
  StarterButton('Scared', 'Asustado', 'Assustado', 'scared', 'adjective'),
  StarterButton('Tired', 'Cansado', 'Cansado', 'tired', 'adjective'),
  StarterButton('Sick', 'Enfermo', 'Doente', 'sick', 'adjective'),
  StarterButton('Excited', 'Emocionado', 'Animado', 'excited', 'adjective'),
  StarterButton('Calm', 'Tranquilo', 'Calmo', 'calm', 'adjective'),
];

const _food = <StarterButton>[
  StarterButton('Apple', 'Manzana', 'Maçã', 'apple', 'noun'),
  StarterButton('Banana', 'Plátano', 'Banana', 'banana', 'noun'),
  StarterButton('Bread', 'Pan', 'Pão', 'bread', 'noun'),
  StarterButton('Milk', 'Leche', 'Leite', 'milk', 'noun'),
  StarterButton('Water', 'Agua', 'Água', 'water', 'noun'),
  StarterButton('Cheese', 'Queso', 'Queijo', 'cheese', 'noun'),
  StarterButton('Pasta', 'Macarrones', 'Macarrão', 'pasta', 'noun'),
  StarterButton('Cookie', 'Galleta', 'Biscoito', 'cookie', 'noun'),
];

const _classroom = <StarterButton>[
  StarterButton('Book', 'Libro', 'Livro', 'book', 'noun'),
  StarterButton('Pencil', 'Lápiz', 'Lápis', 'pencil', 'noun'),
  StarterButton('Scissors', 'Tijeras', 'Tesoura', 'scissors', 'noun'),
  StarterButton('Glue', 'Pegamento', 'Cola', 'glue', 'noun'),
  StarterButton('Paper', 'Papel', 'Papel', 'paper', 'noun'),
  StarterButton('Backpack', 'Mochila', 'Mochila', 'backpack', 'noun'),
  StarterButton('Computer', 'Ordenador', 'Computador', 'computer', 'noun'),
  StarterButton('Chair', 'Silla', 'Cadeira', 'chair', 'noun'),
];

const _descriptions = <StarterButton>[
  StarterButton('Hot', 'Caliente', 'Quente', 'hot', 'adjective'),
  StarterButton('Cold', 'Frío', 'Frio', 'cold', 'adjective'),
  StarterButton('Dirty', 'Sucio', 'Sujo', 'dirty', 'adjective'),
  StarterButton('Clean', 'Limpio', 'Limpo', 'clean', 'adjective'),
  StarterButton('Fast', 'Rápido', 'Rápido', 'fast', 'adjective'),
  StarterButton('Slow', 'Lento', 'Lento', 'slow', 'adjective'),
  StarterButton('Loud', 'Ruidoso', 'Barulhento', 'loud', 'adjective'),
  StarterButton('Quiet', 'Silencio', 'Silêncio', 'quiet', 'adjective'),
];

const _places = <StarterButton>[
  StarterButton('Home', 'Casa', 'Casa', 'house', 'noun'),
  StarterButton('School', 'Colegio', 'Escola', 'school', 'noun'),
  StarterButton('Park', 'Parque', 'Parque', 'park', 'noun'),
  StarterButton('Shop', 'Tienda', 'Loja', 'shop', 'noun'),
  StarterButton('Hospital', 'Hospital', 'Hospital', 'hospital', 'noun'),
  StarterButton('Playground', 'Parque infantil', 'Parquinho', 'playground',
      'noun'),
  StarterButton('Car', 'Coche', 'Carro', 'car', 'noun'),
  StarterButton('Bus', 'Autobús', 'Ônibus', 'bus', 'noun'),
];

const _littleWords = <StarterButton>[
  StarterButton('The', 'El', 'O', 'the', 'littleWord'),
  StarterButton('A', 'Un', 'Um', 'a', 'littleWord'),
  StarterButton('Some', 'Alguno', 'Algum', 'some', 'littleWord'),
  StarterButton('Very', 'Muy', 'Muito', 'very', 'littleWord'),
  StarterButton('Too', 'Demasiado', 'Demais', 'too', 'littleWord'),
  StarterButton('Again', 'Otra vez', 'De novo', 'again', 'littleWord'),
  StarterButton('Here', 'Aquí', 'Aqui', 'here', 'littleWord'),
  StarterButton('There', 'Allí', 'Lá', 'there', 'littleWord'),
];

const starterBoards = <StarterBoard>[
  StarterBoard(
    key: 'home',
    name: 'Core Words',
    nameEs: 'Palabras básicas',
    namePt: 'Palavras básicas',
    columns: 7,
    rows: 8,
    isHome: true,
    buttons: _coreWords,
  ),
  StarterBoard(
    key: 'people',
    name: 'People',
    nameEs: 'Personas',
    namePt: 'Pessoas',
    columns: 4,
    rows: 2,
    buttons: _people,
  ),
  StarterBoard(
    key: 'actions',
    // The Verbs folder is the largest starter folder, like the verb page of
    // the reference app, so it uses a 6x4 grid (24 verbs) instead of 4x2.
    name: 'Verbs',
    nameEs: 'Verbos',
    namePt: 'Verbos',
    columns: 6,
    rows: 4,
    buttons: _actions,
  ),
  StarterBoard(
    key: 'feelings',
    name: 'Feelings',
    nameEs: 'Sentimientos',
    namePt: 'Sentimentos',
    columns: 4,
    rows: 2,
    buttons: _feelings,
  ),
  StarterBoard(
    key: 'food',
    name: 'Food',
    nameEs: 'Comida',
    namePt: 'Comida',
    columns: 4,
    rows: 2,
    buttons: _food,
  ),
  StarterBoard(
    key: 'classroom',
    name: 'Classroom',
    nameEs: 'Clase',
    namePt: 'Sala de aula',
    columns: 4,
    rows: 2,
    buttons: _classroom,
  ),
  StarterBoard(
    key: 'descriptions',
    name: 'Descriptions',
    nameEs: 'Descripción',
    namePt: 'Descrição',
    columns: 4,
    rows: 2,
    buttons: _descriptions,
  ),
  StarterBoard(
    key: 'places',
    name: 'Places',
    nameEs: 'Lugares',
    namePt: 'Lugares',
    columns: 4,
    rows: 2,
    buttons: _places,
  ),
  StarterBoard(
    key: 'littleWords',
    name: 'Little Words',
    nameEs: 'Palabras',
    namePt: 'Palavras',
    columns: 4,
    rows: 2,
    buttons: _littleWords,
  ),
];
