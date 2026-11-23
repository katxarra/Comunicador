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
      version: 2,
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
        await _createSettings(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createSettings(db);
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
