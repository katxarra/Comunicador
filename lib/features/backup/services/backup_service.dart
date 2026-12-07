import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/aac_metrics.dart';

class BackupService {
  static const int _maxArchiveBytes = 50 * 1024 * 1024;
  static const int _maxExpandedBytes = 100 * 1024 * 1024;
  static const int _maxDatabaseBytes = 30 * 1024 * 1024;
  static const int _maxEntries = 1000;

  static Future<void> exportBackup() async {
    final root = await getApplicationDocumentsDirectory();
    final databaseHandle = await AppDatabase.instance.database;
    await databaseHandle.rawQuery('PRAGMA wal_checkpoint(FULL)');
    final archive = Archive();
    var expandedBytes = 0;

    final database = File(p.join(root.path, 'offline_aac.db'));
    if (await database.exists()) {
      final data = await database.readAsBytes();
      expandedBytes += data.length;
      archive.addFile(ArchiveFile('offline_aac.db', data.length, data));
    }

    final images = Directory(p.join(root.path, 'aac_images'));
    if (await images.exists()) {
      await for (final entity in images.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          final data = await entity.readAsBytes();
          expandedBytes += data.length;
          final archivePath = p.posix.join(
            'aac_images',
            p.relative(entity.path, from: images.path).split(p.separator).join('/'),
          );
          archive.addFile(ArchiveFile(archivePath, data.length, data));
        } else if (entity is Link) {
          throw const FileSystemException('Symbolic links are not supported in backups.');
        }
      }
    }

