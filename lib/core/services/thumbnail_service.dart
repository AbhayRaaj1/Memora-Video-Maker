import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

class ThumbnailService {
  /// Internal thumbnail directory
  static Future<Directory> _getThumbnailDirectory() async {
    final tempDir = await getTemporaryDirectory();
    final thumbDir = Directory(p.join(tempDir.path, 'video_thumbnails'));

    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }

    return thumbDir;
  }

  /// Existing method
  static Future<File?> generateThumbnail(String videoPath) async {
    try {
      final videoFile = File(videoPath);
      if (!await videoFile.exists()) return null;

      final thumbDir = await _getThumbnailDirectory();

      final thumbnailPath = await VideoThumbnail.thumbnailFile(
        video: videoPath,
        thumbnailPath: thumbDir.path,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 256,
        quality: 75,
      );

      if (thumbnailPath == null || thumbnailPath.isEmpty) return null;

      final file = File(thumbnailPath);
      if (await file.exists()) {
        return file;
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  /// New method for compatibility with ExportedVideosScreen
  static Future<File?> getThumbnailFile(String videoPath) async {
    return await generateThumbnail(videoPath);
  }

  /// Optional: delete all cached thumbnails
  static Future<void> clearThumbnails() async {
    try {
      final dir = await _getThumbnailDirectory();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
        await dir.create(recursive: true);
      }
    } catch (_) {
      // ignore cleanup errors
    }
  }
}