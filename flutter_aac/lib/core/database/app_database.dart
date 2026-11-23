import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/aac_board.dart';
import '../models/aac_button.dart';

class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();
  Database? _db;

  Future<Directory> get documentsDirectory => getApplicationDocumentsDirectory();

  Future<File> get databaseFile async {
    final directory = await documentsDirectory;
    return File(p.join(directory.path, 'offline_aac.db'));
  }

  Future<Directory> get imagesDirectory async {
    final directory = await documentsDirectory;
    return Directory(p.join(directory.path, 'aac_images'));
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final file = await databaseFile;
    _db = await openDatabase(
      file.path,
      version: 3,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE boards (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            grid_columns INTEGER NOT NULL CHECK(grid_columns IN (4, 6, 8)),
            grid_rows INTEGER NOT NULL DEFAULT 4,
            is_home INTEGER NOT NULL DEFAULT 0 CHECK(is_home IN (0, 1))
          )
        ''');
        await db.execute('''
          CREATE TABLE buttons (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            board_id INTEGER NOT NULL REFERENCES boards(id) ON DELETE CASCADE,
            position_index INTEGER NOT NULL CHECK(position_index >= 0),
            label_en TEXT NOT NULL,
            label_es TEXT NOT NULL,
            speech_text_en TEXT NOT NULL,
            speech_text_es TEXT NOT NULL,
            icon_name TEXT NOT NULL,
            custom_image_path TEXT,
            word_type TEXT NOT NULL CHECK(word_type IN
              ('pronoun', 'verb', 'noun', 'adjective', 'social', 'folder')),
            target_board_id INTEGER REFERENCES boards(id),
            UNIQUE(board_id, position_index)
          )
        ''');
        await db.execute('CREATE INDEX buttons_board_order ON buttons(board_id, position_index)');
        await _seed(db);
        await _seedExpandedFolders(db);
        await _createSettings(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createSettings(db);
        }
        if (oldVersion < 3) {
          await _seedExpandedFolders(db);
        }
      },
    );
    return _db!;
  }

  Future<void> closeForRestore() async {
    final current = _db;
    _db = null;
    if (current != null && current.isOpen) {
      await current.close();
    }
  }

  Future<void> reopen() async {
    await closeForRestore();
    await database;
  }

  Future<void> _createSettings(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        setting_key TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL
      )
    ''');
    const defaults = <String, String>{
      'language': 'en',
      'adult_mode': '0',
      'tap_on_release': '0',
      'hold_delay_ms': '0',
    };
    for (final entry in defaults.entries) {
      await db.insert(
        'app_settings',
        {'setting_key': entry.key, 'setting_value': entry.value},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<Map<String, String>> settings() async {
    final rows = await (await database).query('app_settings');
    return {
      for (final row in rows)
        row['setting_key'] as String: row['setting_value'] as String,
    };
  }

  Future<void> saveSetting(String key, String value) async {
    const allowedKeys = {
      'language',
      'adult_mode',
      'tap_on_release',
      'hold_delay_ms',
      'caregiver_pin_salt',
      'caregiver_pin_hash',
      'caregiver_pin_failed_attempts',
      'caregiver_pin_lockout_until',
    };
    if (!allowedKeys.contains(key)) {
      throw ArgumentError.value(key, 'key', 'Unknown AAC setting');
    }
    await (await database).insert(
      'app_settings',
      {'setting_key': key, 'setting_value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _seed(Database db) async {
    final home = await db.insert('boards', {
      'name': 'Core Words', 'grid_columns': 6, 'grid_rows': 4, 'is_home': 1,
    });
    final food = await db.insert('boards', {
      'name': 'Food', 'grid_columns': 4, 'grid_rows': 2, 'is_home': 0,
    });
    final places = await db.insert('boards', {
      'name': 'Places', 'grid_columns': 4, 'grid_rows': 2, 'is_home': 0,
    });

    final core = <List<Object?>>[
      ['I','Yo','I','Yo','person','pronoun',null],
      ['Want','Quiero','want','quiero','favorite','verb',null],
      ['More','Más','more','más','add-circle','adjective',null],
      ['Stop','Parar','stop','parar','stop-circle','social',null],
      ['Go','Ir','go','ir','directions-walk','verb',null],
      ['Help','Ayuda','help','ayuda','help','social',null],
      ['Yes','Sí','yes','sí','check-circle','social',null],
      ['No','No','no','no','cancel','social',null],
      ['Eat','Comer','eat','comer','restaurant','verb',null],
      ['Drink','Beber','drink','beber','local-drink','verb',null],
      ['Like','Gustar','like','gustar','favorite-border','verb',null],
      ['Feel','Sentir','feel','sentir','mood','verb',null],
      ['You','Tú','you','tú','person-outline','pronoun',null],
      ['We','Nosotros','we','nosotros','groups','pronoun',null],
      ['I need','Necesito','I need','necesito','handshake','verb',null],
      ['Different','Diferente','different','diferente','change-circle','adjective',null],
      ['Happy','Contento','happy','contento','sentiment-satisfied','adjective',null],
      ['Sad','Triste','sad','triste','sentiment-dissatisfied','adjective',null],
      ['Please','Por favor','please','por favor','waving-hand','social',null],
      ['Thank you','Gracias','thank you','gracias','volunteer-activism','social',null],
      ['Bathroom','Baño','bathroom','baño','wc','noun',null],
      ['Food','Comida','Food','Comida','restaurant-menu','folder',food],
      ['Places','Lugares','Places','Lugares','place','folder',places],
      ['Play','Jugar','play','jugar','toys','verb',null],
    ];
    for (var i = 0; i < core.length; i++) {
      await _insertSeedButton(db, home, i, core[i]);
    }

    const foodWords = [
      ['Apple','Manzana','apple','manzana','apple','noun'],
      ['Banana','Plátano','banana','plátano','eco','noun'],
      ['Bread','Pan','bread','pan','bakery-dining','noun'],
      ['Water','Agua','water','agua','water-drop','noun'],
      ['Milk','Leche','milk','leche','local-drink','noun'],
      ['Rice','Arroz','rice','arroz','rice-bowl','noun'],
      ['Sandwich','Bocadillo','sandwich','bocadillo','lunch-dining','noun'],
      ['Cookie','Galleta','cookie','galleta','cookie','noun'],
    ];
    const placeWords = [
      ['Home','Casa','home','casa','home','noun'],
      ['School','Colegio','school','colegio','school','noun'],
      ['Park','Parque','park','parque','park','noun'],
      ['Bathroom','Baño','bathroom','baño','wc','noun'],
      ['Shop','Tienda','shop','tienda','store','noun'],
      ['Hospital','Hospital','hospital','hospital','local-hospital','noun'],
      ['Grandma','Abuela','grandma','abuela','elderly','noun'],
      ['Outside','Fuera','outside','fuera','park','noun'],
    ];
    for (var i = 0; i < 8; i++) {
      await _insertSeedButton(db, food, i, foodWords[i]);
      await _insertSeedButton(db, places, i, placeWords[i]);
    }
  }

  // Adds a category-first AAC vocabulary without deleting any caregiver data.
  // The migration only appends new folders and boards to the existing database.
  Future<void> _seedExpandedFolders(DatabaseExecutor db) async {
    final homeRows = await db.query(
      'boards',
      columns: ['id'],
      where: 'is_home = 1',
      limit: 1,
    );
    if (homeRows.isEmpty) return;
    final homeId = homeRows.first['id'] as int;
    await db.update('boards', {'grid_columns': 8, 'grid_rows': 4},
        where: 'id = ?', whereArgs: [homeId]);

    const categories = <Map<String, Object>>[
      {
        'en': 'People', 'es': 'Personas', 'icon': 'groups',
        'words': [
          ['Mum','Mamá','mum','mamá','woman','noun'],
          ['Dad','Papá','dad','papá','man','noun'],
          ['Family','Familia','family','familia','groups','noun'],
          ['Friend','Amigo','friend','amigo','person','noun'],
          ['Teacher','Profesor','teacher','profesor','school','noun'],
          ['Child','Niño','child','niño','child-care','noun'],
          ['Grandma','Abuela','grandma','abuela','elderly','noun'],
          ['Grandpa','Abuelo','grandpa','abuelo','elderly','noun'],
          ['Boy','Niño','boy','niño','boy','noun'],
          ['Girl','Niña','girl','niña','girl','noun'],
          ['Baby','Bebé','baby','bebé','child-friendly','noun'],
          ['People','Personas','people','personas','groups','noun'],
        ],
      },
      {
        'en': 'Actions', 'es': 'Acciones', 'icon': 'directions-run',
        'words': [
          ['Go','Ir','go','ir','directions-walk','verb'],
          ['Come','Venir','come','venir','login','verb'],
          ['Eat','Comer','eat','comer','restaurant','verb'],
          ['Drink','Beber','drink','beber','local-drink','verb'],
          ['Play','Jugar','play','jugar','toys','verb'],
          ['Look','Mirar','look','mirar','visibility','verb'],
          ['Listen','Escuchar','listen','escuchar','hearing','verb'],
          ['Sleep','Dormir','sleep','dormir','bedtime','verb'],
          ['Stop','Parar','stop','parar','stop-circle','verb'],
          ['Open','Abrir','open','abrir','door-front','verb'],
          ['Close','Cerrar','close','cerrar','close','verb'],
          ['Help','Ayudar','help','ayudar','help','verb'],
        ],
      },
      {
        'en': 'Things', 'es': 'Cosas', 'icon': 'category',
        'words': [
          ['Toy','Juguete','toy','juguete','toys','noun'],
          ['Book','Libro','book','libro','menu-book','noun'],
          ['Phone','Teléfono','phone','teléfono','phone-android','noun'],
          ['Tablet','Tableta','tablet','tableta','tablet','noun'],
          ['Ball','Pelota','ball','pelota','sports-soccer','noun'],
          ['Clothes','Ropa','clothes','ropa','checkroom','noun'],
          ['Shoes','Zapatos','shoes','zapatos','steps','noun'],
          ['Bag','Bolso','bag','bolso','shopping-bag','noun'],
          ['Music','Música','music','música','music-note','noun'],
          ['TV','Tele','TV','tele','tv','noun'],
          ['Keys','Llaves','keys','llaves','key','noun'],
          ['Chair','Silla','chair','silla','chair','noun'],
        ],
      },
      {
        'en': 'Feelings', 'es': 'Emociones', 'icon': 'mood',
        'words': [
          ['Happy','Contento','happy','contento','sentiment-satisfied','adjective'],
          ['Sad','Triste','sad','triste','sentiment-dissatisfied','adjective'],
          ['Angry','Enfadado','angry','enfadado','mood-bad','adjective'],
          ['Scared','Asustado','scared','asustado','sentiment-very-dissatisfied','adjective'],
          ['Tired','Cansado','tired','cansado','bedtime','adjective'],
          ['Sick','Enfermo','sick','enfermo','sick','adjective'],
          ['Excited','Ilusionado','excited','ilusionado','celebration','adjective'],
          ['Calm','Tranquilo','calm','tranquilo','self-improvement','adjective'],
          ['Worried','Preocupado','worried','preocupado','psychology','adjective'],
          ['Bored','Aburrido','bored','aburrido','sentiment-neutral','adjective'],
          ['Surprised','Sorprendido','surprised','sorprendido','sentiment-surprised','adjective'],
          ['Love','Amor','love','amor','favorite','adjective'],
        ],
      },
      {
        'en': 'Describing', 'es': 'Describir', 'icon': 'palette',
        'words': [
          ['Big','Grande','big','grande','zoom-out-map','adjective'],
          ['Small','Pequeño','small','pequeño','zoom-in-map','adjective'],
          ['Hot','Caliente','hot','caliente','local-fire-department','adjective'],
          ['Cold','Frío','cold','frío','ac-unit','adjective'],
          ['Good','Bueno','good','bueno','thumb-up','adjective'],
          ['Bad','Malo','bad','malo','thumb-down','adjective'],
          ['Fast','Rápido','fast','rápido','speed','adjective'],
          ['Slow','Lento','slow','lento','slow-motion-video','adjective'],
          ['More','Más','more','más','add-circle','adjective'],
          ['Different','Diferente','different','diferente','change-circle','adjective'],
          ['Same','Igual','same','igual','drag-handle','adjective'],
          ['Beautiful','Bonito','beautiful','bonito','auto-awesome','adjective'],
        ],
      },
      {
        'en': 'Social', 'es': 'Social', 'icon': 'waving-hand',
        'words': [
          ['Hello','Hola','hello','hola','waving-hand','social'],
          ['Goodbye','Adiós','goodbye','adiós','waving-hand','social'],
          ['Please','Por favor','please','por favor','volunteer-activism','social'],
          ['Thank you','Gracias','thank you','gracias','favorite','social'],
          ['Sorry','Perdón','sorry','perdón','sentiment-sad','social'],
          ['Yes','Sí','yes','sí','check-circle','social'],
          ['No','No','no','no','cancel','social'],
          ['Maybe','Quizá','maybe','quizá','help-outline','social'],
          ['I like','Me gusta','I like','me gusta','favorite','social'],
          ['I don’t like','No me gusta','I don’t like','no me gusta','heart-broken','social'],
          ['Wait','Espera','wait','espera','hourglass-empty','social'],
          ['Again','Otra vez','again','otra vez','replay','social'],
        ],
      },
      {
        'en': 'Body', 'es': 'Cuerpo', 'icon': 'accessibility-new',
        'words': [
          ['Head','Cabeza','head','cabeza','face','noun'],
          ['Hand','Mano','hand','mano','back-hand','noun'],
          ['Foot','Pie','foot','pie','footprint','noun'],
          ['Eyes','Ojos','eyes','ojos','visibility','noun'],
          ['Mouth','Boca','mouth','boca','face','noun'],
          ['Ears','Orejas','ears','orejas','hearing','noun'],
          ['Tummy','Barriga','tummy','barriga','stomach','noun'],
          ['Toilet','Aseo','toilet','aseo','wc','noun'],
          ['Pain','Dolor','pain','dolor','healing','noun'],
          ['Hungry','Tengo hambre','hungry','tengo hambre','restaurant','adjective'],
          ['Thirsty','Tengo sed','thirsty','tengo sed','water-drop','adjective'],
          ['Wash','Lavar','wash','lavar','wash','verb'],
        ],
      },
      {
        'en': 'Time', 'es': 'Tiempo', 'icon': 'schedule',
        'words': [
          ['Now','Ahora','now','ahora','schedule','noun'],
          ['Later','Luego','later','luego','update','noun'],
          ['Today','Hoy','today','hoy','today','noun'],
          ['Tomorrow','Mañana','tomorrow','mañana','event','noun'],
          ['Yesterday','Ayer','yesterday','ayer','history','noun'],
          ['Morning','Mañana','morning','mañana','wb-sunny','noun'],
          ['Afternoon','Tarde','afternoon','tarde','wb-cloudy','noun'],
          ['Night','Noche','night','noche','bedtime','noun'],
          ['Soon','Pronto','soon','pronto','hourglass-top','noun'],
          ['Wait','Esperar','wait','esperar','hourglass-empty','verb'],
          ['Finished','Terminado','finished','terminado','done-all','adjective'],
          ['Again','Otra vez','again','otra vez','replay','adjective'],
        ],
      },
    ];

    for (var i = 0; i < categories.length; i++) {
      final category = categories[i];
      final nameEn = category['en']! as String;
      final nameEs = category['es']! as String;
      final existing = await db.query('boards', where: 'name = ?', whereArgs: [nameEn], limit: 1);
      if (existing.isNotEmpty) continue;
      final boardId = await db.insert('boards', {
        'name': nameEn, 'grid_columns': 4, 'grid_rows': 3, 'is_home': 0,
      });
      await _insertSeedButton(db, homeId, 24 + i, [
        nameEn, nameEs, nameEn, nameEs, category['icon']!, 'folder', boardId,
      ]);
      final words = category['words']! as List<List<String>>;
      for (var index = 0; index < words.length; index++) {
        await _insertSeedButton(db, boardId, index, words[index]);
      }
    }
  }

  Future<void> _insertSeedButton(DatabaseExecutor db, int boardId, int index, List<Object?> row) async {
    await db.insert('buttons', {
      'board_id': boardId, 'position_index': index,
      'label_en': row[0], 'label_es': row[1],
      'speech_text_en': row[2], 'speech_text_es': row[3],
      'icon_name': row[4], 'word_type': row[5],
      'target_board_id': row.length > 6 ? row[6] : null,
    });
  }

  Future<List<AacBoard>> boards() async {
    final rows = await (await database).query('boards', orderBy: 'id');
    return rows.map(AacBoard.fromMap).toList();
  }

  Future<List<AacButton>> buttons(int boardId) async {
    final rows = await (await database).query(
      'buttons',
      where: 'board_id = ?',
      whereArgs: [boardId],
      orderBy: 'position_index ASC',
    );
    return rows.map(AacButton.fromMap).toList();
  }

  Future<void> saveButton(AacButton button) async {
    final values = button.toMap()..remove('id');
    await (await database).insert(
      'buttons',
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> homeBoardId() async {
    final rows = await (await database).query(
      'boards',
      columns: ['id'],
      where: 'is_home = 1',
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('Home board missing');
    return rows.first['id'] as int;
  }
}
