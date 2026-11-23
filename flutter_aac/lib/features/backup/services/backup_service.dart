import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';

class BackupService {
  static const int _maxArchiveBytes = 50 * 1024 * 1024;
  static const int _maxExpandedBytes = 100 * 1024 * 1024;
  static const int _maxDatabaseBytes = 30 * 1024 * 1024;
  static const int _maxEntries = 1000;

  static Future<void> exportBackup() async {
    final root = await getApplicationDocumentsDirectory();
    final archive = Archive();
    final database = File(p.join(root.path, 'offline_aac.db'));
    if (await database.exists()) {
      final data = await database.readAsBytes();
      archive.addFile(ArchiveFile('offline_aac.db', data.length, data));
    } else {
      // Ensure the database has been initialized before packaging.
      final opened = await AppDatabase.instance.database;
      await opened.rawQuery('PRAGMA wal_checkpoint(FULL)');
      final data = await database.readAsBytes();
      archive.addFile(ArchiveFile('offline_aac.db', data.length, data));
    }

    final images = Directory(p.join(root.path, 'aac_images'));
    if (await images.exists()) {
      await for (final entity in images.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          final data = await entity.readAsBytes();
          final archivePath = p.posix.join(
            'aac_images',
            p.relative(entity.path, from: images.path).split(p.separator).join('/'),
          );
          archive.addFile(ArchiveFile(archivePath, data.length, data));
        }
      }
    }

    final zipped = ZipEncoder().encode(archive);
    if (zipped == null) throw StateError('Could not encode backup ZIP');
    final output = File(p.join(root.path, 'aac_backup.zip'));
    await output.writeAsBytes(zipped, flush: true);
    await Share.shareXFiles([XFile(output.path)], text: 'Offline AAC boards and images backup');
  }

  /// Restores a ZIP created by this app. Untrusted paths and unexpected files
  /// are rejected. Existing database and images are backed up first and restored
  /// if installing the imported database or image set fails.
  static Future<bool> importBackup() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
      allowMultiple: false,
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return false;

    final platformFile = picked.files.single;
    final zipBytes = platformFile.bytes ??
        (platformFile.path == null ? null : await File(platformFile.path!).readAsBytes());
    if (zipBytes == null || zipBytes.isEmpty) {
      throw const FormatException('The selected ZIP file could not be read.');
    }
    if (zipBytes.length > _maxArchiveBytes) {
      throw const FormatException('Backup is too large to import (50 MB maximum).');
    }

    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes);
    } catch (_) {
      throw const FormatException('The selected file is not a valid ZIP archive.');
    }
    if (archive.files.length > _maxEntries) {
      throw const FormatException('Backup contains too many files.');
    }

    final root = await getApplicationDocumentsDirectory();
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

        final rawContent = entry.content;
        if (rawContent is! List<int>) {
          throw const FormatException('Backup contains an unsupported file entry.');
        }
        final destination = File(p.join(stage.path, normalized));
        await destination.parent.create(recursive: true);
        await destination.writeAsBytes(rawContent, flush: true);
        if (normalized == 'offline_aac.db') stagedDatabase = destination;
      }

      if (stagedDatabase == null || !await stagedDatabase.exists()) {
        throw const FormatException('Backup does not contain offline_aac.db.');
      }
      await _validateDatabase(stagedDatabase);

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
    final tables = await database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN ('boards', 'buttons')",
    );
    if (tables.length != 2) {
      throw const FormatException('Database is missing AAC tables.');
    }
    final homes = await database.rawQuery('SELECT COUNT(*) AS count FROM boards WHERE is_home = 1');
    if ((homes.first['count'] as int? ?? 0) != 1) {
      throw const FormatException('Database must contain exactly one Home board.');
    }
    await database.rawQuery('SELECT id, board_id, position_index, label_en, label_es FROM buttons LIMIT 1');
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
}
