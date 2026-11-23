import 'dart:io';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../database/app_database.dart';

class BackupService {
  BackupService(this.database);
  final AppDatabase database;

  Future<void> exportBackup() async {
    final docs=await getApplicationDocumentsDirectory();
    final temp=await getTemporaryDirectory();
    final archive=Archive();
    final dbFile=File(await database.databasePath);
    if(await dbFile.exists()){
      final bytes=await dbFile.readAsBytes();
      archive.addFile(ArchiveFile('ziovo_aac.db',bytes.length,bytes));
    }
    final images=Directory(p.join(docs.path,'aac_images'));
    if(await images.exists()){
      for(final file in images.listSync(recursive:true).whereType<File>()){
        final name=p.relative(file.path,from:docs.path);
        final bytes=await file.readAsBytes();
        archive.addFile(ArchiveFile(name,bytes.length,bytes));
      }
    }
    final encoded=ZipEncoder().encode(archive);
    if(encoded==null)throw StateError('Could not create backup');
    final out=File(p.join(temp.path,'ziovo-aac-backup.zip'));
    await out.writeAsBytes(encoded,flush:true);
    await Share.shareXFiles([XFile(out.path)],text:'Ziovo AAC backup');
  }

  Future<bool> importBackup() async {
    final picked=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['zip']);
    if(picked==null||picked.files.single.path==null)return false;
    final archive=ZipDecoder().decodeBytes(await File(picked.files.single.path!).readAsBytes());
    if(!archive.files.any((f)=>f.name=='ziovo_aac.db'))throw const FormatException('Backup has no database');
    final docs=await getApplicationDocumentsDirectory();
    final temp=await getTemporaryDirectory();
    final staging=Directory(p.join(temp.path,'ziovo_restore'));
    if(await staging.exists())await staging.delete(recursive:true);
    await staging.create(recursive:true);
    for(final entry in archive.files){
      if(!entry.isFile||entry.name.startsWith('/')||entry.name.contains('..'))continue;
      final out=File(p.join(staging.path,entry.name));
      await out.parent.create(recursive:true);
      await out.writeAsBytes(entry.content as List<int>);
    }
    await database.close();
    final dbPath=await database.databasePath;
    await File(p.join(staging.path,'ziovo_aac.db')).copy(dbPath);
    final stagedImages=Directory(p.join(staging.path,'aac_images'));
    if(await stagedImages.exists()){
      final target=Directory(p.join(docs.path,'aac_images'));
      if(await target.exists())await target.delete(recursive:true);
      await stagedImages.rename(target.path);
    }
    final db=await database.database;
    final rows=await db.query('buttons',columns:['id','custom_image_path']);
    for(final row in rows){
      final old=row['custom_image_path'] as String?;
      if(old!=null&&old.isNotEmpty){
        await db.update('buttons',{'custom_image_path':p.join(docs.path,'aac_images',p.basename(old))},
          where:'id = ?',whereArgs:[row['id']]);
      }
    }
    return true;
  }
}
