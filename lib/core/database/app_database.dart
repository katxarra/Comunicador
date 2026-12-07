import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/aac_board.dart';
import '../models/aac_button.dart';
import '../theme/aac_metrics.dart';
import 'starter_boards.dart';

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
      version: 4,
      onConfigure: (db) async {
        // The version 3 migration rebuilds the board tables, so foreign key
        // enforcement must stay off until the rebuild has committed. It is
        // turned back on right after the database finishes opening.
        final version = await db.getVersion();
        if (version >= 3) {
          await db.execute('PRAGMA foreign_keys = ON');
        }
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await _seed(db);
        await _createSettings(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createSettings(db);
        }
        if (oldVersion < 3) {
          await _migrateToVersion3(db);
        }
        if (oldVersion < 4) {
          await _migrateToVersion4(db);
        }
      },
    );
    await _db!.execute('PRAGMA foreign_keys = ON');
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

  Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE boards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        name_es TEXT NOT NULL DEFAULT '',
        name_pt TEXT NOT NULL DEFAULT '',
        grid_columns INTEGER NOT NULL CHECK(grid_columns IN (4, 6, 7, 8)),
        grid_rows INTEGER NOT NULL DEFAULT 4 CHECK(grid_rows BETWEEN 2 AND 8),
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
        label_pt TEXT NOT NULL DEFAULT '',
        speech_text_en TEXT NOT NULL,
        speech_text_es TEXT NOT NULL,
        speech_text_pt TEXT NOT NULL DEFAULT '',
        icon_name TEXT NOT NULL,
        custom_image_path TEXT,
        word_type TEXT NOT NULL CHECK(word_type IN
          ('pronoun', 'verb', 'noun', 'adjective', 'social', 'folder',
           'question', 'littleWord')),
        target_board_id INTEGER REFERENCES boards(id),
        UNIQUE(board_id, position_index)
      )
    ''');
    await db.execute('CREATE INDEX buttons_board_order ON buttons(board_id, position_index)');
  }

  /// Version 3 widens the board geometry (7 columns, up to 8 rows) and adds the
  /// `question` and `littleWord` categories. SQLite cannot alter a CHECK
  /// constraint, so both tables are rebuilt and their rows copied across.
  Future<void> _migrateToVersion3(DatabaseExecutor db) async {
    await db.execute('ALTER TABLE boards RENAME TO boards_v2');
    await db.execute('ALTER TABLE buttons RENAME TO buttons_v2');
    await db.execute('DROP INDEX IF EXISTS buttons_board_order');
    await _createSchema(db);

    await db.execute('''
      INSERT INTO boards (id, name, grid_columns, grid_rows, is_home)
      SELECT id, name, grid_columns, grid_rows, is_home FROM boards_v2
    ''');
    await db.execute('''
      INSERT INTO buttons (
        id, board_id, position_index, label_en, label_es,
        speech_text_en, speech_text_es, icon_name, custom_image_path,
        word_type, target_board_id
      )
      SELECT
        id, board_id, position_index, label_en, label_es,
        speech_text_en, speech_text_es, icon_name, custom_image_path,
        CASE
          WHEN word_type IN ('pronoun', 'verb', 'noun', 'adjective',
                             'social', 'folder', 'question', 'littleWord')
            THEN word_type
          ELSE 'noun'
        END,
        target_board_id
      FROM buttons_v2
    ''');

    await db.execute('DROP TABLE buttons_v2');
    await db.execute('DROP TABLE boards_v2');
  }

  /// Version 4 adds Portuguese to the stored vocabulary. Existing rows keep
  /// their English label in the new column, then the bundled starter words are
  /// filled in with their Portuguese translation so an untouched tablet shows a
  /// real Portuguese board instead of English.
  ///
  /// A database upgraded straight from version 1 or 2 already receives these
  /// columns from [_createSchema] inside the version 3 rebuild, so each column
  /// is added only when it is missing.
  Future<void> _migrateToVersion4(DatabaseExecutor db) async {
    if (!await _hasColumn(db, 'buttons', 'label_pt')) {
      await db.execute(
        "ALTER TABLE buttons ADD COLUMN label_pt TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!await _hasColumn(db, 'buttons', 'speech_text_pt')) {
      await db.execute(
        "ALTER TABLE buttons ADD COLUMN speech_text_pt TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!await _hasColumn(db, 'boards', 'name_es')) {
      await db.execute(
        "ALTER TABLE boards ADD COLUMN name_es TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!await _hasColumn(db, 'boards', 'name_pt')) {
      await db.execute(
        "ALTER TABLE boards ADD COLUMN name_pt TEXT NOT NULL DEFAULT ''",
      );
    }

    await db.execute("UPDATE buttons SET label_pt = label_en WHERE label_pt = ''");
    await db.execute(
      "UPDATE buttons SET speech_text_pt = speech_text_en "
      "WHERE speech_text_pt = ''",
    );
    for (final board in starterBoards) {
      await db.update(
        'boards',
        {'name_es': board.nameEs, 'name_pt': board.namePt},
        where: 'name = ?',
        whereArgs: [board.name],
      );
      for (final button in board.buttons) {
        await db.update(
          'buttons',
          {'label_pt': button.pt, 'speech_text_pt': button.pt},
          where: 'label_en = ? AND label_es = ?',
          whereArgs: [button.en, button.es],
        );
      }
    }
  }

  Future<bool> _hasColumn(
    DatabaseExecutor db,
    String table,
    String column,
  ) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows.any((row) => row['name'] == column);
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
      'tap_on_release': '0',
      'hold_delay_ms': '0',
      'speech_rate': '0.45',
      'speech_volume': '1.00',
      'speech_pitch': '1.00',
      'show_labels': '1',
      'vocab_level': '1',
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
      'tap_on_release',
      'hold_delay_ms',
      'speech_rate',
      'speech_volume',
      'speech_pitch',
      'tts_voice_name',
      'tts_voice_locale',
      'saved_phrases',
      'show_labels',
      'vocab_level',
      'phrase_history',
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

  /// Vocabulary level shared by every board.
  ///
  /// Stored once in `app_settings` because it is a single decision for the user.
  /// Keeping it on every board row meant a crash mid-update could leave boards at
  /// mixed levels, and every new board had to inherit it correctly. A tablet
  /// upgraded from a build without the key reports the highest level, so no word
  /// disappears on update.
  Future<int> vocabLevel() async {
    final saved = await settings();
    final stored = int.tryParse(saved['vocab_level'] ?? '');
    return AacMetrics.clampLevel(stored ?? AacMetrics.lastLevel);
  }

  /// Changes the level for the whole device in one transaction.
  Future<void> setVocabLevel(int level) async {
    final target = AacMetrics.clampLevel(level);
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'app_settings',
        {'setting_key': 'vocab_level', 'setting_value': '$target'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> _seed(DatabaseExecutor db) async {
    final boardIds = <String, int>{};
    for (final board in starterBoards) {
      boardIds[board.key] = await db.insert('boards', {
        'name': board.name,
        'name_es': board.nameEs,
        'name_pt': board.namePt,
        'grid_columns': board.columns,
        'grid_rows': board.rows,
        'is_home': board.isHome ? 1 : 0,
      });
    }
    for (final board in starterBoards) {
      final boardId = boardIds[board.key]!;
      for (var index = 0; index < board.buttons.length; index++) {
        final button = board.buttons[index];
        await db.insert('buttons', {
          'board_id': boardId,
          'position_index': index,
          'label_en': button.en,
          'label_es': button.es,
          'label_pt': button.pt,
          'speech_text_en': button.en,
          'speech_text_es': button.es,
          'speech_text_pt': button.pt,
          'icon_name': button.icon,
          'word_type': button.type,
          'target_board_id':
              button.folder == null ? null : boardIds[button.folder],
        });
      }
    }
  }

  /// Replaces every board with the bundled starter vocabulary. Caregiver
  /// created boards and custom photos in the database are discarded; the
  /// copied image files stay on disk and can be reattached from the editor.
  Future<void> resetToStarterBoards() async {
    final db = await database;
    // The level lives in app_settings, so reseeding the boards cannot change it:
    // a caregiver restoring vocabulary keeps the level they chose.
    await db.transaction((txn) async {
      await txn.delete('buttons');
      await txn.delete('boards');
      await _seed(txn);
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

  /// Saves a caregiver edit.
  ///
  /// An edit updates the existing row **by id**. The previous implementation
  /// inserted with `REPLACE` on the (board, position) unique index, so every
  /// save minted a new row id, and editing onto a slot that already held another
  /// word silently deleted that word. A brand-new word is now refused when the
  /// slot is occupied instead of destroying its neighbour.
  Future<void> saveButton(AacButton button) async {
    final db = await database;
    final values = button.toMap()..remove('id');
    final id = button.id;
    if (id != null) {
      await db.update('buttons', values, where: 'id = ?', whereArgs: [id]);
      return;
    }
    final occupied = await db.query(
      'buttons',
      columns: <String>['id'],
      where: 'board_id = ? AND position_index = ?',
      whereArgs: <Object?>[button.boardId, button.positionIndex],
      limit: 1,
    );
    if (occupied.isNotEmpty) {
      throw SlotOccupiedException(button.positionIndex);
    }
    await db.insert('buttons', values);
  }

  /// Frees a slot so a caregiver can put a different word there. Every starter
  /// board ships completely full, so this is the only way to add vocabulary
  /// without restoring the whole starter set.
  Future<void> deleteButton(int id) async {
    await (await database).delete(
      'buttons',
      where: 'id = ?',
      whereArgs: [id],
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

/// Thrown when a caregiver tries to add a word to a slot that already holds one.
///
/// Silently replacing the occupant is how a board loses vocabulary without the
/// caregiver noticing, so the editor surfaces this as a message instead.
class SlotOccupiedException implements Exception {
  const SlotOccupiedException(this.positionIndex);

  final int positionIndex;

  @override
  String toString() => 'SlotOccupiedException(slot $positionIndex)';
}
