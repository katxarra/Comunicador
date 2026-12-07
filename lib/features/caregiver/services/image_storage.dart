import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';

class ImageStorage {
  ImageStorage._();
  static final instance = ImageStorage._();

  Future<String> storePickedImage(XFile picked) async {
    final directory = await AppDatabase.instance.imagesDirectory;
    await directory.create(recursive: true);

    final rawExtension = p.extension(picked.name).toLowerCase();
    const allowed = <String>{'.jpg', '.jpeg', '.png', '.webp'};
    final extension = allowed.contains(rawExtension) ? rawExtension : '.jpg';
    final fileName = 'aac_${DateTime.now().microsecondsSinceEpoch}$extension';
    final destination = File(p.join(directory.path, fileName));
    await File(picked.path).copy(destination.path);

    // Relative paths survive a backup restore on another tablet.
    return p.join('aac_images', fileName);
  }

  Future<File?> resolve(String? storedPath) async {
    if (storedPath == null || storedPath.isEmpty) return null;
    if (p.isAbsolute(storedPath)) {
      final legacyFile = File(storedPath);
      return await legacyFile.exists() ? legacyFile : null;
    }
    final root = await AppDatabase.instance.documentsDirectory;
    final normalized = p.normalize(storedPath);
    if (normalized.startsWith('..') || p.isAbsolute(normalized)) return null;
    final file = File(p.join(root.path, normalized));
    return await file.exists() ? file : null;
  }
}
