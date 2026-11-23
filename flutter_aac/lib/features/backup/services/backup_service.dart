import 'dart:io';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
class BackupService {
  static Future<void> exportBackup() async {
    final root = await getApplicationDocumentsDirectory();
    final archive = Archive();
    final database = File(p.join(root.path, 'offline_aac.db'));
    if (await database.exists()) {
      final data = await database.readAsBytes();
      archive.addFile(ArchiveFile('offline_aac.db', data.length, data));
    }
    final images = Directory(p.join(root.path, 'aac_images'));
    if (await images.exists()) {
      await for (final entity in images.list(recursive: true)) {
        if (entity is File) {
          final data = await entity.readAsBytes();
          archive.addFile(ArchiveFile(p.relative(entity.path, from: root.path), data.length, data));
        }
      }
    }
    final zipped = ZipEncoder().encode(archive);
    if (zipped == null) throw StateError('Could not encode backup');
    final output = File(p.join(root.path, 'aac_backup.zip'));
    await output.writeAsBytes(zipped, flush: true);
    await Share.shareXFiles([XFile(output.path)], text: 'AAC board backup');
  }
  static Future<void> importBackup() async {
    throw UnsupportedError('Safe ZIP restore is not implemented yet; live data will not be overwritten.');
  }
}
