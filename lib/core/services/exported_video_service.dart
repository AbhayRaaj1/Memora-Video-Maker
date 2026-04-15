import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ExportedVideoService {
  /// Get exports directory (create if not exists)
  static Future<Directory> getExportDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(appDir.path, 'exports'));

    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    return exportDir;
  }

  /// Get all exported videos (sorted latest first)
  static Future<List<File>> getExportedVideos() async {
    final exportDir = await getExportDirectory();

    final files = exportDir
        .listSync()
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.mp4'))
        .toList();

    files.sort(
          (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
    );

    return files;
  }

  /// Delete video
  static Future<void> deleteVideo(String videoPath) async {
    final file = File(videoPath);

    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Rename video safely
  static Future<String> renameVideo({
    required String oldPath,
    required String newName,
  }) async {
    final file = File(oldPath);

    if (!await file.exists()) {
      throw Exception('File not found');
    }

    final cleanedName = _sanitizeFileName(newName);

    if (cleanedName.isEmpty) {
      throw Exception('Please enter a valid file name');
    }

    final dir = file.parent;
    String targetPath = p.join(dir.path, '$cleanedName.mp4');

    final oldNormalized = p.normalize(oldPath);
    final newNormalized = p.normalize(targetPath);

    if (oldNormalized == newNormalized) {
      return oldPath;
    }

    int counter = 1;
    while (await File(targetPath).exists()) {
      targetPath = p.join(dir.path, '${cleanedName}_$counter.mp4');
      counter++;
    }

    final renamedFile = await file.rename(targetPath);
    return renamedFile.path;
  }

  /// Check if export exists
  static Future<bool> exists(String path) async {
    return File(path).exists();
  }

  /// Get file size (in MB)
  static Future<double> getFileSizeMB(String path) async {
    final file = File(path);

    if (!await file.exists()) return 0;

    final bytes = await file.length();
    return bytes / (1024 * 1024);
  }

  /// Clear all exports
  static Future<void> clearAll() async {
    final exportDir = await getExportDirectory();

    if (await exportDir.exists()) {
      await exportDir.delete(recursive: true);
      await exportDir.create(recursive: true);
    }
  }

  /// Get readable file name without extension
  static String getDisplayName(String path) {
    return p.basenameWithoutExtension(path);
  }

  /// Sanitize filename
  static String _sanitizeFileName(String input) {
    var value = input.trim();

    value = value.replaceAll(RegExp(r'[\\/:*?"<>|]'), '');
    value = value.replaceAll(RegExp(r'\s+'), '_');
    value = value.replaceAll(RegExp(r'_+'), '_');
    value = value.replaceAll(RegExp(r'^\.+'), '');
    value = value.replaceAll(RegExp(r'_+$'), '');

    return value;
  }
}