import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/aac_board.dart';
import '../models/aac_button.dart';

class AppDatabase {
  static const dbName = 'ziovo_aac.db';
  Database? _db;
  String? _databasePath;

  Future<String> get databasePath async {
    if (_databasePath != null) return _databasePath!;
    final dir = await getApplicationDocumentsDirectory();
    _databasePath = p.join(dir.path, dbName);
    return _databasePath!;
  }

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = await databasePath;
    _db = await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE boards (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          grid_columns INTEGER NOT NULL CHECK(grid_columns IN (4,6,8)),
          is_home INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.execute('''
        CREATE TABLE buttons (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          board_id INTEGER NOT NULL,
          position_index INTEGER NOT NULL,
          label_en TEXT NOT NULL,
          label_es TEXT NOT NULL,
          speech_text_en TEXT NOT NULL,
          speech_text_es TEXT NOT NULL,
          icon_name TEXT NOT NULL,
          custom_image_path TEXT,
          word_type TEXT NOT NULL CHECK(word_type IN
            ('pronoun','verb','noun','adjective','social','folder')),
          target_board_id INTEGER,
          FOREIGN KEY(board_id) REFERENCES boards(id) ON DELETE CASCADE,
          FOREIGN KEY(target_board_id) REFERENCES boards(id) ON DELETE SET NULL,
          UNIQUE(board_id, position_index)
        )
      ''');
      await db.execute('CREATE INDEX idx_buttons_board ON buttons(board_id, position_index)');
      await _seed(db);
    }, onConfigure: (db) async {
      await db.execute('PRAGMA foreign_keys = ON');
    });
    return _db!;
  }

  Future<void> _seed(DatabaseExecutor db) async {
    final homeId = await db.insert('boards', {'name':'Core Words','grid_columns':6,'is_home':1});
    final foodId = await db.insert('boards', {'name':'Food / Comida','grid_columns':4,'is_home':0});
    final placesId = await db.insert('boards', {'name':'Places / Lugares','grid_columns':4,'is_home':0});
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
      ['Drink','Beber','drink','beber','local-cafe','verb',null],
      ['Like','Gustar','like','gustar','favorite-border','verb',null],
      ['Feel','Sentir','feel','sentir','mood','verb',null],
      ['Food','Comida','food','comida','restaurant-menu','folder',foodId],
      ['Places','Lugares','places','lugares','place','folder',placesId],
      ['You','Tú','you','tú','person-outline','pronoun',null],
      ['It','Eso','it','eso','pan-tool','pronoun',null],
      ['Need','Necesito','need','necesito','priority-high','verb',null],
      ['See','Ver','see','ver','visibility','verb',null],
      ['Good','Bueno','good','bueno','sentiment-satisfied','adjective',null],
      ['Bad','Malo','bad','malo','sentiment-dissatisfied','adjective',null],
      ['Please','Por favor','please','por favor','volunteer-activism','social',null],
      ['Thank you','Gracias','thank you','gracias','handshake','social',null],
      ['Happy','Feliz','happy','feliz','sentiment-very-satisfied','adjective',null],
      ['Different','Diferente','different','diferente','shuffle','adjective',null],
    ];
    for (var i=0; i<core.length; i++) {
      final x=core[i];
      await db.insert('buttons', {
        'board_id':homeId,'position_index':i,'label_en':x[0],'label_es':x[1],
        'speech_text_en':x[2],'speech_text_es':x[3],'icon_name':x[4],
        'word_type':x[5],'target_board_id':x[6],
      });
    }
    final foods = [
      ['Apple','Manzana','apple','noun','eco'],
      ['Banana','Plátano','banana','noun','eco'],
      ['Bread','Pan','bread','noun','restaurant'],
      ['Water','Agua','water','noun','water-drop'],
      ['Milk','Leche','milk','noun','local-cafe'],
      ['Rice','Arroz','rice','noun','restaurant'],
      ['Pasta','Pasta','pasta','noun','restaurant'],
      ['Cookie','Galleta','cookie','noun','cake'],
    ];
    final places = [
      ['Home','Casa','home','noun','home'],
      ['School','Colegio','school','noun','school'],
      ['Park','Parque','park','noun','place'],
      ['Shop','Tienda','shop','noun','store'],
      ['Bathroom','Baño','bathroom','noun','home'],
      ['Bedroom','Dormitorio','bedroom','noun','bed'],
      ['Outside','Fuera','outside','noun','place'],
      ['Car','Coche','car','noun','directions-car'],
    ];
    for (var i=0; i<8; i++) {
      final f=foods[i], pl=places[i];
      await db.insert('buttons', {'board_id':foodId,'position_index':i,'label_en':f[0],'label_es':f[1],
        'speech_text_en':f[2],'speech_text_es':f[2],'icon_name':f[4],'word_type':f[3]});
      await db.insert('buttons', {'board_id':placesId,'position_index':i,'label_en':pl[0],'label_es':pl[1],
        'speech_text_en':pl[2],'speech_text_es':pl[2],'icon_name':pl[4],'word_type':pl[3]});
    }
  }

  Future<AacBoard> homeBoard() async {
    final db=await database;
    final rows=await db.query('boards',where:'is_home = 1',limit:1);
    return AacBoard.fromMap(rows.first);
  }
  Future<List<AacBoard>> boards() async {
    final db=await database;
    final rows=await db.query('boards',orderBy:'id');
    return rows.map(AacBoard.fromMap).toList();
  }
  Future<AacBoard?> board(int id) async {
    final db=await database;
    final rows=await db.query('boards',where:'id = ?',whereArgs:[id],limit:1);
    return rows.isEmpty ? null : AacBoard.fromMap(rows.first);
  }
  Future<List<AacButton>> buttons(int boardId) async {
    final db=await database;
    final rows=await db.query('buttons',where:'board_id = ?',whereArgs:[boardId],orderBy:'position_index');
    return rows.map(AacButton.fromMap).toList();
  }
  Future<void> saveButton(AacButton button) async {
    final db=await database;
    await db.insert('buttons',button.toMap(),conflictAlgorithm:ConflictAlgorithm.replace);
  }
  Future<void> deleteButton(int id) async {
    final db=await database;
    await db.delete('buttons',where:'id = ?',whereArgs:[id]);
  }
  Future<int> createBoard(String name) async {
    final db=await database;
    return db.insert('boards',{'name':name,'grid_columns':4,'is_home':0});
  }
  Future<void> close() async { await _db?.close(); _db=null; }
}