    if (expandedBytes > _maxExpandedBytes) {
      throw StateError('AAC backup exceeds the 100 MB uncompressed size limit.');
    }
    final zipped = ZipEncoder().encode(archive);
    if (zipped.length > _maxArchiveBytes) {
      throw StateError('AAC backup exceeds the 50 MB ZIP limit. Remove or resize some custom photos.');
    }
    final output = File(p.join(root.path, 'aac_backup.zip'));
    await output.writeAsBytes(zipped, flush: true);
    await Share.shareXFiles([XFile(output.path)], text: 'Offline AAC boards and images backup');
  }

  /// Restores a ZIP created by this app. The ZIP central directory is inspected
  /// before decompression to bound memory use. Unexpected paths/files are rejected.
  /// Existing database and images are backed up first and restored if installation
  /// fails.
  static Future<bool> importBackup() async {
    const zipTypes = <XTypeGroup>[
      XTypeGroup(
        label: 'AAC backup ZIP',
        extensions: <String>['zip'],
        mimeTypes: <String>['application/zip', 'application/x-zip-compressed'],
      ),
    ];
    final picked = await openFile(acceptedTypeGroups: zipTypes);
    if (picked == null) return false;

    final pickedLength = await picked.length();
    if (pickedLength <= 0 || pickedLength > _maxArchiveBytes) {
      throw const FormatException('Backup is empty or exceeds the 50 MB import limit.');
    }
    final zipBytes = await picked.readAsBytes();
    if (zipBytes.isEmpty) {
      throw const FormatException('The selected ZIP file could not be read.');
    }
    if (zipBytes.length > _maxArchiveBytes) {
      throw const FormatException('Backup is too large to import (50 MB maximum).');
    }

    _preflightZip(zipBytes);
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes);
    } catch (_) {
      throw const FormatException('The selected file is not a valid ZIP archive.');
    }
    if (archive.files.length > _maxEntries) {
      throw const FormatException('Backup contains too many files.');
    }

    final stage = await Directory.systemTemp.createTemp('aac_restore_');
    final stageImages = Directory(p.join(stage.path, 'aac_images'));
    File? stagedDatabase;
    var expandedBytes = 0;

    try {
      for (final entry in archive.files) {
        final normalized = _validateArchiveEntry(entry.name, isDirectory: !entry.isFile);
        if (!entry.isFile) continue;
        expandedBytes += entry.size;
        if (expandedBytes > _maxExpandedBytes) {
          throw const FormatException('Backup expands beyond the 100 MB safety limit.');
        }
        if (normalized == 'offline_aac.db' && entry.size > _maxDatabaseBytes) {
          throw const FormatException('Database file is larger than the allowed limit.');
        }

        final destination = File(p.join(stage.path, normalized));
        await destination.parent.create(recursive: true);
        await destination.writeAsBytes(entry.content, flush: true);
        if (normalized == 'offline_aac.db') stagedDatabase = destination;
      }

      if (stagedDatabase == null || !await stagedDatabase.exists()) {
        throw const FormatException('Backup does not contain offline_aac.db.');
      }
      await _validateDatabase(stagedDatabase);

      final activeDatabase = await AppDatabase.instance.database;
      await activeDatabase.rawQuery('PRAGMA wal_checkpoint(FULL)');

      final liveDatabase = await AppDatabase.instance.databaseFile;
      final liveImages = await AppDatabase.instance.imagesDirectory;
      final backupDatabase = File(p.join(stage.path, 'previous_offline_aac.db'));
      final backupImages = Directory(p.join(stage.path, 'previous_aac_images'));
      final hadDatabase = await liveDatabase.exists();
      final hadImages = await liveImages.exists();

      if (hadDatabase) await liveDatabase.copy(backupDatabase.path);
      if (hadImages) await _copyDirectory(liveImages, backupImages);

      await AppDatabase.instance.closeForRestore();
      try {
        await _removeSqliteSidecars(liveDatabase.path);
        await stagedDatabase.copy(liveDatabase.path);
        if (await liveImages.exists()) await liveImages.delete(recursive: true);
        if (await stageImages.exists()) {
          await _copyDirectory(stageImages, liveImages);
        } else {
          await liveImages.create(recursive: true);
        }

        await AppDatabase.instance.reopen();
        await _validateOpenedDatabase(await AppDatabase.instance.database);
        return true;
      } catch (restoreError) {
        await AppDatabase.instance.closeForRestore();
        await _removeSqliteSidecars(liveDatabase.path);
        if (await liveDatabase.exists()) await liveDatabase.delete();
        if (hadDatabase && await backupDatabase.exists()) {
          await backupDatabase.copy(liveDatabase.path);
        }
        if (await liveImages.exists()) await liveImages.delete(recursive: true);
        if (hadImages && await backupImages.exists()) {
          await _copyDirectory(backupImages, liveImages);
        } else {
          await liveImages.create(recursive: true);
        }
        if (hadDatabase) await AppDatabase.instance.reopen();
        throw StateError('Restore failed; the previous AAC data was recovered. $restoreError');
      }
    } finally {
      if (await stage.exists()) await stage.delete(recursive: true);
    }
  }

  static void _preflightZip(Uint8List bytes) {
    if (bytes.length < 22) throw const FormatException('ZIP file is truncated.');
    final data = ByteData.sublistView(bytes);
    int u16(int offset) => data.getUint16(offset, Endian.little);
    int u32(int offset) => data.getUint32(offset, Endian.little);

    final minimum = (bytes.length - 22 - 65535).clamp(0, bytes.length);
    var endRecord = -1;
    for (var offset = bytes.length - 22; offset >= minimum; offset--) {
      if (u32(offset) == 0x06054b50) {
        endRecord = offset;
        break;
      }
    }
    if (endRecord < 0) throw const FormatException('ZIP end-of-directory record is missing.');

    final diskNumber = u16(endRecord + 4);
    final centralDisk = u16(endRecord + 6);
    final diskEntries = u16(endRecord + 8);
    final totalEntries = u16(endRecord + 10);
    final centralSize = u32(endRecord + 12);
    final centralOffset = u32(endRecord + 16);
    final commentLength = u16(endRecord + 20);

    if (diskNumber != 0 || centralDisk != 0 || diskEntries != totalEntries) {
      throw const FormatException('Multi-disk ZIP backups are not supported.');
    }
    if (totalEntries == 0 || totalEntries > _maxEntries) {
      throw const FormatException('Backup has an invalid number of entries.');
    }
    if (endRecord + 22 + commentLength != bytes.length ||
        centralOffset + centralSize > endRecord) {
      throw const FormatException('ZIP directory bounds are invalid.');
    }

    var cursor = centralOffset;
    var uncompressedTotal = 0;
    var databaseSize = 0;
    final names = <String>{};
    for (var index = 0; index < totalEntries; index++) {
      if (cursor + 46 > endRecord || u32(cursor) != 0x02014b50) {
        throw const FormatException('ZIP central directory is malformed.');
      }
      final flags = u16(cursor + 8);
      if ((flags & 0x0001) != 0) {
        throw const FormatException('Encrypted ZIP entries are not supported.');
      }
      final compressedSize = u32(cursor + 20);
      final uncompressedSize = u32(cursor + 24);
      final nameLength = u16(cursor + 28);
      final extraLength = u16(cursor + 30);
      final entryCommentLength = u16(cursor + 32);
      final entryEnd = cursor + 46 + nameLength + extraLength + entryCommentLength;
      if (entryEnd > endRecord) {
        throw const FormatException('ZIP central directory entry exceeds file bounds.');
      }
      final nameBytes = bytes.sublist(cursor + 46, cursor + 46 + nameLength);
      final String name;
      try {
        name = utf8.decode(nameBytes);
      } catch (_) {
        throw const FormatException('ZIP file name is not valid UTF-8.');
      }
      final directory = name.endsWith('/');
      _validateArchiveEntry(name, isDirectory: directory);
      if (!names.add(name)) {
        throw const FormatException('ZIP contains duplicate file paths.');
      }
      if (uncompressedSize == 0xffffffff || compressedSize == 0xffffffff) {
        throw const FormatException('ZIP64 entries are not supported by this backup format.');
      }
      uncompressedTotal += uncompressedSize;
      if (uncompressedTotal > _maxExpandedBytes) {
        throw const FormatException('Backup expands beyond the 100 MB safety limit.');
      }
      if (name == 'offline_aac.db') {
        databaseSize = uncompressedSize;
        if (databaseSize > _maxDatabaseBytes) {
          throw const FormatException('Database file is larger than the allowed limit.');
        }
      }
      cursor = entryEnd;
    }
    if (cursor != centralOffset + centralSize) {
      throw const FormatException('ZIP central directory size does not match its entries.');
    }
  }

  static String _validateArchiveEntry(String rawName, {required bool isDirectory}) {
    if (rawName.isEmpty || rawName.contains(r'\') || rawName.startsWith('/') || rawName.contains(':')) {
      throw const FormatException('Backup contains an unsafe file path.');
    }
    final name = isDirectory && rawName.endsWith('/')
        ? rawName.substring(0, rawName.length - 1)
        : rawName;
    final segments = name.split('/');
    if (segments.any((segment) => segment.isEmpty || segment == '.' || segment == '..')) {
      throw const FormatException('Backup contains a path traversal entry.');
    }
    final normalized = p.posix.normalize(name);
    if (normalized != name || p.posix.isAbsolute(normalized)) {
      throw const FormatException('Backup contains an unsafe normalized path.');
    }
    if (isDirectory && (normalized == 'aac_images' || normalized.startsWith('aac_images/'))) {
      return normalized;
    }
    if (normalized != 'offline_aac.db' && !normalized.startsWith('aac_images/')) {
      throw const FormatException('Backup contains an unexpected file.');
    }
    return normalized;
  }

  static Future<void> _validateDatabase(File databaseFile) async {
    Database? testDatabase;
    try {
      testDatabase = await openDatabase(databaseFile.path, readOnly: true, singleInstance: false);
      await _validateOpenedDatabase(testDatabase);
    } catch (_) {
      throw const FormatException('The ZIP contains an invalid AAC SQLite database.');
    } finally {
      await testDatabase?.close();
    }
  }

  static Future<void> _validateOpenedDatabase(Database database) async {
    final integrity = await database.rawQuery('PRAGMA integrity_check');
    if (integrity.isEmpty || integrity.first.values.first != 'ok') {
      throw const FormatException('SQLite integrity check failed.');
    }

    final unsupportedObjects = await database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type IN ('trigger', 'view')",
    );
    if (unsupportedObjects.isNotEmpty) {
      throw const FormatException('AAC backup contains unsupported database triggers or views.');
    }

    final tables = await database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    final tableNames = tables.map((row) => row['name'] as String).toSet();
    if (!tableNames.containsAll({'boards', 'buttons', 'app_settings'}) || tableNames.length != 3) {
      throw const FormatException('Database must contain only the expected AAC tables and settings.');
    }

    final boardColumns = await database.rawQuery('PRAGMA table_info(boards)');
    final buttonColumns = await database.rawQuery('PRAGMA table_info(buttons)');
    final settingColumns = await database.rawQuery('PRAGMA table_info(app_settings)');
    final boardColumnNames = boardColumns.map((row) => row['name'] as String).toSet();
    final buttonColumnNames = buttonColumns.map((row) => row['name'] as String).toSet();
    final settingColumnNames = settingColumns.map((row) => row['name'] as String).toSet();

    const requiredBoardColumns = {
      'id', 'name', 'grid_columns', 'grid_rows', 'is_home',
    };
    const requiredButtonColumns = {
      'id', 'board_id', 'position_index', 'label_en', 'label_es',
      'speech_text_en', 'speech_text_es', 'icon_name', 'custom_image_path',
      'word_type', 'target_board_id',
    };
    const requiredSettingColumns = {'setting_key', 'setting_value'};
    if (!boardColumnNames.containsAll(requiredBoardColumns) ||
        !buttonColumnNames.containsAll(requiredButtonColumns) ||
        !settingColumnNames.containsAll(requiredSettingColumns)) {
      throw const FormatException('Database schema does not match the AAC board format.');
    }

    final settingsRows = await database.query('app_settings');
    final savedSettings = <String, String>{
      for (final row in settingsRows)
        row['setting_key'] as String: row['setting_value'] as String,
    };
    const requiredSettings = {
      'language', 'tap_on_release', 'hold_delay_ms',
    };
    const allowedLanguages = {'en', 'es', 'pt'};
    final delay = int.tryParse(savedSettings['hold_delay_ms'] ?? '');
    // `show_labels` and `vocab_level` arrived after the first backups were
    // written, so they are optional; when present they must be valid.
    final showLabels = savedSettings['show_labels'];
    final showLabelsIsValid =
        showLabels == null || showLabels == '0' || showLabels == '1';
    final vocabLevel = int.tryParse(savedSettings['vocab_level'] ?? '${AacMetrics.firstLevel}');
    final vocabLevelIsValid =
        vocabLevel != null &&
        vocabLevel >= AacMetrics.firstLevel &&
        vocabLevel <= AacMetrics.lastLevel;
    if (!savedSettings.keys.toSet().containsAll(requiredSettings) ||
        !allowedLanguages.contains(savedSettings['language']) ||
        savedSettings['tap_on_release'] != '0' && savedSettings['tap_on_release'] != '1' ||
        !showLabelsIsValid ||
        !vocabLevelIsValid ||
        delay == null || delay < 0 || delay > 1000) {
      throw const FormatException('Database contains invalid AAC display or touch settings.');
    }

    final encodedSalt = savedSettings['caregiver_pin_salt'];
    final encodedHash = savedSettings['caregiver_pin_hash'];
    if ((encodedSalt == null) != (encodedHash == null)) {
      throw const FormatException('Caregiver PIN data is incomplete.');
    }
    if (encodedSalt != null && encodedHash != null) {
      try {
        final salt = base64Url.decode(encodedSalt);
        final hash = base64Url.decode(encodedHash);
        if (salt.length != 16 || hash.length != 32) {
          throw const FormatException('Caregiver PIN salt or hash has an invalid length.');
        }
      } on FormatException {
        throw const FormatException('Caregiver PIN data is malformed.');
      }
    }

    final failedAttempts = int.tryParse(savedSettings['caregiver_pin_failed_attempts'] ?? '0');
    final lockoutUntil = int.tryParse(savedSettings['caregiver_pin_lockout_until'] ?? '0');
    if (failedAttempts == null || failedAttempts < 0 || failedAttempts >= 5 ||
        lockoutUntil == null || lockoutUntil < 0) {
      throw const FormatException('Caregiver PIN lockout settings are invalid.');
    }

    final homes = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM boards WHERE is_home = 1',
    );
    if ((homes.first['count'] as int? ?? 0) != 1) {
      throw const FormatException('Database must contain exactly one Home board.');
    }

    final invalidBoards = await database.rawQuery('''
      SELECT COUNT(*) AS count
      FROM boards
      WHERE grid_columns NOT IN (4, 6, 7, 8)
         OR grid_rows < 2
         OR grid_rows > 8
         OR grid_columns * grid_rows > 64
         OR is_home NOT IN (0, 1)
    ''');
    if ((invalidBoards.first['count'] as int? ?? 0) != 0) {
      throw const FormatException('Database contains invalid board dimensions or flags.');
    }

    final imagePaths = await database.query(
      'buttons',
      columns: ['custom_image_path'],
      where: 'custom_image_path IS NOT NULL',
    );
    for (final row in imagePaths) {
      final imagePath = row['custom_image_path'] as String?;
      if (imagePath == null) continue;
      if (!imagePath.startsWith('aac_images/')) {
        throw const FormatException('Database contains a custom image path outside app storage.');
      }
      _validateArchiveEntry(imagePath, isDirectory: false);
    }

    final invalidButtons = await database.rawQuery('''
      SELECT COUNT(*) AS count
      FROM buttons AS b
      LEFT JOIN boards AS board ON board.id = b.board_id
      LEFT JOIN boards AS target ON target.id = b.target_board_id
      WHERE board.id IS NULL
         OR b.position_index < 0
         OR b.position_index >= board.grid_columns * board.grid_rows
         OR TRIM(b.label_en) = ''
         OR TRIM(b.label_es) = ''
         OR b.word_type NOT IN ('pronoun','verb','noun','adjective','social','folder','question','littleWord')
         OR (b.word_type = 'folder' AND target.id IS NULL)
         OR (b.word_type <> 'folder' AND b.target_board_id IS NOT NULL)
    ''');
    if ((invalidButtons.first['count'] as int? ?? 0) != 0) {
      throw const FormatException('Database contains invalid AAC buttons or folder targets.');
    }

    final duplicateSlots = await database.rawQuery('''
      SELECT board_id, position_index, COUNT(*) AS count
      FROM buttons
      GROUP BY board_id, position_index
      HAVING COUNT(*) > 1
    ''');
    if (duplicateSlots.isNotEmpty) {
      throw const FormatException('Database contains duplicate button positions.');
    }

    final foreignKeyErrors = await database.rawQuery('PRAGMA foreign_key_check');
    if (foreignKeyErrors.isNotEmpty) {
      throw const FormatException('Database contains broken board references.');
    }
  }

  static Future<void> _copyDirectory(Directory source, Directory destination) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(recursive: true, followLinks: false)) {
      final relative = p.relative(entity.path, from: source.path);
      final target = p.join(destination.path, relative);
      if (entity is Directory) {
        await Directory(target).create(recursive: true);
      } else if (entity is File) {
        await File(target).parent.create(recursive: true);
        await entity.copy(target);
      } else if (entity is Link) {
        throw const FileSystemException('Symbolic links are not supported in AAC backups.');
      }
    }
  }
  static Future<void> _removeSqliteSidecars(String databasePath) async {
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final file = File('$databasePath$suffix');
      if (await file.exists()) await file.delete();
    }
  }


}
