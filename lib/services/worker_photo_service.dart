import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class WorkerPhotoService {
  Future<String?> selectAndStorePhoto() async {
    final FilePickerResult? selected = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: false);
    final String? sourcePath = selected?.files.single.path;
    if (sourcePath == null) return null;
    final Directory directory = await getApplicationSupportDirectory();
    final Directory photos = Directory(path.join(directory.path, 'worker_photos'));
    await photos.create(recursive: true);
    final String extension = path.extension(sourcePath).isEmpty ? '.jpg' : path.extension(sourcePath).toLowerCase();
    final String target = path.join(photos.path, 'worker_${DateTime.now().microsecondsSinceEpoch}$extension');
    await File(sourcePath).copy(target);
    return target;
  }

  Future<void> deleteIfStored(String? photoPath) async {
    if (photoPath == null || photoPath.isEmpty) return;
    final File file = File(photoPath);
    if (await file.exists()) await file.delete();
  }
}
